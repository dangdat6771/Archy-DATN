const path = require('path');
const dotenv = require('dotenv');

// Load .env from backend directory or project root
dotenv.config({ path: path.resolve(__dirname, '../../.env') });

/**
 * Mask sensitive credentials in MongoDB URI for safe diagnostics
 * @param {string} uri
 * @returns {string}
 */
function maskUri(uri) {
  if (!uri || typeof uri !== 'string') return '[KHÔNG CÓ URI]';
  try {
    return uri.replace(/\/\/([^:]+):([^@]+)@/, '//***:***@');
  } catch {
    return '[URI KHÔNG HỢP LỆ]';
  }
}

const nodeEnv = process.env.NODE_ENV || 'development';
const isTest = nodeEnv === 'test';

const config = {
  env: nodeEnv,
  isProduction: nodeEnv === 'production',
  isTest,
  isDev: nodeEnv === 'development',
  port: parseInt(process.env.PORT, 10) || 3000,

  mongodb: {
    uri: process.env.MONGODB_URI || '',
    dbName: isTest
      ? (process.env.MONGODB_TEST_DB_NAME || 'architecture_english_test')
      : (process.env.MONGODB_DB_NAME || 'architecture_english'),
    prodDbName: process.env.MONGODB_DB_NAME || 'architecture_english',
    testDbName: process.env.MONGODB_TEST_DB_NAME || 'architecture_english_test',
  },

  jwt: {
    accessSecret: process.env.JWT_ACCESS_SECRET || 'dev_jwt_access_secret_do_not_use_in_prod_min_32_chars',
    accessExpiresIn: process.env.JWT_ACCESS_EXPIRES_IN || '15m',
    refreshSecret: process.env.JWT_REFRESH_SECRET || 'dev_jwt_refresh_secret_do_not_use_in_prod_min_32_chars',
    refreshExpiresIn: process.env.JWT_REFRESH_EXPIRES_IN || '14d',
  },

  cors: {
    origin: process.env.CORS_ORIGIN || 'http://localhost:5173',
  },

  audio: {
    storagePath: process.env.AUDIO_STORAGE_PATH || './storage/audio',
  },

  ai: {
    sttProvider: process.env.STT_PROVIDER || 'mock',
    feedbackEnabled: process.env.AI_FEEDBACK_ENABLED === 'true',
  },

  maskUri,
};

/**
 * Validate essential configuration
 * Throws clear error if configuration is invalid
 */
function validateConfig() {
  const errors = [];

  if (!isTest && !config.mongodb.uri) {
    errors.push('Thiếu biến môi trường bắt buộc: MONGODB_URI trong backend/.env');
  }

  if (config.port <= 0 || isNaN(config.port)) {
    errors.push(`Cổng PORT không hợp lệ: ${process.env.PORT}`);
  }

  if (errors.length > 0) {
    throw new Error(`[LỖI CẤU HÌNH HỆ THỐNG]\n- ${errors.join('\n- ')}`);
  }

  return true;
}

module.exports = {
  config,
  validateConfig,
  maskUri,
};
