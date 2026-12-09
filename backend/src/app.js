const express = require('express');
const cors = require('cors');
const helmet = require('helmet');
const cookieParser = require('cookie-parser');
const { config } = require('./config');
const { notFoundHandler, errorHandler } = require('./middleware/error');
const routes = [
  ['/api/v1/auth', './modules/auth/auth.routes'], ['/api/v1/admin/users', './modules/users/user.routes'],
  ['/api/v1/admin/topics', './modules/topics/admin-topic.routes'], ['/api/v1/admin/lessons', './modules/lessons/admin-lesson.routes'], ['/api/v1/admin/exercises', './modules/exercises/admin-exercise.routes'],
  ['/api/v1/admin/audio', './modules/audio/admin-audio.routes'], ['/api/v1/admin/uploads', './modules/uploads/upload.routes'],
  ['/api/v1/uploads', './modules/uploads/upload.routes'],
  ['/api/v1/admin/ai', './modules/ai/admin-ai.routes'], ['/api/v1/topics', './modules/topics/topic.routes'],
  ['/api/v1/exercises', './modules/exercises/exercise.routes'], ['/api/v1/audio', './modules/audio/audio.routes'],
  ['/api/v1/attempts', './modules/attempts/attempt.routes'], ['/api/v1/progress', './modules/progress/progress.routes'],
  ['/api/v1/recommendations', './modules/recommendations/recommendation.routes'], ['/api/v1/ai', './modules/ai/student-ai.routes'],
  ['/api/v1/pathway', './modules/pathway/pathway.routes'],
  ['/api/v1/admin/pathway', './modules/pathway/admin-pathway.routes'],
  ['/api/v1/admin/governance', './modules/governance/governance.routes'],
];
const situationalRoutes = require('./modules/situational/situational.routes');
const feedbackRoutes = require('./modules/feedback/feedback.routes');
const app = express();
app.use(helmet());
app.use(cors({ origin: config.cors.origin, credentials: true }));
app.use(express.json({ limit: '15mb' }));
app.use(express.urlencoded({ extended: true, limit: '15mb' }));
app.use(cookieParser());
app.get('/', (req, res) => res.json({ success: true, data: { name: 'Archy Backend API', version: '1.0.0' } }));
const healthHandler = (req, res) => {
  const { getConnectionStatus } = require('./database/connection');
  const database = getConnectionStatus();
  res.status(database === 'connected' ? 200 : 503).json({
    success: database === 'connected',
    data: { status: database === 'connected' ? 'healthy' : 'unavailable', env: config.env, database, databaseName: database === 'connected' ? 'archy' : null, timestamp: new Date().toISOString() },
  });
};
app.get('/health', healthHandler);
app.get('/api/v1/health', healthHandler);
for (const [path, modulePath] of routes) app.use(path, require(modulePath));
app.use('/api/v1/situational', situationalRoutes.studentRouter);
app.use('/api/v1/admin/situational', situationalRoutes.lecturerRouter);
app.use('/api/v1/feedback', feedbackRoutes.studentRouter);
app.use('/api/v1/admin/feedback', feedbackRoutes.adminRouter);
app.use(notFoundHandler);
app.use(errorHandler);
module.exports = app;
