const { connectDB, disconnectDB } = require('../database/connection');
const authService = require('../modules/auth/auth.service');
const { verifyAccessToken } = require('../modules/auth/auth.utils');
const { repositories } = require('../database/repositories');

async function runAuthTests() {
  console.log('================================================================');
  console.log('🧪 BẮT ĐẦU KIỂM THỬ TỰ ĐỘNG: LUỒNG ĐĂNG NHẬP (AUTH FLOW)');
  console.log('================================================================\n');

  await connectDB();

  let passedTests = 0;
  let totalTests = 0;

  function assert(condition, message) {
    totalTests++;
    if (condition) {
      console.log(`  ✅ [PASS] ${message}`);
      passedTests++;
    } else {
      console.error(`  ❌ [FAIL] ${message}`);
      throw new Error(`Test assertion failed: ${message}`);
    }
  }

  try {
    // TEST 1: Admin Web Đăng nhập thành công
    console.log('--- Test 1: Đăng nhập Web Admin ---');
    const adminRes = await authService.login({
      email: 'admin@archy.edu.vn',
      password: 'Admin@12345',
      clientType: 'web',
    });
    assert(adminRes.accessToken, 'Admin có accessToken');
    assert(adminRes.user.role === 'admin', 'Role của Admin chính xác');
    assert(adminRes.user.email === 'admin@archy.edu.vn', 'Email của Admin chính xác');
    const decodedAdmin = verifyAccessToken(adminRes.accessToken);
    assert(decodedAdmin.role === 'admin', 'JWT payload chứa role admin');

    // TEST 2: Sinh viên Mobile Đăng nhập thành công
    console.log('\n--- Test 2: Đăng nhập App Sinh viên (Mobile) ---');
    const studentRes = await authService.login({
      email: 'minhanh.k22@arch.edu.vn',
      password: 'Student@12345',
      clientType: 'mobile',
    });
    assert(studentRes.accessToken, 'Sinh viên có accessToken');
    assert(studentRes.refreshToken, 'Sinh viên có refreshToken (cho mobile)');
    assert(studentRes.user.role === 'student', 'Role của Sinh viên chính xác');
    assert(studentRes.user.displayName === 'Nguyễn Minh Anh', 'Tên sinh viên chính xác');

    // TEST 3: Sinh viên cố tình đăng nhập vào Web Admin -> Bị chặn 403
    console.log('\n--- Test 3: Sinh viên cố đăng nhập vào Web Admin (Bị chặn 403) ---');
    let blockedWeb = false;
    try {
      await authService.login({
        email: 'minhanh.k22@arch.edu.vn',
        password: 'Student@12345',
        clientType: 'web',
      });
    } catch (err) {
      if (err.statusCode === 403 || err.code === 'FORBIDDEN') {
        blockedWeb = true;
      }
    }
    assert(blockedWeb, 'Hệ thống chặn thành công sinh viên truy cập Web Admin (403 FORBIDDEN)');

    // TEST 4: Đăng nhập sai mật khẩu -> Bị chặn 401
    console.log('\n--- Test 4: Đăng nhập sai mật khẩu (Bị chặn 401) ---');
    let wrongPwdBlocked = false;
    try {
      await authService.login({
        email: 'admin@archy.edu.vn',
        password: 'SaiMatKhau123',
        clientType: 'web',
      });
    } catch (err) {
      if (err.statusCode === 401) {
        wrongPwdBlocked = true;
      }
    }
    assert(wrongPwdBlocked, 'Hệ thống từ chối mật khẩu sai (401 INVALID_CREDENTIALS)');

    // TEST 5: Cơ chế xoay vòng Refresh Token (Token Rotation)
    console.log('\n--- Test 5: Cơ chế xoay vòng Refresh Token (Token Rotation) ---');
    const oldRefreshToken = studentRes.refreshToken;
    const refreshRes = await authService.refresh({
      refreshToken: oldRefreshToken,
      clientType: 'mobile',
    });
    assert(refreshRes.accessToken, 'Cấp access token mới thành công');
    assert(refreshRes.refreshToken && refreshRes.refreshToken !== oldRefreshToken, 'Đã xoay vòng cấp refresh token mới khác token cũ');

    // TEST 6: Phát hiện Token Reuse Attack (Kẻ gian dùng lại token cũ)
    console.log('\n--- Test 6: Phát hiện Token Reuse Attack (Kẻ gian dùng lại token cũ) ---');
    let reuseDetected = false;
    try {
      await authService.refresh({
        refreshToken: oldRefreshToken, // Token cũ đã bị xoay vòng
        clientType: 'mobile',
      });
    } catch (err) {
      if (err.code === 'TOKEN_REUSE_DETECTED') {
        reuseDetected = true;
      }
    }
    assert(reuseDetected, 'Hệ thống phát hiện token cũ bị dùng lại và lập tức thu hồi toàn bộ chuỗi token!');

    // TEST 7: Đăng xuất thu hồi session
    console.log('\n--- Test 7: Đăng xuất người dùng ---');
    const logoutRes = await authService.logout({
      refreshToken: refreshRes.refreshToken,
    });
    assert(logoutRes.message === 'Đăng xuất thành công', 'Đăng xuất thành công');

    // TEST 8: Admin tạo tài khoản sinh viên mới
    console.log('\n--- Test 8: Admin tạo tài khoản sinh viên mới & Quản lý người dùng ---');
    const userService = require('../modules/users/user.service');
    const testEmail = `test.student.${Date.now()}@arch.edu.vn`;
    const newStudent = await userService.createStudent({
      email: testEmail,
      displayName: 'Sinh viên Thử Nghiệm',
      createdByAdminId: adminRes.user.id,
    });
    assert(newStudent.user.email === testEmail, 'Tạo sinh viên thành công');
    assert(newStudent.temporaryPassword && newStudent.temporaryPassword.length >= 10, 'Hệ thống tự sinh mật khẩu tạm bảo mật');
    assert(newStudent.user.mustChangePassword === true, 'Đánh dấu cờ bắt buộc đổi mật khẩu');

    // TEST 9: Admin Reset mật khẩu sinh viên
    console.log('\n--- Test 9: Admin Reset mật khẩu sinh viên ---');
    const resetRes = await userService.resetPassword(newStudent.user.id, adminRes.user.id);
    assert(resetRes.temporaryPassword, 'Cấp lại mật khẩu tạm mới thành công');

    console.log('\n================================================================');
    console.log(`🎉 TẤT CẢ KIỂM THỬ HOÀN TẤT: ${passedTests}/${totalTests} TESTS ĐẠT!`);
    console.log('================================================================');
  } catch (error) {
    console.error('LỖI KIỂM THỬ:', error.message);
    process.exit(1);
  } finally {
    await disconnectDB();
  }
}

if (require.main === module) {
  runAuthTests();
}

module.exports = { runAuthTests };
