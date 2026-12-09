// Archy Express Backend Server
const app = require('./app');
const { config, validateConfig } = require('./config');
const { connectDB, disconnectDB } = require('./database/connection');
const attemptSessionService = require('./modules/attempts/attempt-session.service');

function startServer() {
  validateConfig();
  return connectDB().then(() => {
    attemptSessionService.recoverPendingSpeakingTakes();
    const server = app.listen(config.port, () => {
      console.log(`[Server] Archy backend running on port ${config.port} (${config.env})`);
      console.log('[Server] Connected to PostgreSQL database: archy');
      console.log(`[Server] Health check: http://localhost:${config.port}/health`);
    });
    const shutdown = (signal) => {
      console.log(`[Server] Received ${signal}; closing HTTP server.`);
      server.close(async () => {
        await disconnectDB();
        process.exit(0);
      });
    };
    process.on('SIGINT', () => shutdown('SIGINT'));
    process.on('SIGTERM', () => shutdown('SIGTERM'));
    return server;
  });
}
if (require.main === module) startServer().catch((error) => {
  console.error('[Server] PostgreSQL startup failed:', error.message);
  process.exit(1);
});
module.exports = { startServer };
