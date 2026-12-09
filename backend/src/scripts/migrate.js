const fs = require('fs');
const path = require('path');
const { Pool } = require('pg');
const { config } = require('../config');

async function runMigrations() {
  console.log('[Migration] Bắt đầu chạy di chuyển dữ liệu...');
  console.log('[Migration] Database URL:', config.database.url.replace(/:[^:@]+@/, ':****@'));

  const pool = new Pool({
    connectionString: config.database.url,
    connectionTimeoutMillis: 5000,
  });

  try {
    const client = await pool.connect();
    console.log('[Migration] Kết nối PostgreSQL thành công!');

    const migrationsDir = path.resolve(__dirname, '../database/migrations');
    const files = fs.readdirSync(migrationsDir).filter((f) => f.endsWith('.sql')).sort();

    for (const file of files) {
      console.log(`[Migration] Đang thực thi: ${file}...`);
      const sql = fs.readFileSync(path.join(migrationsDir, file), 'utf8');
      await client.query(sql);
      console.log(`[Migration] Hoàn thành: ${file} ✓`);
    }

    // Kiểm tra số lượng người dùng đã khởi tạo
    const userRes = await client.query('SELECT id, email, display_name, role, status FROM users ORDER BY role');
    console.log('[Migration] Danh sách người dùng hiện có trong Database:');
    console.table(userRes.rows);

    // Kiểm tra các chủ đề đã khởi tạo
    const topicRes = await client.query('SELECT id, sort_order, title, title_vi, category, cefr_level, status FROM topics ORDER BY sort_order');
    console.log('[Migration] Danh sách chủ đề Đà Nẵng hiện có trong Database:');
    console.table(topicRes.rows);

    // Kiểm tra các bài học/bài tập đã khởi tạo
    const exRes = await client.query('SELECT id, category, type, title, status FROM exercises ORDER BY category, sort_order');
    console.log('[Migration] Danh sách bài học & bài Nghe hiểu tổng quát hiện có trong Database:');
    console.table(exRes.rows);

    client.release();
    console.log('[Migration] Tất cả di chuyển bảng đã hoàn tất thành công!');
  } catch (error) {
    console.error('[Migration] LỖI thực thi migration:', error.message);
    process.exit(1);
  } finally {
    await pool.end();
  }
}

if (require.main === module) {
  runMigrations();
}

module.exports = { runMigrations };
