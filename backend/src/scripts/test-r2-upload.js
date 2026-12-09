/**
 * Script kiểm tra kết nối và upload file thực tế lên Cloudflare R2
 * Chạy lệnh: node src/scripts/test-r2-upload.js
 */
const { config } = require('../config');
const r2Service = require('../modules/uploads/r2.service');

async function main() {
  console.log('====================================================');
  console.log('   KIỂM TRA KẾT NỐI VÀ UPLOAD THỰC TẾ CLOUDFLARE R2  ');
  console.log('====================================================\n');

  console.log('1. Kiểm tra cấu hình biến môi trường:');
  const { accountId, accessKeyId, secretAccessKey, bucketName, publicUrl } = config.r2;

  const maskedAccountId = accountId ? `${accountId.slice(0, 4)}***${accountId.slice(-4)}` : '[CHƯA CẤU HÌNH]';
  const maskedAccessKey = accessKeyId ? `${accessKeyId.slice(0, 4)}***${accessKeyId.slice(-4)}` : '[CHƯA CẤU HÌNH]';
  const hasSecret = Boolean(secretAccessKey && secretAccessKey.trim() !== '');

  console.log(`- R2_ACCOUNT_ID:        ${maskedAccountId}`);
  console.log(`- R2_ACCESS_KEY_ID:     ${maskedAccessKey}`);
  console.log(`- R2_SECRET_ACCESS_KEY: ${hasSecret ? '[ĐÃ ĐIỀN (BẢO MẬT)]' : '[CHƯA CẤU HÌNH]'}`);
  console.log(`- R2_BUCKET_NAME:       ${bucketName || '[CHƯA CẤU HÌNH]'}`);
  console.log(`- R2_PUBLIC_URL:        ${publicUrl || '[CHƯA ĐIỀN (Sử dụng URL mặc định)]'}\n`);

  if (!r2Service.isR2Configured()) {
    console.error('❌ LỖI: Chưa có đủ thông tin cấu hình Cloudflare R2 trong file backend/.env!');
    console.error('Vui lòng mở backend/.env và điền các biến sau:');
    if (!accountId) console.error('  + R2_ACCOUNT_ID');
    if (!accessKeyId) console.error('  + R2_ACCESS_KEY_ID');
    if (!hasSecret) console.error('  + R2_SECRET_ACCESS_KEY');
    if (!bucketName) console.error('  + R2_BUCKET_NAME');
    console.error('\nSau khi điền, hãy chạy lại script: node src/scripts/test-r2-upload.js');
    process.exit(1);
  }

  console.log('2. Bắt đầu kiểm thử upload thực tế lên R2:');

  // Tạo file ảnh SVG mẫu nhỏ để kiểm thử
  const testSvgContent = `<svg xmlns="http://www.w3.org/2000/svg" width="200" height="100" viewBox="0 0 200 100">
  <rect width="200" height="100" fill="#1b2a4a" rx="10"/>
  <text x="100" y="55" font-family="Arial" font-size="14" fill="#d97706" text-anchor="middle">Archy R2 Test</text>
</svg>`;
  const mockImageFile = {
    originalname: 'archy-test-image.svg',
    mimetype: 'image/svg+xml',
    buffer: Buffer.from(testSvgContent, 'utf8'),
    size: Buffer.byteLength(testSvgContent),
  };

  try {
    console.log(`- Đang gửi file test (${mockImageFile.originalname}, ${mockImageFile.size} bytes) tới bucket '${bucketName}'...`);
    const uploadResult = await r2Service.uploadFileToR2(mockImageFile, {
      userId: 'script-test-verification',
    });

    console.log('\n✅ UPLOAD THÀNH CÔNG LÊN CLOUDFLARE R2!');
    console.log('----------------------------------------------------');
    console.log(`- Key:       ${uploadResult.key}`);
    console.log(`- URL:       ${uploadResult.url}`);
    console.log(`- ETag:      ${uploadResult.etag}`);
    console.log(`- Size:      ${uploadResult.sizeBytes} bytes`);
    console.log(`- MIME:      ${uploadResult.mimeType}`);
    console.log(`- Category:  ${uploadResult.category}`);
    console.log(`- Time:      ${uploadResult.uploadedAt}`);
    console.log('----------------------------------------------------');
    console.log('\nQuá trình kết nối và lưu trữ Cloudflare R2 hoạt động chính xác 100%.\n');
  } catch (error) {
    console.error('\n❌ KIỂM THỬ THẤT BẠI!');
    console.error(`Lỗi: ${error.message}`);
    if (error.statusCode) console.error(`Mã HTTP: ${error.statusCode}`);
    if (error.code) console.error(`Mã lỗi: ${error.code}`);
    console.error('\nGợi ý khắc phục:');
    console.error('1. Kiểm tra lại Account ID, Access Key ID và Secret Access Key trong Cloudflare Dashboard.');
    console.error('2. Đảm bảo API Token có quyền Object Read & Write.');
    console.error(`3. Đảm bảo bucket '${bucketName}' đã được tạo trên Cloudflare R2.`);
    process.exit(1);
  }
}

main().catch((err) => {
  console.error('Lỗi ngoại lệ:', err);
  process.exit(1);
});
