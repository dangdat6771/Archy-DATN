const path = require('path');
const dotenv = require('dotenv');

// Load .env from backend directory or project root
dotenv.config({ path: path.resolve(__dirname, '../../.env') });

const nodeEnv = process.env.NODE_ENV || 'development';
const isTest = nodeEnv === 'test';

const config = {
  env: nodeEnv,
  isProduction: nodeEnv === 'production',
  isTest,
  isDev: nodeEnv === 'development',
  port: parseInt(process.env.PORT, 10) || 3000,

  database: {
    provider: process.env.DATABASE_PROVIDER || 'none',
    url: process.env.DATABASE_URL || '',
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
    geminiApiKey: process.env.GEMINI_API_KEY || '',
    geminiModel: process.env.GEMINI_MODEL || 'gemini-2.5-flash',
    sttProvider: process.env.STT_PROVIDER || 'gemini',
    feedbackEnabled: process.env.AI_FEEDBACK_ENABLED !== 'false',
    dailyLimits: {
      roleplaySessions: parseInt(process.env.AI_LIMIT_ROLEPLAY_SESSIONS, 10) || 2,
      vocabLookups: parseInt(process.env.AI_LIMIT_VOCAB_LOOKUPS, 10) || 20,
      mistakeExplains: parseInt(process.env.AI_LIMIT_MISTAKE_EXPLAINS, 10) || 15,
      speakingEvals: parseInt(process.env.AI_LIMIT_SPEAKING_EVALS, 10) || 10,
      roleplayHints: parseInt(process.env.AI_LIMIT_ROLEPLAY_HINTS, 10) || 10,
      maxRoleplayTurnsPerSession: parseInt(process.env.AI_MAX_ROLEPLAY_TURNS, 10) || 12,
    },
  },

  r2: {
    accountId: process.env.R2_ACCOUNT_ID || '',
    accessKeyId: process.env.R2_ACCESS_KEY_ID || '',
    secretAccessKey: process.env.R2_SECRET_ACCESS_KEY || '',
    bucketName: process.env.R2_BUCKET_NAME || '',
    publicUrl: (process.env.R2_PUBLIC_URL || '').replace(/\/+$/, ''),
  },

  attempts: {
    resumeTtlHours: parseInt(process.env.ATTEMPT_RESUME_TTL_HOURS, 10) || 24,
    abandonedRetentionDays: parseInt(process.env.ATTEMPT_ABANDONED_RETENTION_DAYS, 10) || 30,
    challengeMaxAttempts24h: parseInt(process.env.CHALLENGE_MAX_ATTEMPTS_24H, 10) || 1,
  },

};

/**
 * Validate essential configuration
 * Throws clear error if configuration is invalid
 */
function validateConfig() {
  const errors = [];

  if (config.database.provider !== 'postgres') errors.push('DATABASE_PROVIDER ph?i l? postgres trong backend/.env');
  if (!config.database.url) errors.push('Thi?u DATABASE_URL trong backend/.env');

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
};
