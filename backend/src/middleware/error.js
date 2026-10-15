const { config } = require('../config');

/**
 * Custom Application Error class
 */
class AppError extends Error {
  constructor(message, statusCode = 500, code = 'INTERNAL_ERROR', details = null) {
    super(message);
    this.statusCode = statusCode;
    this.code = code;
    this.details = details;
    this.isOperational = true;
    Error.captureStackTrace(this, this.constructor);
  }
}

/**
 * 404 Not Found Middleware
 */
function notFoundHandler(req, res, next) {
  res.status(404).json({
    success: false,
    error: {
      code: 'NOT_FOUND',
      message: `Không tìm thấy tài nguyên: ${req.method} ${req.originalUrl}`,
    },
  });
}

/**
 * Centralized Error Handling Middleware
 */
function errorHandler(err, req, res, next) {
  const statusCode = err.statusCode || 500;
  const code = err.code || (statusCode >= 500 ? 'INTERNAL_ERROR' : 'BAD_REQUEST');
  
  // Format user-facing message
  let message = err.message || 'Đã xảy ra lỗi máy chủ nội bộ';
  if (statusCode >= 500 && config.isProduction) {
    message = 'Hệ thống đang gặp sự cố nội bộ. Vui lòng thử lại sau.';
  }

  const response = {
    success: false,
    error: {
      code,
      message,
    },
  };

  if (err.details) {
    response.error.details = err.details;
  }

  // Include stack trace only in local development when not test
  if (config.isDev && !config.isTest && statusCode >= 500) {
    response.error.stack = err.stack;
  }

  // Log server errors without logging sensitive data
  if (statusCode >= 500 && !config.isTest) {
    console.error(`[ERROR 500] ${req.method} ${req.originalUrl} - ${err.message}`);
  }

  res.status(statusCode).json(response);
}

module.exports = {
  AppError,
  notFoundHandler,
  errorHandler,
};
