const User = require('../modules/users/user.model');
const { verifyAccessToken } = require('../modules/auth/auth.utils');
const { AppError } = require('./error');

/**
 * Require valid JWT Access Token
 */
async function requireAuth(req, res, next) {
  try {
    const authHeader = req.headers.authorization;
    if (!authHeader || !authHeader.startsWith('Bearer ')) {
      throw new AppError('Thiếu hoặc sai định dạng access token', 401, 'UNAUTHORIZED');
    }

    const token = authHeader.split(' ')[1];
    let decoded;

    try {
      decoded = verifyAccessToken(token);
    } catch (err) {
      if (err.name === 'TokenExpiredError') {
        throw new AppError('Access token đã hết hạn', 401, 'TOKEN_EXPIRED');
      }
      throw new AppError('Access token không hợp lệ', 401, 'UNAUTHORIZED');
    }

    // Verify user still exists and is active in database (server-side verification)
    const user = await User.findById(decoded.sub);
    if (!user) {
      throw new AppError('Người dùng không tồn tại', 401, 'UNAUTHORIZED');
    }

    if (user.status === 'disabled') {
      throw new AppError('Tài khoản đã bị khóa', 403, 'ACCOUNT_DISABLED');
    }

    // Check tokenVersion match
    if (user.tokenVersion !== decoded.tokenVersion) {
      throw new AppError('Phiên đăng nhập đã hết hạn do đổi mật khẩu hoặc cập nhật tài khoản', 401, 'TOKEN_EXPIRED');
    }

    req.user = user;
    next();
  } catch (error) {
    next(error);
  }
}

/**
 * Require specific role(s)
 * @param {string|string[]} roles
 */
function requireRole(roles) {
  const roleList = Array.isArray(roles) ? roles : [roles];

  return (req, res, next) => {
    if (!req.user) {
      return next(new AppError('Chưa xác thực', 401, 'UNAUTHORIZED'));
    }

    if (!roleList.includes(req.user.role)) {
      return next(
        new AppError('Bạn không có quyền truy cập tài nguyên này', 403, 'FORBIDDEN')
      );
    }

    next();
  };
}

/**
 * Guard against continuing if user must change password
 */
function requirePasswordChanged(req, res, next) {
  if (req.user && req.user.mustChangePassword) {
    return next(
      new AppError(
        'Bạn cần đổi mật khẩu ở lần đăng nhập đầu tiên trước khi sử dụng hệ thống',
        403,
        'PASSWORD_CHANGE_REQUIRED'
      )
    );
  }
  next();
}

module.exports = {
  requireAuth,
  requireRole,
  requirePasswordChanged,
};
