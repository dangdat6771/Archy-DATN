const express = require('express');
const multer = require('multer');
const audioController = require('./audio.controller');
const { requireAuth, requireRole, requirePasswordChanged } = require('../../middleware/auth');

const router = express.Router();

// Configure Multer in-memory storage with 5MB limit
const upload = multer({
  storage: multer.memoryStorage(),
  limits: {
    fileSize: 5 * 1024 * 1024, // 5MB
  },
});

router.use(requireAuth, requireRole('admin'), requirePasswordChanged);

// Upload audio MP3
router.post('/', upload.single('file'), audioController.uploadAudio);

module.exports = router;
