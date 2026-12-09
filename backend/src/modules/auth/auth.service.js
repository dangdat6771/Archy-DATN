const crypto = require('crypto');
const bcrypt = require('bcryptjs');
const { repositories } = require('../../database/repositories');
const { AppError } = require('../../middleware/error');
const {
  hashToken,
  generateRandomToken,
  signAccessToken,
} = require('./auth.utils');

function toSafeUser(user) {
  if (!user) return null;
  return {
    id: user.id,
    email: user.email,
    displayName: user.displayName,
    role: user.role,
    status: user.status || 'active',
    mustChangePassword: Boolean(user.mustChangePassword),
    createdAt: user.createdAt || null,
    updatedAt: user.updatedAt || null,
    lastLoginAt: user.lastLoginAt || null,
  };
}

async function login({ email, password, clientType = 'web' }) {
  if (!email || !password) {
    throw new AppError('Vui lòng nhập đầy đủ email và mật khẩu', 400, 'VALIDATION_ERROR');
  }

  const user = await repositories.users.findByEmail(email);
  if (!user) {
    throw new AppError('Email hoặc mật khẩu không chính xác', 401, 'INVALID_CREDENTIALS');
  }

  const isPasswordMatch = await bcrypt.compare(password, user.passwordHash);
  if (!isPasswordMatch) {
    throw new AppError('Email hoặc mật khẩu không chính xác', 401, 'INVALID_CREDENTIALS');
  }

  if (user.status === 'disabled') {
    throw new AppError('Tài khoản của bạn đã bị khóa. Vui lòng liên hệ quản trị viên.', 403, 'ACCOUNT_DISABLED');
  }

  // Phân quyền: Cổng Web quản trị cho phép Admin (vận hành) & Khoa Ngoại ngữ (lecturer - học thuật)
  if (clientType === 'web' && !['admin', 'lecturer'].includes(user.role)) {
    throw new AppError(
      'Chỉ tài khoản Quản trị hệ thống hoặc Khoa Ngoại ngữ mới có quyền đăng nhập cổng Web',
      403,
      'FORBIDDEN'
    );
  }
  // App Mobile chỉ cho phép sinh viên
  if (clientType === 'mobile' && user.role !== 'student') {
    throw new AppError(
      'Tài khoản quản trị / giảng viên vui lòng đăng nhập trên cổng Web quản trị',
      403,
      'FORBIDDEN'
    );
  }

  // Cập nhật thời điểm đăng nhập gần nhất
  await repositories.users.update(user.id, { lastLoginAt: new Date() });

  // Tạo Refresh Token & Token Family (Cơ chế chống trộm token)
  const plainRefreshToken = generateRandomToken();
  const tokenHash = hashToken(plainRefreshToken);
  const familyId = crypto.randomUUID();
  const expiresAt = new Date(Date.now() + 14 * 24 * 60 * 60 * 1000); // 14 ngày

  await repositories.sessions.create({
    userId: user.id,
    tokenHash,
    familyId,
    clientType,
    expiresAt,
  });

  const accessToken = signAccessToken(user);

  return {
    accessToken,
    refreshToken: plainRefreshToken,
    expiresAt,
    clientType,
    user: toSafeUser(user),
  };
}

async function refresh({ refreshToken, clientType = 'web' }) {
  if (!refreshToken) {
    throw new AppError('Thiếu refresh token', 400, 'VALIDATION_ERROR');
  }

  const tokenHash = hashToken(refreshToken);
  const session = await repositories.sessions.findByTokenHash(tokenHash);

  if (!session) {
    throw new AppError('Phiên đăng nhập không hợp lệ hoặc đã hết hạn', 401, 'INVALID_REFRESH_TOKEN');
  }

  // Phát hiện tấn công Token Reuse (token cũ đã bị thu hồi nhưng bị dùng lại)
  if (session.isRevoked) {
    await repositories.sessions.revokeByFamily(session.familyId);
    throw new AppError('Cảnh báo bảo mật: Token đã hết hiệu lực bị tái sử dụng. Đã thu hồi toàn bộ phiên đăng nhập.', 401, 'TOKEN_REUSE_DETECTED');
  }

  if (new Date(session.expiresAt) < new Date()) {
    throw new AppError('Phiên đăng nhập đã hết hạn. Vui lòng đăng nhập lại.', 401, 'REFRESH_TOKEN_EXPIRED');
  }

  const user = await repositories.users.findById(session.userId);
  if (!user || user.status === 'disabled') {
    throw new AppError('Tài khoản không tồn tại hoặc đã bị khóa', 401, 'ACCOUNT_DISABLED');
  }

  // Cấp Refresh Token mới cùng family_id (Token Rotation)
  const nextPlainRefreshToken = generateRandomToken();
  const nextTokenHash = hashToken(nextPlainRefreshToken);
  const nextExpiresAt = new Date(Date.now() + 14 * 24 * 60 * 60 * 1000);

  await repositories.sessions.rotate({
    oldTokenHash: tokenHash,
    nextTokenHash,
    expiresAt: nextExpiresAt,
  });

  const accessToken = signAccessToken(user);

  return {
    accessToken,
    refreshToken: nextPlainRefreshToken,
    expiresAt: nextExpiresAt,
    clientType: session.clientType || clientType,
    user: toSafeUser(user),
  };
}

async function logout({ refreshToken, userId }) {
  if (refreshToken) {
    const tokenHash = hashToken(refreshToken);
    const session = await repositories.sessions.findByTokenHash(tokenHash);
    if (session) {
      await repositories.sessions.revokeByFamily(session.familyId);
    }
  } else if (userId) {
    await repositories.sessions.revokeByUser(userId);
  }

  return { message: 'Đăng xuất thành công' };
}

async function changePassword({ userId, currentPassword, newPassword, clientType = 'web' }) {
  if (!currentPassword || !newPassword) {
    throw new AppError('Vui lòng nhập mật khẩu hiện tại và mật khẩu mới', 400, 'VALIDATION_ERROR');
  }

  if (newPassword.length < 6) {
    throw new AppError('Mật khẩu mới phải có tối thiểu 6 ký tự', 400, 'VALIDATION_ERROR');
  }

  const user = await repositories.users.findById(userId);
  if (!user) {
    throw new AppError('Người dùng không tồn tại', 404, 'USER_NOT_FOUND');
  }

  const isCurrentMatch = await bcrypt.compare(currentPassword, user.passwordHash);
  if (!isCurrentMatch) {
    throw new AppError('Mật khẩu hiện tại không chính xác', 400, 'INVALID_CURRENT_PASSWORD');
  }

  const newHash = await bcrypt.hash(newPassword, 10);
  const updatedUser = await repositories.users.update(userId, {
    passwordHash: newHash,
    mustChangePassword: false,
    tokenVersion: user.tokenVersion + 1, // Hủy tức thì các access token cũ trên mọi thiết bị
  });

  // Hủy toàn bộ phiên đăng nhập cũ
  await repositories.sessions.revokeByUser(userId);

  // Tạo phiên mới cho thiết bị hiện tại
  const plainRefreshToken = generateRandomToken();
  const tokenHash = hashToken(plainRefreshToken);
  const familyId = crypto.randomUUID();
  const expiresAt = new Date(Date.now() + 14 * 24 * 60 * 60 * 1000);

  await repositories.sessions.create({
    userId: updatedUser.id,
    tokenHash,
    familyId,
    clientType,
    expiresAt,
  });

  const accessToken = signAccessToken(updatedUser);

  return {
    accessToken,
    refreshToken: plainRefreshToken,
    expiresAt,
    clientType,
    user: toSafeUser(updatedUser),
  };
}

async function updateProfile({ userId, displayName }) {
  if (!displayName || !displayName.trim()) {
    throw new AppError('Tên hiển thị không được để trống', 400, 'VALIDATION_ERROR');
  }

  const updatedUser = await repositories.users.update(userId, {
    displayName: displayName.trim(),
  });

  return toSafeUser(updatedUser);
}

module.exports = {
  login,
  refresh,
  logout,
  changePassword,
  updateProfile,
  toSafeUser,
};
