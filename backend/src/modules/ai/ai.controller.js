const aiService = require('./ai.service');
const { transcribeAudio } = require('./stt.service');
const governanceService = require('../governance/governance.service');

async function getStatus(req, res, next) {
  try {
    const status = await aiService.getAiStatus();
    res.json({
      success: true,
      data: status,
    });
  } catch (err) {
    next(err);
  }
}

async function updateSettings(req, res, next) {
  try {
    const { features, feedbackEnabled } = req.body;
    const result = aiService.updateAiSettings({ features, feedbackEnabled });
    await governanceService.logAudit({
      actor: req.user,
      action: 'ai.settings.update',
      resourceType: 'ai_settings',
      resourceId: 'global',
      summary: 'Cập nhật cấu hình dịch vụ AI',
      metadata: { features, feedbackEnabled },
      ipAddress: req.ip,
    });
    res.json({
      success: true,
      message: 'Cập nhật cấu hình tính năng AI thành công',
      data: result,
    });
  } catch (err) {
    next(err);
  }
}

async function getSystemContent(req, res, next) {
  try {
    const content = await aiService.getSystemContentForAi();
    res.json({
      success: true,
      data: content,
    });
  } catch (err) {
    next(err);
  }
}

async function generateDraft(req, res, next) {
  try {
    const {
      topicTitle,
      topicLevel,
      exerciseType,
      count,
      extraNote,
      sourceLessonTitle,
      sourceLessonTranscript,
    } = req.body;

    const draft = await aiService.generateExerciseDraft({
      topicTitle,
      topicLevel,
      exerciseType,
      count,
      extraNote,
      sourceLessonTitle,
      sourceLessonTranscript,
    });

    res.json({
      success: true,
      message: 'AI đã tạo bản nháp bài học thành công',
      data: draft,
    });
  } catch (err) {
    next(err);
  }
}

async function saveDraft(req, res, next) {
  try {
    const { topicId, draftPayload } = req.body;
    const exercise = await aiService.saveDraftAsExercise({ topicId, draftPayload });
    res.status(201).json({
      success: true,
      message: 'Đã lưu bài học bản nháp vào hệ thống. Vui lòng kiểm tra và duyệt trước khi công bố.',
      data: exercise,
    });
  } catch (err) {
    next(err);
  }
}

async function lookupTerm(req, res, next) {
  try {
    const { term, contextSentence, topicTitle, lessonTitle } = req.body;
    const result = await aiService.lookupArchitectureTerm({
      userId: req.user?.id || null,
      term,
      contextSentence,
      topicTitle,
      lessonTitle,
    });
    res.json({
      success: true,
      data: result,
    });
  } catch (err) {
    next(err);
  }
}

async function getQuota(req, res, next) {
  try {
    const data = await aiService.getUserDailyQuota(req.user.id);
    res.json({ success: true, data });
  } catch (err) {
    next(err);
  }
}

async function explainMistake(req, res, next) {
  try {
    const data = await aiService.explainListeningMistake({
      userId: req.user.id,
      ...(req.body || {}),
    });
    res.json({ success: true, data });
  } catch (err) {
    next(err);
  }
}

async function evaluateSpeaking(req, res, next) {
  try {
    const data = await aiService.evaluateSpeaking({
      userId: req.user.id,
      ...(req.body || {}),
    });
    res.json({ success: true, data });
  } catch (err) {
    next(err);
  }
}

async function roleplayTurn(req, res, next) {
  try {
    const data = await aiService.roleplayTurn({
      userId: req.user.id,
      ...(req.body || {}),
    });
    res.json({ success: true, data });
  } catch (err) {
    next(err);
  }
}

async function roleplayHint(req, res, next) {
  try {
    const data = await aiService.roleplayHint({
      userId: req.user.id,
      ...(req.body || {}),
    });
    res.json({ success: true, data });
  } catch (err) {
    next(err);
  }
}

async function extractLessonVocab(req, res, next) {
  try {
    const { lessonTitle, topicTitle, transcript } = req.body;
    const result = await aiService.extractLessonVocabulary({
      lessonTitle,
      topicTitle,
      transcript,
    });
    res.json({
      success: true,
      message: 'Đã trích xuất danh sách từ vựng trọng tâm từ bài học',
      data: result,
    });
  } catch (err) {
    next(err);
  }
}

async function testSpeaking(req, res, next) {
  try {
    const { referenceText, studentTranscript, context, topicTitle, lessonTitle } = req.body;
    const result = await aiService.evaluateSpeaking({
      referenceText,
      studentTranscript,
      context,
      topicTitle,
      lessonTitle,
    });
    res.json({
      success: true,
      data: result,
    });
  } catch (err) {
    next(err);
  }
}

async function testStt(req, res, next) {
  try {
    if (!req.file) {
      return res.status(400).json({
        success: false,
        message: 'Vui lòng đính kèm tệp âm thanh (audio file) để thử nghiệm STT',
      });
    }

    const result = await transcribeAudio({
      audioBuffer: req.file.buffer,
      mimeType: req.file.mimetype,
    });

    res.json({
      success: true,
      data: result,
    });
  } catch (err) {
    next(err);
  }
}

module.exports = {
  getStatus,
  updateSettings,
  getSystemContent,
  generateDraft,
  saveDraft,
  lookupTerm,
  getQuota,
  explainMistake,
  evaluateSpeaking,
  roleplayTurn,
  roleplayHint,
  extractLessonVocab,
  testSpeaking,
  testStt,
};
