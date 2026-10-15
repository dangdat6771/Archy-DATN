const { config, maskUri } = require('../src/config');

describe('Configuration & Security Diagnostics', () => {
  it('maskUri che giấu an toàn thông tin mật khẩu và username trong connection string', () => {
    const rawUri = 'mongodb+srv://dat_user:SuperSecretPassword123@cluster0.mongodb.net/test';
    const masked = maskUri(rawUri);

    expect(masked).not.toContain('dat_user');
    expect(masked).not.toContain('SuperSecretPassword123');
    expect(masked).toBe('mongodb+srv://***:***@cluster0.mongodb.net/test');
  });

  it('maskUri xử lý an toàn khi URI là null hoặc không hợp lệ', () => {
    expect(maskUri(null)).toBe('[KHÔNG CÓ URI]');
    expect(maskUri('')).toBe('[KHÔNG CÓ URI]');
  });

  it('Config thiết lập giá trị mặc định cho test mode an toàn', () => {
    expect(config.isTest).toBe(true);
    expect(config.mongodb.testDbName).toContain('_test');
  });
});
