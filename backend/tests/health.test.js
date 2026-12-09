const request = require('supertest');
const app = require('../src/app');
const { connectDB, disconnectDB } = require('../src/database/connection');

beforeAll(async () => {
  await connectDB();
});

afterAll(async () => {
  await disconnectDB();
});

describe('Health Check API & Error Handling', () => {
  it('GET /health trả về HTTP 200 và cấu trúc chuẩn', async () => {
    const res = await request(app).get('/health');

    expect(res.status).toBe(200);
    expect(res.body.success).toBe(true);
    expect(res.body.data).toHaveProperty('status', 'healthy');
    expect(res.body.data).toHaveProperty('env', 'test');
    expect(res.body.data).toHaveProperty('database');
    expect(res.body.data).toHaveProperty('timestamp');
  });

  it('GET /api/v1/health cũng trả về kết quả tương tự', async () => {
    const res = await request(app).get('/api/v1/health');

    expect(res.status).toBe(200);
    expect(res.body.success).toBe(true);
    expect(res.body.data.status).toBe('healthy');
  });

  it('GET / trả về thông tin cơ bản của hệ thống', async () => {
    const res = await request(app).get('/');

    expect(res.status).toBe(200);
    expect(res.body.success).toBe(true);
    expect(res.body.data.name).toBe('Archy Backend API');
  });

  it('Truy cập endpoint không tồn tại trả về lỗi 404 chuẩn hóa theo API.md', async () => {
    const res = await request(app).get('/api/v1/unknown-endpoint-for-testing');

    expect(res.status).toBe(404);
    expect(res.body.success).toBe(false);
    expect(res.body.error).toBeDefined();
    expect(res.body.error.code).toBe('NOT_FOUND');
    expect(res.body.error.message).toContain('Không tìm thấy tài nguyên');
  });
});
