const { connectDB, mongoose } = require('../src/database/connection');

describe('Database Safety Guard for Tests (A15 & P9)', () => {
  it('Từ chối kết nối khi DB name là DB thật (architecture_english) trong môi trường test', async () => {
    await expect(
      connectDB({
        uri: 'mongodb://localhost:27017',
        dbName: 'architecture_english',
      })
    ).rejects.toThrow(/HÀNG RÀO AN TOÀN DỮ LIỆU/);
  });

  it('Từ chối kết nối khi DB name là production DB bất kỳ không chứa _test', async () => {
    await expect(
      connectDB({
        uri: 'mongodb://localhost:27017',
        dbName: 'prod_database',
      })
    ).rejects.toThrow(/HÀNG RÀO AN TOÀN DỮ LIỆU/);
  });

  it('Cho phép vượt qua hàng rào an toàn khi DB name chứa _test', async () => {
    const connectSpy = jest.spyOn(mongoose, 'connect').mockResolvedValue(mongoose);

    await connectDB({
      uri: 'mongodb://localhost:27017',
      dbName: 'architecture_english_test',
    });

    expect(connectSpy).toHaveBeenCalledWith(
      'mongodb://localhost:27017',
      expect.objectContaining({ dbName: 'architecture_english_test' })
    );

    connectSpy.mockRestore();
  });
});
