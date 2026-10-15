/**
 * reset-admin-password.js
 * Script CLI hỗ trợ đặt lại mật khẩu cho tài khoản Admin trong môi trường phát triển.
 * Cách dùng:
 *   node src/scripts/reset-admin-password.js --password=MatKhauMoiCuaBan123
 * Hoặc nếu không truyền --password, script sẽ tự sinh mật khẩu ngẫu nhiên an toàn.
 */

const { connectDB, disconnectDB } = require('../database/connection');
const User = require('../modules/users/user.model');
const { generateRandomPassword } = require('../modules/auth/auth.utils');

async function resetAdminPassword() {
  console.log('='.repeat(70));
  console.log(' ĐẶT LẠI MẬT KHẨU TÀI KHOẢN ADMIN (CLI UTILITY)');
  console.log('='.repeat(70));

  try {
    await connectDB();

    const admin = await User.findOne({ role: 'admin' });
    if (!admin) {
      console.log('\n[LỖI] Không tìm thấy bất kỳ tài khoản admin nào trong database.');
      console.log('Vui lòng chạy lệnh "npm run admin:create" để khởi tạo admin đầu tiên.');
      await disconnectDB();
      process.exit(1);
    }

    // Đọc mật khẩu mới từ command line arguments nếu có
    const args = process.argv.slice(2);
    let newPassword = '';
    for (const arg of args) {
      if (arg.startsWith('--password=')) {
        newPassword = arg.split('=')[1].trim();
      }
    }

    let isCustom = true;
    if (!newPassword) {
      newPassword = generateRandomPassword(12);
      isCustom = false;
    } else if (newPassword.length < 8) {
      console.log('\n[LỖI] Mật khẩu mới phải có độ dài tối thiểu 8 ký tự.');
      await disconnectDB();
      process.exit(1);
    }

    // Băm mật khẩu mới và cập nhật
    const passwordHash = await User.hashPassword(newPassword);
    admin.passwordHash = passwordHash;
    admin.tokenVersion = (admin.tokenVersion || 0) + 1; // Hủy tất cả phiên cũ
    admin.status = 'active';
    admin.mustChangePassword = !isCustom; // Nếu tự đặt mật khẩu riêng thì không bắt đổi lại
    await admin.save();

    console.log('\n[THÀNH CÔNG] Đã cập nhật mật khẩu cho tài khoản quản trị:');
    console.log('-'.repeat(70));
    console.log(` Email:        ${admin.email}`);
    console.log(` Tên:          ${admin.displayName}`);
    console.log(` Mật khẩu mới: ${newPassword}`);
    console.log('-'.repeat(70));
    console.log('Bây giờ bạn có thể dùng tài khoản và mật khẩu này để đăng nhập vào trang Admin:');
    console.log('http://localhost:5173/login\n');
    console.log('='.repeat(70));

    await disconnectDB();
    process.exit(0);
  } catch (error) {
    console.error('\n[LỖI ĐẶT LẠI MẬT KHẨU]:', error.message);
    await disconnectDB().catch(() => {});
    process.exit(1);
  }
}

resetAdminPassword();
