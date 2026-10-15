const request = require('supertest');
const app = require('../src/app');
const { connectDB, disconnectDB } = require('../src/database/connection');
const User = require('../src/modules/users/user.model');
const Session = require('../src/modules/auth/session.model');

describe('Auth & Session Management API (M2)', () => {
  beforeAll(async () => {
    await connectDB({ dbName: 'architecture_english_test' });
  });

  beforeEach(async () => {
    await User.deleteMany({});
    await Session.deleteMany({});
  });

  afterAll(async () => {
    await User.deleteMany({});
    await Session.deleteMany({});
    await disconnectDB();
  });

  describe('POST /api/v1/auth/login', () => {
    it('Đăng nhập thành công với clientType = mobile trả về accessToken và refreshToken trong body', async () => {
      const passwordHash = await User.hashPassword('Password123');
      await User.create({
        email: 'student@archy.edu.vn',
        displayName: 'Nguyễn Văn A',
        passwordHash,
        role: 'student',
        status: 'active',
      });

      const res = await request(app).post('/api/v1/auth/login').send({
        email: 'student@archy.edu.vn',
        password: 'Password123',
        clientType: 'mobile',
      });

      expect(res.status).toBe(200);
      expect(res.body.success).toBe(true);
      expect(res.body.data.accessToken).toBeDefined();
      expect(res.body.data.refreshToken).toBeDefined();
      expect(res.body.data.user.email).toBe('student@archy.edu.vn');
      expect(res.body.data.user.displayName).toBe('Nguyễn Văn A');
      expect(res.body.data.user.passwordHash).toBeUndefined();
    });

    it('Đăng nhập thành công với clientType = web thiết lập HttpOnly cookie và không trả refreshToken trong body', async () => {
      const passwordHash = await User.hashPassword('AdminPass123');
      await User.create({
        email: 'admin@archy.edu.vn',
        displayName: 'Admin User',
        passwordHash,
        role: 'admin',
        status: 'active',
      });

      const res = await request(app).post('/api/v1/auth/login').send({
        email: 'admin@archy.edu.vn',
        password: 'AdminPass123',
        clientType: 'web',
      });

      expect(res.status).toBe(200);
      expect(res.body.success).toBe(true);
      expect(res.body.data.accessToken).toBeDefined();
      expect(res.body.data.refreshToken).toBeUndefined(); // Không trả trong body
      expect(res.headers['set-cookie']).toBeDefined();
      expect(res.headers['set-cookie'][0]).toContain('refreshToken=');
      expect(res.headers['set-cookie'][0]).toContain('HttpOnly');
    });

    it('Đăng nhập thất bại khi sai mật khẩu trả về 401 INVALID_CREDENTIALS', async () => {
      const passwordHash = await User.hashPassword('Password123');
      await User.create({
        email: 'student@archy.edu.vn',
        displayName: 'Sinh Viên',
        passwordHash,
        role: 'student',
        status: 'active',
      });

      const res = await request(app).post('/api/v1/auth/login').send({
        email: 'student@archy.edu.vn',
        password: 'WrongPassword',
      });

      expect(res.status).toBe(401);
      expect(res.body.success).toBe(false);
      expect(res.body.error.code).toBe('INVALID_CREDENTIALS');
    });

    it('Đăng nhập bị từ chối với tài khoản disabled bằng thông báo chung 401 để không lộ trạng thái', async () => {
      const passwordHash = await User.hashPassword('Password123');
      await User.create({
        email: 'disabled@archy.edu.vn',
        displayName: 'Bị Khóa',
        passwordHash,
        role: 'student',
        status: 'disabled',
      });

      const res = await request(app).post('/api/v1/auth/login').send({
        email: 'disabled@archy.edu.vn',
        password: 'Password123',
      });

      expect(res.status).toBe(401);
      expect(res.body.success).toBe(false);
      expect(res.body.error.code).toBe('INVALID_CREDENTIALS');
    });
  });

  describe('POST /api/v1/auth/refresh (Xoay vòng & Phát hiện tái sử dụng)', () => {
    it('Xoay vòng refresh token thành công, trả về cặp token mới', async () => {
      const passwordHash = await User.hashPassword('Password123');
      await User.create({
        email: 'student@archy.edu.vn',
        displayName: 'Sinh Viên',
        passwordHash,
        role: 'student',
      });

      const loginRes = await request(app).post('/api/v1/auth/login').send({
        email: 'student@archy.edu.vn',
        password: 'Password123',
      });

      const initialRefreshToken = loginRes.body.data.refreshToken;

      // Gọi refresh lần 1
      const refreshRes = await request(app).post('/api/v1/auth/refresh').send({
        refreshToken: initialRefreshToken,
      });

      expect(refreshRes.status).toBe(200);
      expect(refreshRes.body.success).toBe(true);
      expect(refreshRes.body.data.accessToken).toBeDefined();
      expect(refreshRes.body.data.refreshToken).toBeDefined();
      expect(refreshRes.body.data.refreshToken).not.toBe(initialRefreshToken); // Token đã xoay vòng
    });

    it('PHÁT HIỆN REUSE: Dùng lại refresh token cũ đã xoay vòng -> Thu hồi toàn bộ họ phiên và trả 401 REFRESH_REUSED', async () => {
      const passwordHash = await User.hashPassword('Password123');
      await User.create({
        email: 'student@archy.edu.vn',
        displayName: 'Sinh Viên',
        passwordHash,
        role: 'student',
      });

      // Login
      const loginRes = await request(app).post('/api/v1/auth/login').send({
        email: 'student@archy.edu.vn',
        password: 'Password123',
      });
      const token1 = loginRes.body.data.refreshToken;

      // Refresh lần 1 (token1 -> token2)
      const refreshRes1 = await request(app).post('/api/v1/auth/refresh').send({
        refreshToken: token1,
      });
      expect(refreshRes1.status).toBe(200);
      const token2 = refreshRes1.body.data.refreshToken;

      // KẺ TẤN CÔNG / GỬI LẠI TOKEN1 (đã bị rotated)
      const reuseRes = await request(app).post('/api/v1/auth/refresh').send({
        refreshToken: token1,
      });

      expect(reuseRes.status).toBe(401);
      expect(reuseRes.body.success).toBe(false);
      expect(reuseRes.body.error.code).toBe('REFRESH_REUSED');

      // Kiểm tra: token2 cũng bị vô hiệu hóa vì cùng họ phiên (familyId)!
      const token2Res = await request(app).post('/api/v1/auth/refresh').send({
        refreshToken: token2,
      });
      expect(token2Res.status).toBe(401);
      expect(token2Res.body.error.code).toBe('REFRESH_INVALID');
    });
  });

  describe('GET /api/v1/auth/me & PATCH /api/v1/auth/me', () => {
    it('GET /me trả về thông tin người dùng hiện tại khi có access token hợp lệ', async () => {
      const passwordHash = await User.hashPassword('Password123');
      await User.create({
        email: 'student@archy.edu.vn',
        displayName: 'Sinh Viên',
        passwordHash,
        role: 'student',
      });

      const loginRes = await request(app).post('/api/v1/auth/login').send({
        email: 'student@archy.edu.vn',
        password: 'Password123',
      });
      const token = loginRes.body.data.accessToken;

      const res = await request(app)
        .get('/api/v1/auth/me')
        .set('Authorization', `Bearer ${token}`);

      expect(res.status).toBe(200);
      expect(res.body.success).toBe(true);
      expect(res.body.data.user.email).toBe('student@archy.edu.vn');
      expect(res.body.data.user.displayName).toBe('Sinh Viên');
    });

    it('PATCH /me cập nhật displayName thành công', async () => {
      const passwordHash = await User.hashPassword('Password123');
      await User.create({
        email: 'student@archy.edu.vn',
        displayName: 'Tên Cũ',
        passwordHash,
        role: 'student',
      });

      const loginRes = await request(app).post('/api/v1/auth/login').send({
        email: 'student@archy.edu.vn',
        password: 'Password123',
      });
      const token = loginRes.body.data.accessToken;

      const res = await request(app)
        .patch('/api/v1/auth/me')
        .set('Authorization', `Bearer ${token}`)
        .send({ displayName: 'Tên Mới Cập Nhật' });

      expect(res.status).toBe(200);
      expect(res.body.data.user.displayName).toBe('Tên Mới Cập Nhật');
    });
  });

  describe('POST /api/v1/auth/change-password', () => {
    it('Đổi mật khẩu thành công: thu hồi toàn bộ token cũ, tăng tokenVersion và cho phép đăng nhập bằng pass mới', async () => {
      const passwordHash = await User.hashPassword('OldPassword123');
      await User.create({
        email: 'student@archy.edu.vn',
        displayName: 'Sinh Viên',
        passwordHash,
        role: 'student',
        mustChangePassword: true,
      });

      // Login lần đầu
      const loginRes = await request(app).post('/api/v1/auth/login').send({
        email: 'student@archy.edu.vn',
        password: 'OldPassword123',
      });
      const oldAccessToken = loginRes.body.data.accessToken;

      // Đổi mật khẩu
      const changeRes = await request(app)
        .post('/api/v1/auth/change-password')
        .set('Authorization', `Bearer ${oldAccessToken}`)
        .send({
          currentPassword: 'OldPassword123',
          newPassword: 'NewSecurePassword456',
        });

      expect(changeRes.status).toBe(200);
      expect(changeRes.body.success).toBe(true);
      expect(changeRes.body.data.user.mustChangePassword).toBe(false);

      // Access token cũ bị vô hiệu hóa vì tokenVersion đã tăng
      const oldTokenRes = await request(app)
        .get('/api/v1/auth/me')
        .set('Authorization', `Bearer ${oldAccessToken}`);
      expect(oldTokenRes.status).toBe(401);

      // Đăng nhập lại bằng mật khẩu mới thành công
      const reLoginRes = await request(app).post('/api/v1/auth/login').send({
        email: 'student@archy.edu.vn',
        password: 'NewSecurePassword456',
      });
      expect(reLoginRes.status).toBe(200);
    });
  });
});
