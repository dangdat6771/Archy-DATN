const { S3Client, PutObjectCommand, GetObjectCommand } = require('@aws-sdk/client-s3');
const crypto = require('crypto');
const path = require('path');
const { config } = require('../../config');
const { AppError } = require('../../middleware/error');

/**
 * Định dạng file được phép tải lên
 */
const ALLOWED_MIME_TYPES = {
  // Ảnh cho bài học, chủ đề, bài tập nói theo ảnh
  image: [
    'image/jpeg',
    'image/png',
    'image/webp',
    'image/svg+xml',
  ],
  // Âm thanh bài học, bài tập nghe, câu mẫu
  audio: [
    'audio/mpeg',
    'audio/mp3',
    'audio/wav',
    'audio/x-wav',
    'audio/mp4',
    'audio/x-m4a',
    'audio/aac',
    'audio/ogg',
    'audio/webm',
  ],
};

const ALLOWED_EXTENSIONS = {
  image: ['.jpg', '.jpeg', '.png', '.webp', '.svg'],
  audio: ['.mp3', '.wav', '.m4a', '.aac', '.ogg', '.webm'],
};

// Giới hạn dung lượng tối đa (bytes)
const MAX_FILE_SIZE = {
  image: 5 * 1024 * 1024, // 5MB
  audio: 10 * 1024 * 1024, // 10MB
};

let cachedS3Client = null;

/**
 * Kiểm tra xem các biến môi trường Cloudflare R2 đã được cấu hình đầy đủ chưa
 * @returns {boolean}
 */
function isR2Configured() {
  const { accountId, accessKeyId, secretAccessKey, bucketName } = config.r2;
  return Boolean(
    accountId &&
    accessKeyId &&
    secretAccessKey &&
    bucketName &&
    accountId.trim() !== '' &&
    accessKeyId.trim() !== '' &&
    secretAccessKey.trim() !== '' &&
    bucketName.trim() !== ''
  );
}

/**
 * Khởi tạo hoặc lấy S3Client kết nối Cloudflare R2
 * Endpoint R2: https://<accountid>.r2.cloudflarestorage.com
 * Region: auto
 * @returns {S3Client}
 */
function getR2Client() {
  if (!isR2Configured()) {
    throw new AppError(
      'Dịch vụ lưu trữ Cloudflare R2 chưa được cấu hình. Vui lòng bổ sung R2_ACCOUNT_ID, R2_ACCESS_KEY_ID, R2_SECRET_ACCESS_KEY, R2_BUCKET_NAME trong .env',
      503,
      'R2_NOT_CONFIGURED'
    );
  }

  if (!cachedS3Client) {
    const endpoint = `https://${config.r2.accountId}.r2.cloudflarestorage.com`;
    cachedS3Client = new S3Client({
      region: 'auto',
      endpoint,
      credentials: {
        accessKeyId: config.r2.accessKeyId,
        secretAccessKey: config.r2.secretAccessKey,
      },
    });
  }

  return cachedS3Client;
}

/**
 * Reset client cache (dùng khi reload config hoặc trong test suite)
 */
function resetR2ClientCache() {
  cachedS3Client = null;
}

/**
 * Kiểm tra tính hợp lệ của file upload (định dạng, kích thước, mime type)
 * @param {object} file Đối tượng Multer file
 * @returns {{ category: 'image' | 'audio', ext: string, mimeType: string }}
 */
function validateUploadFile(file) {
  if (!file || !file.buffer) {
    throw new AppError('Vui lòng chọn file cần tải lên', 400, 'VALIDATION_ERROR');
  }

  const originalName = file.originalname || '';
  const ext = path.extname(originalName).toLowerCase();
  const mimeType = (file.mimetype || '').toLowerCase();

  // Xác định category dựa trên mimetype và extension
  let category = null;

  const isImageMime = ALLOWED_MIME_TYPES.image.includes(mimeType);
  const isImageExt = ALLOWED_EXTENSIONS.image.includes(ext);
  const isAudioMime = ALLOWED_MIME_TYPES.audio.includes(mimeType);
  const isAudioExt = ALLOWED_EXTENSIONS.audio.includes(ext);

  if (isImageMime || isImageExt) {
    category = 'image';
  } else if (isAudioMime || isAudioExt) {
    category = 'audio';
  }

  if (!category) {
    throw new AppError(
      'Định dạng file không được hỗ trợ. Chỉ chấp nhận ảnh (JPG, PNG, WEBP, SVG) hoặc âm thanh (MP3, WAV, M4A, AAC, OGG, WEBM)',
      400,
      'UNSUPPORTED_MEDIA_TYPE'
    );
  }

  // Kiểm tra chặt chẽ extension
  if (!ALLOWED_EXTENSIONS[category].includes(ext)) {
    throw new AppError(
      `Phần mở rộng '${ext}' không hợp lệ cho nhóm ${category}. Chấp nhận: ${ALLOWED_EXTENSIONS[category].join(', ')}`,
      400,
      'INVALID_FILE_EXTENSION'
    );
  }

  // Kiểm tra dung lượng tối đa theo category
  const maxSize = MAX_FILE_SIZE[category];
  if (file.size > maxSize) {
    const maxSizeMB = Math.round(maxSize / (1024 * 1024));
    throw new AppError(
      `Dung lượng file ${category === 'image' ? 'ảnh' : 'âm thanh'} không được vượt quá ${maxSizeMB}MB`,
      413,
      'PAYLOAD_TOO_LARGE'
    );
  }

  return { category, ext, mimeType };
}

/**
 * Xây dựng URL công khai hoặc R2 endpoint URL cho file
 * @param {string} key Storage key trên R2
 * @returns {string}
 */
function buildFileUrl(key) {
  if (config.r2.publicUrl && config.r2.publicUrl.trim() !== '') {
    return `${config.r2.publicUrl.trim().replace(/\/+$/, '')}/${key}`;
  }
  return `/api/v1/uploads/file/${key}`;
}

/**
 * Đọc file stream từ Cloudflare R2 phục vụ phát audio/hiển thị media
 * @param {string} key
 * @param {string} [range] HTTP Range header (VD: bytes=0-1024)
 * @returns {Promise<any>}
 */
async function getObjectFromR2(key, range) {
  const client = getR2Client();
  const commandInput = {
    Bucket: config.r2.bucketName,
    Key: key,
  };
  if (range) {
    commandInput.Range = range;
  }
  const command = new GetObjectCommand(commandInput);
  return client.send(command);
}

/**
 * Upload file lên Cloudflare R2
 * Lưu ý: Tuân thủ yêu cầu không thay đổi quyền bucket/ACL (chỉ dùng PutObjectCommand)
 * @param {object} file Đối tượng Multer file (memory storage buffer)
 * @param {object} [options]
 * @param {string} [options.userId] ID người dùng thực hiện tải lên
 * @returns {Promise<object>} Thông tin file đã upload
 */
async function uploadFileToR2(file, options = {}) {
  const { category, ext, mimeType } = validateUploadFile(file);

  const client = getR2Client();

  // Tạo key lưu trữ an toàn: <category>/<uuid><ext>
  const uuid = crypto.randomUUID();
  const folder = category === 'image' ? 'images' : 'audio';
  const key = `${folder}/${uuid}${ext}`;

  // Chuẩn bị lệnh PutObject (chỉ upload dữ liệu, không set ACL để tôn trọng quyền bucket hiện có)
  const command = new PutObjectCommand({
    Bucket: config.r2.bucketName,
    Key: key,
    Body: file.buffer,
    ContentType: mimeType,
    Metadata: {
      'original-filename': encodeURIComponent(file.originalname || 'unknown'),
      'uploaded-by': options.userId ? String(options.userId) : 'system',
      'category': category,
    },
  });

  try {
    const response = await client.send(command);
    const url = buildFileUrl(key);

    return {
      key,
      url,
      bucket: config.r2.bucketName,
      originalFilename: file.originalname,
      mimeType,
      sizeBytes: file.size,
      category,
      etag: response.ETag ? response.ETag.replace(/"/g, '') : null,
      uploadedAt: new Date().toISOString(),
    };
  } catch (error) {
    // Không để lộ secret credentials trong log lỗi
    const errorDetails = error.name || 'R2_UPLOAD_ERROR';
    throw new AppError(
      `Lỗi khi tải file lên Cloudflare R2: ${error.message || errorDetails}`,
      502,
      'STORAGE_UPLOAD_FAILED'
    );
  }
}

/**
 * Tải trực tiếp Buffer lên Cloudflare R2 (phục vụ file ghi âm sinh viên, audio động...)
 * @param {Buffer} buffer Dữ liệu nhị phân file âm thanh
 * @param {object} [options]
 * @param {string} [options.userId] ID sinh viên
 * @param {string} [options.folder] Thư mục trên R2 (mặc định: 'student-recordings')
 * @param {string} [options.ext] Đuôi file (mặc định: '.m4a')
 * @param {string} [options.contentType] MIME type (mặc định: 'audio/m4a')
 * @param {string} [options.purpose] Mục đích lưu trữ
 * @returns {Promise<{ key: string, url: string, bucket: string, sizeBytes: number, mimeType: string, etag: string, uploadedAt: string }>}
 */
async function uploadBufferToR2(buffer, options = {}) {
  if (!buffer || !Buffer.isBuffer(buffer)) {
    throw new AppError('Buffer âm thanh không hợp lệ', 400, 'INVALID_BUFFER');
  }

  const client = getR2Client();
  const uuid = crypto.randomUUID();
  const folder = options.folder || 'student-recordings';
  const userId = options.userId || 'common';
  const ext = options.ext || '.m4a';
  const key = `${folder}/${userId}/${uuid}${ext}`;
  const contentType = options.contentType || 'audio/m4a';

  const command = new PutObjectCommand({
    Bucket: config.r2.bucketName,
    Key: key,
    Body: buffer,
    ContentType: contentType,
    Metadata: {
      'uploaded-by': String(userId),
      'purpose': options.purpose || 'student_speaking_recording',
    },
  });

  try {
    const response = await client.send(command);
    const url = buildFileUrl(key);

    return {
      key,
      url,
      bucket: config.r2.bucketName,
      sizeBytes: buffer.length,
      mimeType: contentType,
      etag: response.ETag ? response.ETag.replace(/"/g, '') : null,
      uploadedAt: new Date().toISOString(),
    };
  } catch (error) {
    const errorDetails = error.name || 'R2_BUFFER_UPLOAD_ERROR';
    throw new AppError(
      `Lỗi khi lưu file âm thanh lên Cloudflare R2: ${error.message || errorDetails}`,
      502,
      'STORAGE_UPLOAD_FAILED'
    );
  }
}

module.exports = {
  isR2Configured,
  getR2Client,
  resetR2ClientCache,
  validateUploadFile,
  buildFileUrl,
  uploadFileToR2,
  uploadBufferToR2,
  getObjectFromR2,
  ALLOWED_MIME_TYPES,
  ALLOWED_EXTENSIONS,
  MAX_FILE_SIZE,
};
