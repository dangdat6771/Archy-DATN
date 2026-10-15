/**
 * db-check.js
 * Script kiểm tra kết nối MongoDB Atlas chỉ đọc (read-only).
 * Tuyệt đối không in mật khẩu, không sửa đổi dữ liệu.
 */

const { config, validateConfig, maskUri } = require('../config');
const { connectDB, disconnectDB, mongoose } = require('../database/connection');

async function checkDatabase() {
  console.log('='.repeat(70));
  console.log(' KIỂM TRA KẾT NỐI MONGODB ATLAS (READ-ONLY)');
  console.log('='.repeat(70));

  try {
    // 1. Kiểm tra cấu hình
    validateConfig();
    console.log(`[1] Cấu hình môi trường:`);
    console.log(`    - NODE_ENV: ${config.env}`);
    console.log(`    - MONGODB_URI: ${maskUri(config.mongodb.uri)}`);
    console.log(`    - Target Database: ${config.mongodb.dbName}`);

    // 2. Thử kết nối
    console.log(`\n[2] Đang thiết lập kết nối tới MongoDB Atlas...`);
    const startTime = Date.now();
    await connectDB();
    const duration = Date.now() - startTime;
    console.log(`    -> Kết nối THÀNH CÔNG trong ${duration}ms!`);

    // 3. Ping admin database
    console.log(`\n[3] Gửi lệnh ping kiểm tra trạng thái cluster...`);
    const adminDb = mongoose.connection.db.admin();
    const pingResult = await adminDb.ping();
    console.log(`    -> Ping phản hồi:`, pingResult);

    // 4. Liệt kê các collections hiện có
    console.log(`\n[4] Kiểm tra các collections trong database "${mongoose.connection.name}"...`);
    const collections = await mongoose.connection.db.listCollections().toArray();
    
    if (collections.length === 0) {
      console.log(`    -> Database "${mongoose.connection.name}" hiện đang trống (chưa có collection nào).`);
      console.log(`    -> Sẵn sàng để khởi tạo schema với lệnh: npm run db:init`);
    } else {
      console.log(`    -> Tìm thấy ${collections.length} collection(s):`);
      collections.forEach((col, idx) => {
        console.log(`       ${idx + 1}. ${col.name} (loại: ${col.type || 'collection'})`);
      });
    }

    console.log('\n' + '='.repeat(70));
    console.log(' KẾT QUẢ: KẾT NỐI ATLAS HỢP LỆ VÀ SẴN SÀNG HOẠT ĐỘNG');
    console.log('='.repeat(70));

    await disconnectDB();
    process.exit(0);
  } catch (error) {
    console.error('\n' + '!'.repeat(70));
    console.error(' KẾT NỐI THẤT BẠI:');
    console.error(` - Thông báo: ${error.message}`);
    if (error.code) {
      console.error(` - Mã lỗi Mongo: ${error.code}`);
    }
    console.error('\n Hướng dẫn xử lý:');
    console.error(' 1. Kiểm tra IP của bạn đã được thêm vào "Network Access" trên MongoDB Atlas chưa.');
    console.error(' 2. Kiểm tra lại username/password trong MONGODB_URI tại file backend/.env.');
    console.error(' 3. Đảm bảo cluster Atlas đang ở trạng thái hoạt động (Active).');
    console.error('!'.repeat(70));

    await disconnectDB().catch(() => {});
    process.exit(1);
  }
}

checkDatabase();
