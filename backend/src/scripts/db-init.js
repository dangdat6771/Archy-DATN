/**
 * db-init.js
 * Script khởi tạo collections và indexes trong MongoDB theo DATABASE.md.
 * Hoàn toàn IDEMPOTENT: chạy nhiều lần không gây lỗi, không ghi đè, không xóa dữ liệu.
 */

const { config, validateConfig, maskUri } = require('../config');
const { connectDB, disconnectDB, mongoose } = require('../database/connection');

const SCHEMA_DEFINITIONS = [
  {
    name: 'users',
    indexes: [
      { key: { email: 1 }, options: { unique: true, name: 'uniq_email' } },
      { key: { role: 1 }, options: { name: 'idx_role' } },
      { key: { status: 1 }, options: { name: 'idx_status' } },
    ],
  },
  {
    name: 'sessions',
    indexes: [
      { key: { refreshTokenHash: 1 }, options: { unique: true, name: 'uniq_refreshTokenHash' } },
      { key: { userId: 1 }, options: { name: 'idx_userId' } },
      { key: { familyId: 1 }, options: { name: 'idx_familyId' } },
      { key: { expiresAt: 1 }, options: { expireAfterSeconds: 0, name: 'ttl_expiresAt' } },
    ],
  },
  {
    name: 'topics',
    indexes: [
      { key: { slug: 1 }, options: { unique: true, name: 'uniq_slug' } },
      { key: { status: 1, order: 1 }, options: { name: 'idx_status_order' } },
    ],
  },
  {
    name: 'exercises',
    indexes: [
      { key: { topicId: 1, status: 1, order: 1 }, options: { name: 'idx_topic_status_order' } },
      { key: { status: 1, skill: 1, level: 1 }, options: { name: 'idx_status_skill_level' } },
    ],
  },
  {
    name: 'audioAssets',
    indexes: [
      { key: { storageKey: 1 }, options: { unique: true, name: 'uniq_storageKey' } },
    ],
  },
  {
    name: 'attempts',
    indexes: [
      { key: { userId: 1, submissionId: 1 }, options: { unique: true, name: 'uniq_user_submission' } },
      { key: { userId: 1, submittedAt: -1 }, options: { name: 'idx_user_submittedAt' } },
      { key: { userId: 1, topicId: 1, submittedAt: -1 }, options: { name: 'idx_user_topic_submittedAt' } },
    ],
  },
];

async function initializeDatabase() {
  console.log('='.repeat(70));
  console.log(' KHỞI TẠO COLLECTIONS VÀ INDEXES MONGODB (IDEMPOTENT)');
  console.log('='.repeat(70));

  try {
    validateConfig();
    console.log(`[1] Đích: ${config.mongodb.dbName} (${maskUri(config.mongodb.uri)})`);

    await connectDB();
    const db = mongoose.connection.db;

    // Lấy danh sách collection hiện có
    const existingCols = await db.listCollections().toArray();
    const existingNames = new Set(existingCols.map((c) => c.name));

    console.log(`\n[2] Bắt đầu khởi tạo/xác minh các collections và indexes:`);

    for (const schema of SCHEMA_DEFINITIONS) {
      console.log(`\n    -> Xử lý collection: "${schema.name}"`);

      // Tạo collection nếu chưa có
      if (!existingNames.has(schema.name)) {
        await db.createCollection(schema.name);
        console.log(`       [Tạo mới] Đã tạo collection "${schema.name}"`);
      } else {
        console.log(`       [Đã tồn tại] Collection "${schema.name}" đã có sẵn`);
      }

      const col = db.collection(schema.name);

      // Tạo các indexes
      for (const idx of schema.indexes) {
        try {
          await col.createIndex(idx.key, idx.options);
          console.log(`       [Index] ${idx.options.name || JSON.stringify(idx.key)}: OK`);
        } catch (err) {
          // Bỏ qua nếu index đã tồn tại với options tương đương
          if (err.codeName === 'IndexOptionsConflict' || err.code === 85) {
            console.log(`       [Index] ${idx.options.name}: Đã tồn tại với options cũ`);
          } else {
            throw err;
          }
        }
      }
    }

    console.log('\n' + '='.repeat(70));
    console.log(' KHỞI TẠO HOÀN TẤT VÀ AN TOÀN');
    console.log('='.repeat(70));

    await disconnectDB();
    process.exit(0);
  } catch (error) {
    console.error('\n' + '!'.repeat(70));
    console.error(` LỖI KHỞI TẠO DATABASE: ${error.message}`);
    console.error('!'.repeat(70));

    await disconnectDB().catch(() => {});
    process.exit(1);
  }
}

initializeDatabase();
