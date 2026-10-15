const dns = require('dns');
const mongoose = require('mongoose');
const { config, maskUri } = require('../config');

// Trên Windows, c-ares DNS resolver trong Node.js có thể gặp ECONNREFUSED khi truy vấn SRV
// nếu có adapter ảo (Android emulator, WSL). Thiết lập public DNS đảm bảo phân giải SRV ổn định.
if (process.platform === 'win32') {
  try {
    dns.setServers(['8.8.8.8', '1.1.1.1', '8.8.4.4']);
  } catch {
    // Bỏ qua nếu môi trường không cho phép setServers
  }
}

/**
 * Connect to MongoDB with safety guard
 * @param {object} options Override options (e.g. { dbName, uri })
 * @returns {Promise<typeof mongoose>}
 */
async function connectDB(options = {}) {
  const uri = options.uri || config.mongodb.uri;
  const dbName = options.dbName || config.mongodb.dbName;

  // SAFETY GUARD: Refuse to run tests against real/production database
  if (config.isTest) {
    if (!dbName || !dbName.includes('_test')) {
      throw new Error(
        `[HÀNG RÀO AN TOÀN DỮ LIỆU]: Từ chối chạy kiểm thử trên cơ sở dữ liệu "${dbName}". ` +
        `Tên database dùng cho kiểm thử bắt buộc phải chứa hậu tố "_test".`
      );
    }
  }

  if (!uri) {
    throw new Error('Không thể kết nối MongoDB: MONGODB_URI rỗng.');
  }

  try {
    // If already connected to the same DB, reuse
    if (mongoose.connection.readyState === 1 && mongoose.connection.name === dbName) {
      return mongoose;
    }

    // If connected to another DB, disconnect first
    if (mongoose.connection.readyState !== 0) {
      await mongoose.disconnect();
    }

    await mongoose.connect(uri, {
      dbName,
      serverSelectionTimeoutMS: 8000,
      connectTimeoutMS: 10000,
    });

    if (!config.isTest) {
      console.log(`[MongoDB] Kết nối thành công đến database: "${dbName}" (${maskUri(uri)})`);
    }

    return mongoose;
  } catch (error) {
    console.error(`[MongoDB] Lỗi kết nối đến "${dbName}": ${error.message}`);
    throw error;
  }
}

/**
 * Disconnect from MongoDB
 */
async function disconnectDB() {
  if (mongoose.connection.readyState !== 0) {
    await mongoose.disconnect();
  }
}

module.exports = {
  connectDB,
  disconnectDB,
  mongoose,
};
