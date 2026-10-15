const fs = require('fs');
const path = require('path');
const crypto = require('crypto');
const AudioAsset = require('./audio.model');
const { config } = require('../../config');
const { AppError } = require('../../middleware/error');

const STORAGE_DIR = path.resolve(__dirname, '../../../storage/audio');

// Ensure audio storage directory exists
if (!fs.existsSync(STORAGE_DIR)) {
  fs.mkdirSync(STORAGE_DIR, { recursive: true });
}

/**
 * Save an uploaded audio file and create AudioAsset metadata
 * @param {object} file Multer file object
 * @param {string} uploadedByAdminId
 * @returns {Promise<object>}
 */
async function saveAudio(file, uploadedByAdminId) {
  if (!file) {
    throw new AppError('Vui lòng chọn file audio MP3 để tải lên', 400, 'VALIDATION_ERROR');
  }

  // Validate file extension and MIME type
  const ext = path.extname(file.originalname).toLowerCase();
  if (ext !== '.mp3' || !['audio/mpeg', 'audio/mp3'].includes(file.mimetype)) {
    throw new AppError('Hệ thống chỉ chấp nhận định dạng audio/mpeg (.mp3)', 400, 'VALIDATION_ERROR');
  }

  // Max 5MB
  if (file.size > 5 * 1024 * 1024) {
    throw new AppError('Dung lượng file audio không được vượt quá 5MB', 413, 'PAYLOAD_TOO_LARGE');
  }

  const storageKey = `${crypto.randomUUID()}.mp3`;
  const destinationPath = path.join(STORAGE_DIR, storageKey);

  // Write file to local disk
  await fs.promises.writeFile(destinationPath, file.buffer);

  const asset = await AudioAsset.create({
    storageType: 'local',
    storageKey,
    originalFilename: file.originalname,
    mimeType: 'audio/mpeg',
    sizeBytes: file.size,
    status: 'active',
    uploadedBy: uploadedByAdminId,
  });

  return asset.toJSON();
}

/**
 * Get audio asset and file path for streaming
 * @param {string} id AudioAsset ID
 * @returns {Promise<{ asset: object, filePath: string }>}
 */
async function getAudioForStream(id) {
  const asset = await AudioAsset.findById(id);
  if (!asset || asset.status !== 'active') {
    throw new AppError('Không tìm thấy file audio hoặc file đã bị xóa', 404, 'NOT_FOUND');
  }

  const filePath = path.join(STORAGE_DIR, asset.storageKey);
  if (!fs.existsSync(filePath)) {
    throw new AppError('File audio vật lý không tồn tại trên hệ thống', 404, 'NOT_FOUND');
  }

  return {
    asset: asset.toJSON(),
    filePath,
  };
}

module.exports = {
  STORAGE_DIR,
  saveAudio,
  getAudioForStream,
};
