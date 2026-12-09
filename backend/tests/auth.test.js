const request = require('supertest');
const app = require('../src/app');
const { connectDB, disconnectDB } = require('../src/database/connection');

beforeAll(async () => {
  await connectDB();
});

afterAll(async () => {
  await disconnectDB();
});

describe('Authentication API Endpoints (POST /api/v1/auth/*)', () => {
  let studentAccessToken = '';
  let studentRefreshToken = '';

  it('POST /api/v1/auth/login - Đăng nhập Admin Web thành công (HttpOnly cookie)', async () => {
    const res = await request(app)
      .post('/api/v1/auth/login')
      .send({
        email: 'admin@archy.edu.vn',
        password: 'Admin@12345',
        clientType: 'web',
      });

    expect(res.status).toBe(200);
    expect(res.body.success).toBe(true);
    expect(res.body.data.accessToken).toBeDefined();
    expect(res.body.data.user.role).toBe('admin');
    // Cookie refreshToken phải được set trong header Set-Cookie
    expect(res.headers['set-cookie']).toBeDefined();
    const cookieHeader = res.headers['set-cookie'].join(';');
    expect(cookieHeader).toContain('refreshToken=');
    expect(cookieHeader).toContain('HttpOnly');
  });

  it('POST /api/v1/auth/login - Đăng nhập Mobile App Sinh viên thành công (trả JSON)', async () => {
    const res = await request(app)
      .post('/api/v1/auth/login')
      .send({
        email: 'minhanh.k22@arch.edu.vn',
        password: 'Student@12345',
        clientType: 'mobile',
      });

    expect(res.status).toBe(200);
    expect(res.body.success).toBe(true);
    expect(res.body.data.accessToken).toBeDefined();
    expect(res.body.data.refreshToken).toBeDefined();
    expect(res.body.data.user.role).toBe('student');
    expect(res.body.data.user.displayName).toBe('Nguyễn Minh Anh');

    studentAccessToken = res.body.data.accessToken;
    studentRefreshToken = res.body.data.refreshToken;
  });

  it('POST /api/v1/auth/login - Chặn sinh viên đăng nhập vào Web Admin (403 FORBIDDEN)', async () => {
    const res = await request(app)
      .post('/api/v1/auth/login')
      .send({
        email: 'minhanh.k22@arch.edu.vn',
        password: 'Student@12345',
        clientType: 'web',
      });

    expect(res.status).toBe(403);
    expect(res.body.success).toBe(false);
    expect(res.body.error.code).toBe('FORBIDDEN');
  });

  it('POST /api/v1/auth/login - Từ chối khi sai mật khẩu (401)', async () => {
    const res = await request(app)
      .post('/api/v1/auth/login')
      .send({
        email: 'admin@archy.edu.vn',
        password: 'MatKhauSaiHoanToan',
        clientType: 'web',
      });

    expect(res.status).toBe(401);
    expect(res.body.success).toBe(false);
  });

  it('GET /api/v1/auth/me - Lấy thông tin người dùng hiện tại qua Access Token', async () => {
    const res = await request(app)
      .get('/api/v1/auth/me')
      .set('Authorization', `Bearer ${studentAccessToken}`);

    expect(res.status).toBe(200);
    expect(res.body.success).toBe(true);
    expect(res.body.data.user.email).toBe('minhanh.k22@arch.edu.vn');
  });

  it('POST /api/v1/auth/refresh - Xoay vòng Refresh Token thành công', async () => {
    const res = await request(app)
      .post('/api/v1/auth/refresh')
      .send({
        refreshToken: studentRefreshToken,
        clientType: 'mobile',
      });

    expect(res.status).toBe(200);
    expect(res.body.success).toBe(true);
    expect(res.body.data.accessToken).toBeDefined();
    expect(res.body.data.refreshToken).toBeDefined();
    expect(res.body.data.refreshToken).not.toBe(studentRefreshToken);
  });
});
