/**
 * fix-session-index.js
 * Script khắc phục lỗi index sai uniq_refreshTokenHash trên collection sessions.
 * Đổi sang index đúng uniq_tokenHash theo DATABASE.md §5.2.
 */

const { connectDB, disconnectDB, mongoose } = require('../database/connection');

async function fixSessionIndex() {
  console.log('='.repeat(70));
  console.log(' SỬA CHỮA INDEX CHO COLLECTION SESSIONS');
  console.log('='.repeat(70));

  try {
    await connectDB();

    const db = mongoose.connection.db;
    const collection = db.collection('sessions');

    const existingIndexes = await collection.indexes();
    console.log('\nDanh sách indexes hiện tại trên collection sessions:');
    existingIndexes.forEach((idx) => {
      console.log(` - ${idx.name}: ${JSON.stringify(idx.key)}`);
    });

    const hasWrongIndex = existingIndexes.some((idx) => idx.name === 'uniq_refreshTokenHash');
    if (hasWrongIndex) {
      console.log('\n[PHÁT HIỆN] Index sai "uniq_refreshTokenHash" đang tồn tại. Đang xóa...');
      await collection.dropIndex('uniq_refreshTokenHash');
      console.log('[THÀNH CÔNG] Đã xóa index sai "uniq_refreshTokenHash".');
    } else {
      console.log('\n[THÔNG TIN] Không tìm thấy index "uniq_refreshTokenHash".');
    }

    // Đảm bảo index đúng tồn tại
    const hasCorrectIndex = existingIndexes.some(
      (idx) => idx.name === 'uniq_tokenHash' || (idx.key && idx.key.tokenHash === 1)
    );

    if (!hasCorrectIndex) {
      console.log('\nĐang tạo index đúng "uniq_tokenHash" trên trường tokenHash...');
      await collection.createIndex({ tokenHash: 1 }, { unique: true, name: 'uniq_tokenHash' });
      console.log('[THÀNH CÔNG] Đã tạo index "uniq_tokenHash".');
    } else {
      console.log('[THÔNG TIN] Index đúng trên tokenHash đã tồn tại.');
    }

    console.log('\nHoàn tất! Các phiên đăng nhập sẽ hoạt động bình thường.');
    console.log('='.repeat(70));

    await disconnectDB();
    process.exit(0);
  } catch (error) {
    console.error('\n[LỖI SỬA INDEX]:', error.message);
    await disconnectDB().catch(() => {});
    process.exit(1);
  }
}

fixSessionIndex();
