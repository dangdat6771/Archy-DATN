const { Pool } = require('pg');
const { config } = require('../config');

let pool = null;
let connected = false;

async function connectDB() {
  if (config.database.provider !== 'postgres') throw new Error('DATABASE_PROVIDER phải được đặt thành postgres trong backend/.env');
  if (!config.database.url) throw new Error('Thiếu DATABASE_URL trong backend/.env');
  if (!pool) {
    pool = new Pool({ connectionString: config.database.url, application_name: 'archy-backend', max: 10, idleTimeoutMillis: 30000, connectionTimeoutMillis: 5000 });
    pool.on('error', (error) => {
      connected = false;
      console.error('[PostgreSQL] Lỗi kết nối nhàn rỗi:', error.message);
    });
  }
  try {
    await pool.query('SELECT 1');
    connected = true;
    console.log('[PostgreSQL] Đã kết nối database Archy.');
    
    // Đăng ký adapter PostgreSQL vào repositories
    const { postgresAdapter } = require('./postgres.adapter');
    const { setRepositoryAdapter } = require('./repositories');
    setRepositoryAdapter(postgresAdapter);

    // Đảm bảo constraint exercises_type_check hỗ trợ listening_word_order và listening_image_choice
    try {
      await pool.query(`
        ALTER TABLE exercises DROP CONSTRAINT IF EXISTS exercises_type_check;
        ALTER TABLE exercises ADD CONSTRAINT exercises_type_check CHECK (
          type::text = ANY (ARRAY[
            'listening_general',
            'listening_mcq',
            'listening_fill_blank',
            'listening_word_order',
            'listening_image_choice',
            'speaking_shadowing',
            'speaking_guided',
            'speaking_roleplay',
            'speaking_situational'
          ]::text[])
        );
      `);
    } catch (migErr) {
      console.warn('[PostgreSQL] Cảnh báo cập nhật exercises_type_check:', migErr.message);
    }

    return pool;
  } catch (error) {
    connected = false;
    await pool.end().catch(() => {});
    pool = null;
    throw new Error(`Không thể kết nối PostgreSQL: ${error.message}`);
  }
}

function getPool() {
  if (!pool || !connected) {
    const error = new Error('PostgreSQL chưa được kết nối.');
    error.statusCode = 503;
    error.code = 'DATABASE_NOT_CONNECTED';
    throw error;
  }
  return pool;
}
function getConnectionStatus() { return connected ? 'connected' : 'disconnected'; }
async function disconnectDB() {
  connected = false;
  if (pool) {
    const currentPool = pool;
    pool = null;
    await currentPool.end();
  }
}
module.exports = { connectDB, disconnectDB, getPool, getConnectionStatus };
