const fs = require('fs');
const path = require('path');
const crypto = require('crypto');
const { config } = require('../../config');
const { repositories } = require('../../database/repositories');
const { AppError } = require('../../middleware/error');

function getStorageDir() {
  const dir = path.resolve(__dirname, '../../../', config.audio.storagePath || './storage/audio');
  if (!fs.existsSync(dir)) {
    fs.mkdirSync(dir, { recursive: true });
  }
  return dir;
}

async function saveAudio(file, userId) {
  if (!file || !file.buffer) {
    throw new AppError('Vui lòng chọn file âm thanh để tải lên', 400, 'VALIDATION_ERROR');
  }

  const dir = getStorageDir();
  const ext = path.extname(file.originalname || '.wav').toLowerCase() || '.wav';
  const storageFilename = `${crypto.randomUUID()}${ext}`;
  const filePath = path.join(dir, storageFilename);

  fs.writeFileSync(filePath, file.buffer);

  const asset = await repositories.audioAssets.create({
    originalName: file.originalname || storageFilename,
    storageFilename,
    mimeType: file.mimetype || 'audio/mpeg',
    sizeBytes: file.size || file.buffer.length,
    uploadedBy: userId || null,
  });

  return asset;
}

async function getAudioForStream(id) {
  const asset = await repositories.audioAssets.findActiveById(id);
  if (!asset) {
    throw new AppError('Không tìm thấy file âm thanh', 404, 'AUDIO_NOT_FOUND');
  }

  const dir = getStorageDir();
  const filePath = path.join(dir, asset.storageFilename);

  if (!fs.existsSync(filePath)) {
    throw new AppError('Tệp âm thanh không tồn tại trên hệ thống lưu trữ', 404, 'AUDIO_FILE_MISSING');
  }

  return { asset, filePath };
}

module.exports = {
  saveAudio,
  getAudioForStream,
};
