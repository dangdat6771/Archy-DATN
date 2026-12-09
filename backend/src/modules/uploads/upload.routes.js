const express = require('express');
const multer = require('multer');
const uploadController = require('./upload.controller');
const { requireAuth, requireRole, requirePasswordChanged } = require('../../middleware/auth');
const { AppError } = require('../../middleware/error');

const router = express.Router();

// Cấu hình Multer lưu tạm trong memory buffer với giới hạn tối đa 10MB
const upload = multer({
  storage: multer.memoryStorage(),
  limits: {
    fileSize: 10 * 1024 * 1024, // 10MB (cho phép audio tối đa 10MB, ảnh sẽ được kiểm tra riêng 5MB)
    files: 1,
  },
});

/**
 * Middleware bọc multer để xử lý lỗi multer (vượt kích thước, sai field name,...)
 */
function handleMulterUpload(req, res, next) {
  const singleUpload = upload.single('file');
  singleUpload(req, res, (err) => {
    if (err instanceof multer.MulterError) {
      if (err.code === 'LIMIT_FILE_SIZE') {
        return next(new AppError('Dung lượng file tải lên vượt quá giới hạn tối đa cho phép (10MB)', 413, 'PAYLOAD_TOO_LARGE'));
      }
      return next(new AppError(`Lỗi tải file: ${err.message}`, 400, 'UPLOAD_ERROR'));
    }
    if (err) {
      return next(err);
    }
    next();
  });
}

// Cho phép stream file công khai phục vụ phát audio trên Web Admin & App Mobile
router.get('/file/*', uploadController.streamFile);

// Chỉ cho phép admin đã xác thực và không trong trạng thái bắt buộc đổi mật khẩu
// Phân tách nhiệm vụ (RBAC): Chỉ Khoa Ngoại ngữ (lecturer) mới có quyền tải lên học liệu
router.use(requireAuth, requireRole('lecturer'), requirePasswordChanged);

// Lấy thông tin trạng thái cấu hình R2 (cho admin chẩn đoán)
router.get('/status', uploadController.getStorageStatus);

// Upload 1 file (ảnh hoặc âm thanh) lên Cloudflare R2
router.post('/', handleMulterUpload, uploadController.uploadFile);

module.exports = router;
