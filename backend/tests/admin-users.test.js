const request = require('supertest');
const app = require('../src/app');
const { connectDB, disconnectDB } = require('../src/database/connection');
const User = require('../src/modules/users/user.model');
const Session = require('../src/modules/auth/session.model');

describe('Admin Users Management API (M2)', () => {
  let adminToken;
  let adminId;
  let studentToken;

  beforeAll(async () => {
    await connectDB({ dbName: 'architecture_english_test' });
  });

  beforeEach(async () => {
    await User.deleteMany({});
    await Session.deleteMany({});

    // Tạo admin đã đổi mật khẩu
    const adminPassHash = await User.hashPassword('AdminPass123');
    const admin = await User.create({
      email: 'admin@archy.edu.vn',
      displayName: 'Quản Trị Viên',
      passwordHash: adminPassHash,
      role: 'admin',
      status: 'active',
      mustChangePassword: false,
    });
    adminId = admin._id;

    const adminLogin = await request(app).post('/api/v1/auth/login').send({
      email: 'admin@archy.edu.vn',
      password: 'AdminPass123',
    });
    adminToken = adminLogin.body.data.accessToken;

    // Tạo student
    const studentPassHash = await User.hashPassword('StudentPass123');
    await User.create({
      email: 'student@archy.edu.vn',
      displayName: 'Sinh Viên',
      passwordHash: studentPassHash,
      role: 'student',
      status: 'active',
      mustChangePassword: false,
    });

    const studentLogin = await request(app).post('/api/v1/auth/login').send({
      email: 'student@archy.edu.vn',
      password: 'StudentPass123',
    });
    studentToken = studentLogin.body.data.accessToken;
  });

  afterAll(async () => {
    await User.deleteMany({});
    await Session.deleteMany({});
    await disconnectDB();
  });

  describe('Phân quyền (RBAC) & requirePasswordChanged', () => {
    it('Sinh viên gọi endpoint admin -> Bị từ chối 403 FORBIDDEN', async () => {
      const res = await request(app)
        .get('/api/v1/admin/users')
        .set('Authorization', `Bearer ${studentToken}`);

      expect(res.status).toBe(403);
      expect(res.body.success).toBe(false);
      expect(res.body.error.code).toBe('FORBIDDEN');
    });

    it('Admin chưa đổi mật khẩu lần đầu (mustChangePassword = true) -> Bị chặn 403 PASSWORD_CHANGE_REQUIRED', async () => {
      const newAdminHash = await User.hashPassword('TempAdmin123');
      await User.create({
        email: 'newadmin@archy.edu.vn',
        displayName: 'New Admin',
        passwordHash: newAdminHash,
        role: 'admin',
        mustChangePassword: true,
      });

      const loginRes = await request(app).post('/api/v1/auth/login').send({
        email: 'newadmin@archy.edu.vn',
        password: 'TempAdmin123',
      });
      const tempToken = loginRes.body.data.accessToken;

      const res = await request(app)
        .get('/api/v1/admin/users')
        .set('Authorization', `Bearer ${tempToken}`);

      expect(res.status).toBe(403);
      expect(res.body.error.code).toBe('PASSWORD_CHANGE_REQUIRED');
    });
  });

  describe('POST /api/v1/admin/users (Tạo sinh viên mới)', () => {
    it('Admin tạo sinh viên mới: luôn có role = student, trả về mật khẩu tạm một lần', async () => {
      const res = await request(app)
        .post('/api/v1/admin/users')
        .set('Authorization', `Bearer ${adminToken}`)
        .send({
          email: 'kien_truc_k65@archy.edu.vn',
          displayName: 'Lê Văn B',
        });

      expect(res.status).toBe(201);
      expect(res.body.success).toBe(true);
      expect(res.body.data.user.role).toBe('student');
      expect(res.body.data.user.email).toBe('kien_truc_k65@archy.edu.vn');
      expect(res.body.data.temporaryPassword).toBeDefined();
      expect(res.body.data.temporaryPassword.length).toBeGreaterThanOrEqual(10);

      // Sinh viên đăng nhập bằng mật khẩu tạm thành công
      const loginRes = await request(app).post('/api/v1/auth/login').send({
        email: 'kien_truc_k65@archy.edu.vn',
        password: res.body.data.temporaryPassword,
      });

      expect(loginRes.status).toBe(200);
      expect(loginRes.body.data.user.mustChangePassword).toBe(true);
    });

    it('Tạo sinh viên với email trùng -> Trả về 409 CONFLICT', async () => {
      const res = await request(app)
        .post('/api/v1/admin/users')
        .set('Authorization', `Bearer ${adminToken}`)
        .send({
          email: 'student@archy.edu.vn', // Đã tồn tại trong beforeEach
          displayName: 'Trùng Email',
        });

      expect(res.status).toBe(409);
      expect(res.body.error.code).toBe('CONFLICT');
    });
  });

  describe('PATCH /api/v1/admin/users/:id (Cập nhật trạng thái / Khóa tài khoản)', () => {
    it('Admin khóa tài khoản sinh viên: access token hiện tại của sinh viên bị từ chối 403 ACCOUNT_DISABLED', async () => {
      const studentUser = await User.findOne({ email: 'student@archy.edu.vn' });

      // Khóa tài khoản
      const patchRes = await request(app)
        .patch(`/api/v1/admin/users/${studentUser._id}`)
        .set('Authorization', `Bearer ${adminToken}`)
        .send({ status: 'disabled' });

      expect(patchRes.status).toBe(200);
      expect(patchRes.body.data.user.status).toBe('disabled');

      // Request tiếp theo của sinh viên bằng access token cũ bị chặn
      const studentReq = await request(app)
        .get('/api/v1/auth/me')
        .set('Authorization', `Bearer ${studentToken}`);

      expect(studentReq.status).toBe(403);
      expect(studentReq.body.error.code).toBe('ACCOUNT_DISABLED');
    });

    it('Admin không thể tự khóa tài khoản của chính mình', async () => {
      const res = await request(app)
        .patch(`/api/v1/admin/users/${adminId}`)
        .set('Authorization', `Bearer ${adminToken}`)
        .send({ status: 'disabled' });

      expect(res.status).toBe(400);
      expect(res.body.error.message).toContain('không thể tự vô hiệu hóa');
    });
  });

  describe('POST /api/v1/admin/users/:id/reset-password', () => {
    it('Admin reset mật khẩu sinh viên trả về mật khẩu tạm mới và kích hoạt mustChangePassword', async () => {
      const studentUser = await User.findOne({ email: 'student@archy.edu.vn' });

      const res = await request(app)
        .post(`/api/v1/admin/users/${studentUser._id}/reset-password`)
        .set('Authorization', `Bearer ${adminToken}`);

      expect(res.status).toBe(200);
      expect(res.body.data.temporaryPassword).toBeDefined();

      // Đăng nhập bằng pass cũ thất bại
      const failLogin = await request(app).post('/api/v1/auth/login').send({
        email: 'student@archy.edu.vn',
        password: 'StudentPass123',
      });
      expect(failLogin.status).toBe(401);

      // Đăng nhập bằng pass tạm mới thành công
      const successLogin = await request(app).post('/api/v1/auth/login').send({
        email: 'student@archy.edu.vn',
        password: res.body.data.temporaryPassword,
      });
      expect(successLogin.status).toBe(200);
      expect(successLogin.body.data.user.mustChangePassword).toBe(true);
    });
  });
});
