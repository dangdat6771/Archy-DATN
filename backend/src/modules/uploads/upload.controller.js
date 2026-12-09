const r2Service = require('./r2.service');
const { config } = require('../../config');

/**
 * Controller upload file lên Cloudflare R2
 * Chỉ cho phép admin đã xác thực
 */
async function uploadFile(req, res, next) {
  try {
    const file = req.file;
    const result = await r2Service.uploadFileToR2(file, {
      userId: req.user ? req.user.id : null,
    });

    res.status(201).json({
      success: true,
      message: 'Tải file lên Cloudflare R2 thành công',
      data: result,
    });
  } catch (error) {
    next(error);
  }
}

/**
 * Lấy trạng thái cấu hình R2 (dành cho Admin dashboard chẩn đoán)
 * Tuyệt đối không để lộ Access Key hay Secret Key
 */
async function getStorageStatus(req, res, next) {
  try {
    const isConfigured = r2Service.isR2Configured();
    const accountId = config.r2.accountId;

    res.status(200).json({
      success: true,
      data: {
        configured: isConfigured,
        bucketName: config.r2.bucketName || null,
        publicUrl: config.r2.publicUrl || null,
        endpointMasked: accountId
          ? `https://${accountId.slice(0, 4)}***${accountId.slice(-4)}.r2.cloudflarestorage.com`
          : null,
        allowedTypes: {
          image: r2Service.ALLOWED_EXTENSIONS.image,
          audio: r2Service.ALLOWED_EXTENSIONS.audio,
        },
        maxSizes: {
          imageMB: r2Service.MAX_FILE_SIZE.image / (1024 * 1024),
          audioMB: r2Service.MAX_FILE_SIZE.audio / (1024 * 1024),
        },
      },
    });
  } catch (error) {
    next(error);
  }
}

/**
 * Stream file âm thanh/hình ảnh từ Cloudflare R2 (hỗ trợ HTTP Range requests cho audio player)
 * Công khai (không yêu cầu JWT) để các thẻ <audio> và mobile app stream mượt mà
 */
async function streamFile(req, res, next) {
  try {
    const rawKey = req.params[0] || '';
    const key = decodeURIComponent(rawKey).replace(/^\/+/, '');
    if (!key) {
      return res.status(400).json({ success: false, error: { message: 'Key file không hợp lệ' } });
    }

    const range = req.headers.range;
    const r2Response = await r2Service.getObjectFromR2(key, range);

    res.set({
      'Content-Type': r2Response.ContentType || 'audio/mpeg',
      'Accept-Ranges': 'bytes',
      'Cache-Control': 'public, max-age=86400',
    });

    if (r2Response.ContentRange) {
      res.set('Content-Range', r2Response.ContentRange);
    }
    if (r2Response.ContentLength) {
      res.set('Content-Length', r2Response.ContentLength);
    }

    res.status(r2Response.ContentRange ? 206 : 200);

    if (r2Response.Body && typeof r2Response.Body.pipe === 'function') {
      r2Response.Body.pipe(res);
    } else {
      res.end();
    }
  } catch (error) {
    if (error.name === 'NoSuchKey' || error.$metadata?.httpStatusCode === 404) {
      return res.status(404).json({ success: false, error: { message: 'Không tìm thấy file trên Cloudflare R2' } });
    }
    next(error);
  }
}

module.exports = {
  uploadFile,
  getStorageStatus,
  streamFile,
};
