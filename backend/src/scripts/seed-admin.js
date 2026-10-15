/**
 * seed-admin.js
 * Script CLI tạo tài khoản quản trị viên (Admin) đầu tiên cho hệ thống.
 * Tuân thủ quyết định A8:
 * - Chỉ tạo khi CHƯA có bất kỳ admin nào.
 * - Mật khẩu sinh ngẫu nhiên an toàn.
 * - In ra console một lần duy nhất, không ghi vào log hay file.
 * - Yêu cầu đổi mật khẩu ở lần đăng nhập đầu tiên (mustChangePassword = true).
 */

const { connectDB, disconnectDB } = require('../database/connection');
const User = require('../modules/users/user.model');
const { generateRandomPassword } = require('../modules/auth/auth.utils');

async function seedInitialAdmin() {
  console.log('='.repeat(70));
  console.log(' KHỞI TẠO TÀI KHOẢN ADMIN ĐẦU TIÊN (CLI BOOTSTRAP)');
  console.log('='.repeat(70));

  try {
    await connectDB();

    // 1. Kiểm tra xem đã có admin nào tồn tại chưa
    const existingAdmin = await User.findOne({ role: 'admin' });
    if (existingAdmin) {
      console.log(`\n[CẢNH BÁO] Hệ thống đã tồn tại tài khoản admin: ${existingAdmin.email}`);
      console.log('Lệnh bootstrap admin chỉ được phép chạy khi hệ thống chưa có admin nào.');
      console.log('Nếu bạn quên mật khẩu, hãy liên hệ quản trị viên cơ sở dữ liệu.');
      await disconnectDB();
      process.exit(0);
    }

    // 2. Lấy tham số email và tên từ arguments hoặc env
    const args = process.argv.slice(2);
    let email = process.env.ADMIN_EMAIL || 'admin@archy.edu.vn';
    let displayName = process.env.ADMIN_NAME || 'Quản Trị Viên';

    for (const arg of args) {
      if (arg.startsWith('--email=')) {
        email = arg.split('=')[1].trim();
      }
      if (arg.startsWith('--name=')) {
        displayName = arg.split('=')[1].trim();
      }
    }

    // 3. Sinh mật khẩu ngẫu nhiên an toàn (12 ký tự)
    const temporaryPassword = generateRandomPassword(12);
    const passwordHash = await User.hashPassword(temporaryPassword);

    // 4. Tạo tài khoản admin
    const adminUser = await User.create({
      email: email.toLowerCase().trim(),
      displayName,
      passwordHash,
      role: 'admin',
      status: 'active',
      mustChangePassword: true,
      createdBy: null,
    });

    console.log('\n[THÀNH CÔNG] Đã tạo tài khoản quản trị viên đầu tiên:');
    console.log('-'.repeat(70));
    console.log(` Email:              ${adminUser.email}`);
    console.log(` Tên hiển thị:       ${adminUser.displayName}`);
    console.log(` Mật khẩu tạm thời:  ${temporaryPassword}`);
    console.log('-'.repeat(70));
    console.log('LƯU Ý BẢO MẬT:');
    console.log('1. Mật khẩu này chỉ được hiển thị DUY NHẤT MỘT LẦN ở màn hình này.');
    console.log('2. Bắt buộc phải đổi mật khẩu ở lần đăng nhập đầu tiên.');
    console.log('3. Hãy sao chép và lưu mật khẩu vào trình quản lý mật khẩu của bạn ngay bây giờ.');
    console.log('='.repeat(70));

    await disconnectDB();
    process.exit(0);
  } catch (error) {
    console.error('\n[LỖI TẠO ADMIN]:', error.message);
    await disconnectDB().catch(() => {});
    process.exit(1);
  }
}

seedInitialAdmin();
