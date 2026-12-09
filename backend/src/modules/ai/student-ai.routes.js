const express = require('express');
const aiController = require('./ai.controller');
const { requireAuth } = require('../../middleware/auth');

const router = express.Router();

// Hạn mức AI còn lại trong ngày của sinh viên
router.get('/quota', requireAuth, aiController.getQuota);

// 1. Tra nghĩa từ vựng theo ngữ cảnh (có cache DB)
router.post('/lookup-term', requireAuth, aiController.lookupTerm);

// 2. Gia sư đánh giá & góp ý chỉnh sửa bài nói
router.post('/evaluate-speaking', requireAuth, aiController.evaluateSpeaking);

// 3. Giải thích "Tại sao mình sai?" cho bài nghe (on-demand)
router.post('/explain-mistake', requireAuth, aiController.explainMistake);

// 4. Nhập vai trò chuyện với AI (giới hạn 2 bài/ngày + tự động fallback kịch bản sẵn)
router.post('/roleplay/turn', requireAuth, aiController.roleplayTurn);
router.post('/roleplay/hint', requireAuth, aiController.roleplayHint);

module.exports = router;
