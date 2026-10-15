const express = require('express');
const cors = require('cors');
const helmet = require('helmet');
const cookieParser = require('cookie-parser');
const mongoose = require('mongoose');
const { config } = require('./config');
const { notFoundHandler, errorHandler } = require('./middleware/error');
const authRoutes = require('./modules/auth/auth.routes');
const adminUserRoutes = require('./modules/users/user.routes');

const app = express();

// Security headers
app.use(helmet());

// CORS configuration
app.use(
  cors({
    origin: config.cors.origin,
    credentials: true,
  })
);

// Body and cookie parsers
app.use(express.json({ limit: '1mb' }));
app.use(express.urlencoded({ extended: true, limit: '1mb' }));
app.use(cookieParser());

// Root welcome route
app.get('/', (req, res) => {
  res.json({
    success: true,
    data: {
      name: 'Archy Backend API',
      version: '1.0.0',
      description: 'Hệ thống luyện giao tiếp tiếng Anh cơ bản cho sinh viên Kiến trúc',
    },
  });
});

// Health check endpoint (support both /health and /api/v1/health)
const healthHandler = (req, res) => {
  const isDbConnected = mongoose.connection.readyState === 1;

  res.status(200).json({
    success: true,
    data: {
      status: 'healthy',
      env: config.env,
      database: isDbConnected ? 'connected' : 'disconnected',
      databaseName: isDbConnected ? mongoose.connection.name : null,
      timestamp: new Date().toISOString(),
    },
  });
};

app.get('/health', healthHandler);
app.get('/api/v1/health', healthHandler);

// API v1 Modules
app.use('/api/v1/auth', authRoutes);
app.use('/api/v1/admin/users', adminUserRoutes);

// 404 handler
app.use(notFoundHandler);

// Centralized error handler
app.use(errorHandler);

module.exports = app;
