const app = require('./app');
const { config, validateConfig } = require('./config');
const { connectDB, disconnectDB } = require('./database/connection');

async function startServer() {
  try {
    // 1. Validate configuration
    validateConfig();

    // 2. Connect to MongoDB Atlas
    await connectDB();

    // 3. Start Express server
    const server = app.listen(config.port, () => {
      console.log(`[Server] Archy backend đang chạy trên cổng ${config.port} (Môi trường: ${config.env})`);
      console.log(`[Server] Health check: http://localhost:${config.port}/health`);
    });

    // Graceful shutdown
    const handleShutdown = async (signal) => {
      console.log(`\n[Server] Nhận tín hiệu ${signal}. Đang đóng các kết nối...`);
      server.close(async () => {
        await disconnectDB();
        console.log('[Server] Đã đóng server và ngắt kết nối database an toàn.');
        process.exit(0);
      });
    };

    process.on('SIGINT', () => handleShutdown('SIGINT'));
    process.on('SIGTERM', () => handleShutdown('SIGTERM'));

    return server;
  } catch (error) {
    console.error('[Server] Không thể khởi động server:', error.message);
    process.exit(1);
  }
}

if (require.main === module) {
  startServer();
}

module.exports = { startServer };
