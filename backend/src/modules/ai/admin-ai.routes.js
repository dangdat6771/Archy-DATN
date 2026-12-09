const express = require('express');
const multer = require('multer');
const aiController = require('./ai.controller');
const { requireAuth, requireRole, requirePasswordChanged } = require('../../middleware/auth');

const router = express.Router();

// Memory upload for audio STT testing (limit 10MB)
const upload = multer({
  storage: multer.memoryStorage(),
  limits: { fileSize: 10 * 1024 * 1024 },
});

// Base auth for all AI portal routes
router.use(requireAuth, requirePasswordChanged);

// 1. Admin-only: AI Status, Configuration & Technical Diagnostics
router.get('/status', requireRole('admin'), aiController.getStatus);
router.put('/settings', requireRole('admin'), aiController.updateSettings);
router.post('/test-speaking', requireRole('admin'), aiController.testSpeaking);
router.post('/test-stt', requireRole('admin'), upload.single('audio'), aiController.testStt);

// 2. Khoa Ngoại ngữ (lecturer)-only: AI-Assisted Content Authoring
router.get('/content', requireRole('lecturer'), aiController.getSystemContent);
router.post('/generate-draft', requireRole('lecturer'), aiController.generateDraft);
router.post('/save-draft', requireRole('lecturer'), aiController.saveDraft);
router.post('/extract-vocab', requireRole('lecturer'), aiController.extractLessonVocab);

// 3. Shared Lexicon Lookup
router.post('/lookup-term', requireRole(['admin', 'lecturer']), aiController.lookupTerm);

module.exports = router;
