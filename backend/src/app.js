const express = require('express');
const cors = require('cors');
const helmet = require('helmet');
const cookieParser = require('cookie-parser');
const mongoose = require('mongoose');
const { config } = require('./config');
const { notFoundHandler, errorHandler } = require('./middleware/error');
const authRoutes = require('./modules/auth/auth.routes');
const adminUserRoutes = require('./modules/users/user.routes');
const adminTopicRoutes = require('./modules/topics/admin-topic.routes');
const adminExerciseRoutes = require('./modules/exercises/admin-exercise.routes');
const adminAudioRoutes = require('./modules/audio/admin-audio.routes');
const studentTopicRoutes = require('./modules/topics/topic.routes');
const studentExerciseRoutes = require('./modules/exercises/exercise.routes');
const studentAudioRoutes = require('./modules/audio/audio.routes');
const attemptRoutes = require('./modules/attempts/attempt.routes');
const progressRoutes = require('./modules/progress/progress.routes');
const recommendationRoutes = require('./modules/recommendations/recommendation.routes');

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

// API v1 Modules (Auth & Admin)
app.use('/api/v1/auth', authRoutes);
app.use('/api/v1/admin/users', adminUserRoutes);
app.use('/api/v1/admin/topics', adminTopicRoutes);
app.use('/api/v1/admin/exercises', adminExerciseRoutes);
app.use('/api/v1/admin/audio', adminAudioRoutes);

// API v1 Modules (Student Content & Practice)
app.use('/api/v1/topics', studentTopicRoutes);
app.use('/api/v1/exercises', studentExerciseRoutes);
app.use('/api/v1/audio', studentAudioRoutes);
app.use('/api/v1/attempts', attemptRoutes);
app.use('/api/v1/progress', progressRoutes);
app.use('/api/v1/recommendations', recommendationRoutes);

// 404 handler
app.use(notFoundHandler);

// Centralized error handler
app.use(errorHandler);

module.exports = app;
