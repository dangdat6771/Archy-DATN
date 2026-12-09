const authService = require('./auth.service');
const { config } = require('../../config');
const { AppError } = require('../../middleware/error');

function setRefreshTokenCookie(res, token, expiresAt) {
  res.cookie('refreshToken', token, {
    httpOnly: true,
    secure: config.isProduction,
    sameSite: 'strict',
    path: '/api/v1/auth',
    expires: expiresAt,
  });
}

function clearRefreshTokenCookie(res) {
  res.clearCookie('refreshToken', {
    path: '/api/v1/auth',
  });
}

async function login(req, res, next) {
  try {
    const { email, password, clientType } = req.body;
    const result = await authService.login({ email, password, clientType });

    if (result.clientType === 'web') {
      setRefreshTokenCookie(res, result.refreshToken, result.expiresAt);
      return res.status(200).json({
        success: true,
        data: {
          accessToken: result.accessToken,
          user: result.user,
        },
      });
    }

    res.status(200).json({
      success: true,
      data: {
        accessToken: result.accessToken,
        refreshToken: result.refreshToken,
        user: result.user,
      },
    });
  } catch (error) {
    next(error);
  }
}

async function refresh(req, res, next) {
  try {
    const tokenFromCookie = req.cookies && req.cookies.refreshToken;
    const tokenFromBody = req.body && req.body.refreshToken;
    const refreshToken = tokenFromCookie || tokenFromBody;
    const clientType = tokenFromCookie ? 'web' : (req.body && req.body.clientType) || 'mobile';

    const result = await authService.refresh({ refreshToken, clientType });

    if (tokenFromCookie || clientType === 'web') {
      setRefreshTokenCookie(res, result.refreshToken, result.expiresAt);
      return res.status(200).json({
        success: true,
        data: {
          accessToken: result.accessToken,
          user: result.user,
        },
      });
    }

    res.status(200).json({
      success: true,
      data: {
        accessToken: result.accessToken,
        refreshToken: result.refreshToken,
        user: result.user,
      },
    });
  } catch (error) {
    next(error);
  }
}

async function logout(req, res, next) {
  try {
    const tokenFromCookie = req.cookies && req.cookies.refreshToken;
    const tokenFromBody = req.body && req.body.refreshToken;
    const refreshToken = tokenFromCookie || tokenFromBody;
    const userId = req.user ? req.user.id : null;

    const result = await authService.logout({ refreshToken, userId });
    clearRefreshTokenCookie(res);

    res.status(200).json({
      success: true,
      data: result,
    });
  } catch (error) {
    next(error);
  }
}

async function getMe(req, res, next) {
  try {
    res.status(200).json({
      success: true,
      data: {
        user: req.user,
      },
    });
  } catch (error) {
    next(error);
  }
}

async function updateMe(req, res, next) {
  try {
    const { displayName } = req.body;
    if (!displayName || typeof displayName !== 'string' || displayName.trim().length === 0) {
      throw new AppError('Tên hiển thị không được để trống', 400, 'VALIDATION_ERROR');
    }

    if (displayName.trim().length > 80) {
      throw new AppError('Tên hiển thị không được vượt quá 80 ký tự', 400, 'VALIDATION_ERROR');
    }

    const user = await authService.updateProfile({
      userId: req.user.id,
      displayName: displayName.trim(),
    });

    res.status(200).json({
      success: true,
      data: {
        user,
      },
    });
  } catch (error) {
    next(error);
  }
}

async function changePassword(req, res, next) {
  try {
    const { currentPassword, newPassword, clientType } = req.body;
    const tokenFromCookie = req.cookies && req.cookies.refreshToken;

    const result = await authService.changePassword({
      userId: req.user.id,
      currentPassword,
      newPassword,
      clientType: tokenFromCookie ? 'web' : clientType,
    });

    if (tokenFromCookie || clientType === 'web') {
      setRefreshTokenCookie(res, result.refreshToken, result.expiresAt);
      return res.status(200).json({
        success: true,
        data: {
          accessToken: result.accessToken,
          user: result.user,
        },
      });
    }

    res.status(200).json({
      success: true,
      data: {
        accessToken: result.accessToken,
        refreshToken: result.refreshToken,
        user: result.user,
      },
    });
  } catch (error) {
    next(error);
  }
}

module.exports = {
  login,
  refresh,
  logout,
  getMe,
  updateMe,
  changePassword,
};
