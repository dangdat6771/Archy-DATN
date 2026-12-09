const bcrypt = require('bcryptjs');
const { repositories } = require('../../database/repositories');
const { AppError } = require('../../middleware/error');
const { generateRandomPassword } = require('../auth/auth.utils');
const { toSafeUser } = require('../auth/auth.service');
const governanceService = require('../governance/governance.service');

async function listUsers({ page, limit, role, status, q }) {
  const result = await repositories.users.list({ page, limit, role, status, q });
  const items = result.users.map(toSafeUser);
  return {
    items,
    users: items,
    pagination: {
      total: result.total,
      page: result.page,
      limit: result.limit,
      totalPages: result.totalPages,
    },
    total: result.total,
    page: result.page,
    limit: result.limit,
    totalPages: result.totalPages,
  };
}

async function createStudent({ email, displayName, role = 'student', actor, ipAddress }) {
  if (!email || !displayName) {
    throw new AppError('Email và tên người dùng không được để trống', 400, 'VALIDATION_ERROR');
  }

  const normalizedRole = String(role || 'student').trim().toLowerCase();
  if (!['student', 'lecturer'].includes(normalizedRole)) {
    throw new AppError(
      'Vai trò tạo mới chỉ hỗ trợ Sinh viên (student) hoặc Khoa Ngoại ngữ (lecturer)',
      400,
      'VALIDATION_ERROR'
    );
  }

  const existing = await repositories.users.findByEmail(email);
  if (existing) {
    throw new AppError('Email này đã được sử dụng trong hệ thống', 409, 'EMAIL_EXISTS');
  }

  // Tự động sinh mật khẩu tạm ngẫu nhiên
  const temporaryPassword = generateRandomPassword(10);
  const passwordHash = await bcrypt.hash(temporaryPassword, 10);

  const newUser = await repositories.users.create({
    email,
    passwordHash,
    displayName,
    role: normalizedRole,
    status: 'active',
    mustChangePassword: true, // Bắt buộc đổi mật khẩu ở lần đầu
  });

  await governanceService.logAudit({
    actor,
    action: 'user.create',
    resourceType: 'user',
    resourceId: newUser.id,
    summary: `Tạo tài khoản ${normalizedRole === 'lecturer' ? 'Khoa Ngoại ngữ' : 'Sinh viên'}: ${email}`,
    metadata: { email, displayName, role: normalizedRole },
    ipAddress,
  });

  return {
    user: toSafeUser(newUser),
    temporaryPassword,
  };
}

async function updateUser(id, { displayName, status, role }, actor, ipAddress) {
  const user = await repositories.users.findById(id);
  if (!user) {
    throw new AppError('Người dùng không tồn tại', 404, 'USER_NOT_FOUND');
  }

  if (actor && actor.id === id) {
    if (status === 'disabled') {
      throw new AppError('Không thể tự khóa tài khoản quản trị đang đăng nhập', 400, 'SELF_ACTION_FORBIDDEN');
    }
    if (role !== undefined && role !== user.role) {
      throw new AppError('Không thể tự thay đổi vai trò của chính mình', 400, 'SELF_ACTION_FORBIDDEN');
    }
  }

  const updates = {};
  if (displayName !== undefined && displayName.trim().length > 0) {
    updates.displayName = displayName.trim();
  }

  if (status !== undefined) {
    if (!['active', 'disabled'].includes(status)) {
      throw new AppError('Trạng thái không hợp lệ', 400, 'VALIDATION_ERROR');
    }
    updates.status = status;
    // Nếu vô hiệu hóa tài khoản, tăng token_version để hủy bỏ ngay phiên đăng nhập
    if (status === 'disabled') {
      updates.tokenVersion = user.tokenVersion + 1;
      await repositories.sessions.revokeByUser(id);
    }
  }

  const updatedUser = await repositories.users.update(id, updates);

  await governanceService.logAudit({
    actor,
    action: status === 'disabled' ? 'user.disable' : status === 'active' ? 'user.enable' : 'user.update',
    resourceType: 'user',
    resourceId: id,
    summary: `Cập nhật tài khoản ${user.email} (${Object.keys(updates).join(', ') || 'không đổi'})`,
    metadata: { targetEmail: user.email, updates: { displayName: updates.displayName, status: updates.status } },
    ipAddress,
  });

  return toSafeUser(updatedUser);
}

async function resetPassword(id, actor, ipAddress) {
  const user = await repositories.users.findById(id);
  if (!user) {
    throw new AppError('Người dùng không tồn tại', 404, 'USER_NOT_FOUND');
  }

  const temporaryPassword = generateRandomPassword(10);
  const passwordHash = await bcrypt.hash(temporaryPassword, 10);

  await repositories.users.update(id, {
    passwordHash,
    mustChangePassword: true,
    tokenVersion: user.tokenVersion + 1, // Thu hồi mọi phiên đăng nhập cũ
  });

  await repositories.sessions.revokeByUser(id);

  await governanceService.logAudit({
    actor,
    action: 'user.reset_password',
    resourceType: 'user',
    resourceId: id,
    summary: `Đặt lại mật khẩu cho tài khoản ${user.email}`,
    metadata: { targetEmail: user.email, targetRole: user.role },
    ipAddress,
  });

  return {
    temporaryPassword,
    message: 'Đã đặt lại mật khẩu thành công. Người dùng cần đổi mật khẩu khi đăng nhập.',
  };
}

module.exports = {
  listUsers,
  createStudent,
  updateUser,
  resetPassword,
};
