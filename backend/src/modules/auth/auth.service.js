const crypto = require('crypto');
const User = require('../users/user.model');
const Session = require('./session.model');
const { AppError } = require('../../middleware/error');
const {
  hashToken,
  generateRandomToken,
  signAccessToken,
} = require('./auth.utils');

const REFRESH_TTL_DAYS = 14;

/**
 * Handle user login
 */
async function login({ email, password, clientType = 'mobile' }) {
  if (!email || !password) {
    throw new AppError('Email và mật khẩu là bắt buộc', 400, 'VALIDATION_ERROR');
  }

  // Find user and include passwordHash
  const user = await User.findOne({ email: email.toLowerCase().trim() }).select('+passwordHash');

  // Unified error response to prevent user enumeration
  if (!user || user.status === 'disabled') {
    throw new AppError('Email hoặc mật khẩu không chính xác', 401, 'INVALID_CREDENTIALS');
  }

  const isMatch = await user.comparePassword(password);
  if (!isMatch) {
    throw new AppError('Email hoặc mật khẩu không chính xác', 401, 'INVALID_CREDENTIALS');
  }

  // Update last login
  user.lastLoginAt = new Date();
  await user.save();

  // Create new session family
  const familyId = crypto.randomUUID();
  const plainRefreshToken = generateRandomToken();
  const expiresAt = new Date(Date.now() + REFRESH_TTL_DAYS * 24 * 60 * 60 * 1000);

  await Session.create({
    userId: user._id,
    familyId,
    tokenHash: hashToken(plainRefreshToken),
    clientType: clientType === 'web' ? 'web' : 'mobile',
    issuedAt: new Date(),
    expiresAt,
  });

  const accessToken = signAccessToken(user);

  return {
    user: user.toJSON(),
    accessToken,
    refreshToken: plainRefreshToken,
    expiresAt,
    clientType,
  };
}

/**
 * Rotate refresh token with reuse detection
 */
async function refresh({ refreshToken, clientType = 'mobile' }) {
  if (!refreshToken) {
    throw new AppError('Thiếu refresh token', 401, 'REFRESH_INVALID');
  }

  const tokenHash = hashToken(refreshToken);
  const session = await Session.findOne({ tokenHash });

  if (!session) {
    throw new AppError('Refresh token không hợp lệ hoặc không tồn tại', 401, 'REFRESH_INVALID');
  }

  // Check expiration
  if (session.expiresAt < new Date()) {
    throw new AppError('Refresh token đã hết hạn. Vui lòng đăng nhập lại.', 401, 'REFRESH_INVALID');
  }

  // REUSE DETECTION: If token was already revoked
  if (session.revokedAt !== null) {
    if (session.revokedReason === 'rotated') {
      // Refresh token was already used -> Potential token theft!
      // Revoke the entire family
      await Session.updateMany(
        { familyId: session.familyId, revokedAt: null },
        { revokedAt: new Date(), revokedReason: 'reuse_detected' }
      );

      throw new AppError(
        'Phát hiện refresh token bị sử dụng lại. Toàn bộ phiên liên quan đã bị thu hồi vì lý do bảo mật. Vui lòng đăng nhập lại.',
        401,
        'REFRESH_REUSED'
      );
    }

    throw new AppError('Refresh token đã bị thu hồi. Vui lòng đăng nhập lại.', 401, 'REFRESH_INVALID');
  }

  // Find user and verify active status
  const user = await User.findById(session.userId);
  if (!user || user.status === 'disabled') {
    session.revokedAt = new Date();
    session.revokedReason = 'account_disabled';
    await session.save();
    throw new AppError('Tài khoản đã bị khóa hoặc không tồn tại', 403, 'ACCOUNT_DISABLED');
  }

  // Rotate token: invalidate old session
  const newPlainRefreshToken = generateRandomToken();
  const newHash = hashToken(newPlainRefreshToken);

  session.revokedAt = new Date();
  session.revokedReason = 'rotated';
  session.replacedByHash = newHash;
  await session.save();

  // Create new session in the same family, preserving original absolute expiration
  await Session.create({
    userId: user._id,
    familyId: session.familyId,
    tokenHash: newHash,
    clientType: clientType || session.clientType,
    issuedAt: new Date(),
    expiresAt: session.expiresAt,
  });

  const accessToken = signAccessToken(user);

  return {
    user: user.toJSON(),
    accessToken,
    refreshToken: newPlainRefreshToken,
    expiresAt: session.expiresAt,
  };
}

/**
 * Handle logout and revoke session family
 */
async function logout({ refreshToken, userId }) {
  if (refreshToken) {
    const tokenHash = hashToken(refreshToken);
    const session = await Session.findOne({ tokenHash });
    if (session) {
      await Session.updateMany(
        { familyId: session.familyId, revokedAt: null },
        { revokedAt: new Date(), revokedReason: 'logout' }
      );
      return { message: 'Đăng xuất thành công' };
    }
  }

  if (userId) {
    await Session.updateMany(
      { userId, revokedAt: null },
      { revokedAt: new Date(), revokedReason: 'logout' }
    );
  }

  return { message: 'Đăng xuất thành công' };
}

/**
 * Change user password
 */
async function changePassword({ userId, currentPassword, newPassword, clientType = 'mobile' }) {
  if (!currentPassword || !newPassword) {
    throw new AppError('Mật khẩu hiện tại và mật khẩu mới là bắt buộc', 400, 'VALIDATION_ERROR');
  }

  if (newPassword.length < 8) {
    throw new AppError('Mật khẩu mới phải có tối thiểu 8 ký tự', 400, 'VALIDATION_ERROR');
  }

  if (currentPassword === newPassword) {
    throw new AppError('Mật khẩu mới không được trùng với mật khẩu hiện tại', 400, 'VALIDATION_ERROR');
  }

  const user = await User.findById(userId).select('+passwordHash');
  if (!user) {
    throw new AppError('Không tìm thấy người dùng', 404, 'NOT_FOUND');
  }

  const isMatch = await user.comparePassword(currentPassword);
  if (!isMatch) {
    throw new AppError('Mật khẩu hiện tại không chính xác', 400, 'INVALID_CREDENTIALS');
  }

  // Update password and bump tokenVersion to invalidate existing access tokens
  user.passwordHash = await User.hashPassword(newPassword);
  user.mustChangePassword = false;
  user.tokenVersion = (user.tokenVersion || 0) + 1;
  await user.save();

  // Revoke all existing sessions
  await Session.updateMany(
    { userId: user._id, revokedAt: null },
    { revokedAt: new Date(), revokedReason: 'password_changed' }
  );

  // Issue new session for current user
  const familyId = crypto.randomUUID();
  const plainRefreshToken = generateRandomToken();
  const expiresAt = new Date(Date.now() + REFRESH_TTL_DAYS * 24 * 60 * 60 * 1000);

  await Session.create({
    userId: user._id,
    familyId,
    tokenHash: hashToken(plainRefreshToken),
    clientType: clientType === 'web' ? 'web' : 'mobile',
    issuedAt: new Date(),
    expiresAt,
  });

  const accessToken = signAccessToken(user);

  return {
    user: user.toJSON(),
    accessToken,
    refreshToken: plainRefreshToken,
    expiresAt,
  };
}

module.exports = {
  login,
  refresh,
  logout,
  changePassword,
};
