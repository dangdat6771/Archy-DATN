const User = require('./user.model');
const Session = require('../auth/session.model');
const { generateRandomPassword } = require('../auth/auth.utils');
const { AppError } = require('../../middleware/error');

/**
 * List users with pagination and filtering
 */
async function listUsers({ page = 1, limit = 10, role, status, q }) {
  const pageNum = Math.max(1, parseInt(page, 10) || 1);
  const limitNum = Math.min(100, Math.max(1, parseInt(limit, 10) || 10));
  const skip = (pageNum - 1) * limitNum;

  const filter = {};

  if (role && ['student', 'admin'].includes(role)) {
    filter.role = role;
  }

  if (status && ['active', 'disabled'].includes(status)) {
    filter.status = status;
  }

  if (q && typeof q === 'string' && q.trim()) {
    const searchRegex = new RegExp(q.trim(), 'i');
    filter.$or = [{ email: searchRegex }, { displayName: searchRegex }];
  }

  const [items, total] = await Promise.all([
    User.find(filter).sort({ createdAt: -1 }).skip(skip).limit(limitNum),
    User.countDocuments(filter),
  ]);

  return {
    items: items.map((u) => u.toJSON()),
    pagination: {
      page: pageNum,
      limit: limitNum,
      total,
      totalPages: Math.ceil(total / limitNum) || 1,
    },
  };
}

/**
 * Create a new student account (Admin only)
 */
async function createStudent({ email, displayName, createdByAdminId }) {
  if (!email || !displayName) {
    throw new AppError('Email và tên hiển thị là bắt buộc', 400, 'VALIDATION_ERROR');
  }

  const cleanEmail = email.toLowerCase().trim();
  const existing = await User.findOne({ email: cleanEmail });
  if (existing) {
    throw new AppError('Email này đã được sử dụng trong hệ thống', 409, 'CONFLICT');
  }

  const temporaryPassword = generateRandomPassword(10);
  const passwordHash = await User.hashPassword(temporaryPassword);

  const newUser = await User.create({
    email: cleanEmail,
    displayName: displayName.trim(),
    passwordHash,
    role: 'student', // Vai trò luôn là student trong MVP
    status: 'active',
    mustChangePassword: true,
    createdBy: createdByAdminId,
  });

  return {
    user: newUser.toJSON(),
    temporaryPassword,
  };
}

/**
 * Update user status or displayName
 */
async function updateUser(targetUserId, { displayName, status }, currentAdminId) {
  const user = await User.findById(targetUserId);
  if (!user) {
    throw new AppError('Không tìm thấy tài khoản người dùng', 404, 'NOT_FOUND');
  }

  // Admin cannot disable self
  if (targetUserId.toString() === currentAdminId.toString()) {
    if (status && status === 'disabled') {
      throw new AppError('Quản trị viên không thể tự vô hiệu hóa tài khoản của chính mình', 400, 'VALIDATION_ERROR');
    }
  }

  if (displayName && typeof displayName === 'string' && displayName.trim()) {
    user.displayName = displayName.trim();
  }

  if (status && ['active', 'disabled'].includes(status) && status !== user.status) {
    user.status = status;
    if (status === 'disabled') {
      // Invalidate existing access tokens
      user.tokenVersion = (user.tokenVersion || 0) + 1;

      // Revoke all active sessions
      await Session.updateMany(
        { userId: user._id, revokedAt: null },
        { revokedAt: new Date(), revokedReason: 'account_disabled' }
      );
    }
  }

  await user.save();
  return user.toJSON();
}

/**
 * Reset student password by admin
 */
async function resetPassword(targetUserId, currentAdminId) {
  if (targetUserId.toString() === currentAdminId.toString()) {
    throw new AppError('Vui lòng sử dụng tính năng Đổi mật khẩu cho tài khoản cá nhân', 400, 'VALIDATION_ERROR');
  }

  const user = await User.findById(targetUserId);
  if (!user) {
    throw new AppError('Không tìm thấy tài khoản người dùng', 404, 'NOT_FOUND');
  }

  const temporaryPassword = generateRandomPassword(10);
  user.passwordHash = await User.hashPassword(temporaryPassword);
  user.mustChangePassword = true;
  user.tokenVersion = (user.tokenVersion || 0) + 1;
  await user.save();

  // Revoke all existing sessions
  await Session.updateMany(
    { userId: user._id, revokedAt: null },
    { revokedAt: new Date(), revokedReason: 'admin_reset' }
  );

  return {
    temporaryPassword,
  };
}

module.exports = {
  listUsers,
  createStudent,
  updateUser,
  resetPassword,
};
