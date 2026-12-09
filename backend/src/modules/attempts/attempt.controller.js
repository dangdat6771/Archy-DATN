const attemptService = require('./attempt.service');
const attemptSessionService = require('./attempt-session.service');

async function submitListening(req, res, next) {
  try {
    const { exerciseId, submissionId, answers } = req.body;
    const userId = req.user.id;

    const { attempt, isDuplicate } = await attemptService.submitListening({
      userId,
      exerciseId,
      submissionId,
      answers,
    });

    res.status(isDuplicate ? 200 : 201).json({
      success: true,
      data: {
        attempt,
        isDuplicate,
      },
    });
  } catch (error) {
    next(error);
  }
}

async function submitSpeaking(req, res, next) {
  try {
    const {
      exerciseId,
      submissionId,
      transcript,
      durationSec,
      sentenceIndex,
      turnIndex,
      targetSentence,
      targetText,
      audioBase64,
      mimeType,
      hasVoice,
    } = req.body;
    const userId = req.user.id;
    const file = req.file;

    const { attempt, isDuplicate, aiEvaluation } = await attemptService.submitSpeaking({
      userId,
      exerciseId,
      submissionId,
      transcript,
      durationSec,
      sentenceIndex,
      turnIndex,
      targetSentence: targetSentence || targetText,
      audioBuffer: file ? file.buffer : null,
      mimeType: file ? file.mimetype : (mimeType || 'audio/wav'),
      audioBase64: audioBase64 || null,
      hasVoice,
    });

    res.status(isDuplicate ? 200 : 201).json({
      success: true,
      data: {
        attempt,
        isDuplicate,
        aiEvaluation,
      },
    });
  } catch (error) {
    next(error);
  }
}

async function listAttempts(req, res, next) {
  try {
    const { page, limit, skill, topicId, status } = req.query;
    const userId = req.user.id;

    const result = await attemptService.getUserAttempts({
      userId,
      page,
      limit,
      skill,
      topicId,
      status,
    });

    res.status(200).json({
      success: true,
      data: result.attempts,
      meta: result.meta,
    });
  } catch (error) {
    next(error);
  }
}

async function getAttempt(req, res, next) {
  try {
    const userId = req.user.id;
    const { id } = req.params;

    const attempt = await attemptService.getAttemptById({
      userId,
      attemptId: id,
    });

    res.status(200).json({
      success: true,
      data: attempt,
    });
  } catch (error) {
    next(error);
  }
}

async function deleteAttempt(req, res, next) {
  try {
    const userId = req.user.id;
    const { id } = req.params;

    const result = await attemptService.deleteAttemptById({
      userId,
      attemptId: id,
    });

    res.status(200).json({
      success: true,
      data: result,
    });
  } catch (error) {
    next(error);
  }
}

async function deleteAllAttempts(req, res, next) {
  try {
    const userId = req.user.id;
    const { confirm } = req.body || {};

    const result = await attemptService.deleteAllUserAttempts({
      userId,
      confirm,
    });

    res.status(200).json({
      success: true,
      data: result,
    });
  } catch (error) {
    next(error);
  }
}

async function startSession(req, res, next) {
  try {
    const userId = req.user.id;
    const { clientAttemptId, exerciseId, context, forceRestart, timeLimitSec } = req.body || {};
    const data = await attemptSessionService.startSession({
      userId,
      clientAttemptId,
      exerciseId,
      context: context || 'free',
      forceRestart: Boolean(forceRestart),
      timeLimitSec,
    });
    res.status(data.resumable ? 200 : 201).json({ success: true, data });
  } catch (error) {
    next(error);
  }
}

async function getOpenAttempt(req, res, next) {
  try {
    const userId = req.user.id;
    const { exerciseId } = req.query;
    const data = await attemptSessionService.getOpenAttempt({ userId, exerciseId });
    res.status(200).json({ success: true, data });
  } catch (error) {
    next(error);
  }
}

async function saveAnswer(req, res, next) {
  try {
    const userId = req.user.id;
    const { id, qid } = req.params;
    const { answer, clientRev, currentIndex } = req.body || {};
    const attempt = await attemptSessionService.saveAnswer({
      userId,
      attemptId: id,
      qid,
      answer,
      clientRev,
      currentIndex,
    });
    res.status(200).json({ success: true, data: attempt });
  } catch (error) {
    next(error);
  }
}

async function syncOps(req, res, next) {
  try {
    const userId = req.user.id;
    const { id } = req.params;
    const { ops, currentIndex } = req.body || {};
    const data = await attemptSessionService.syncOps({
      userId,
      attemptId: id,
      ops,
      currentIndex,
    });
    res.status(200).json({ success: true, data });
  } catch (error) {
    next(error);
  }
}

async function abandonSession(req, res, next) {
  try {
    const userId = req.user.id;
    const { id } = req.params;
    const { reason } = req.body || {};
    const attempt = await attemptSessionService.abandonSession({
      userId,
      attemptId: id,
      reason: reason || 'restart',
    });
    res.status(200).json({ success: true, data: attempt });
  } catch (error) {
    next(error);
  }
}

async function submitSession(req, res, next) {
  try {
    const userId = req.user.id;
    const { id } = req.params;
    const data = await attemptSessionService.submitSession({
      userId,
      attemptId: id,
    });
    res.status(data.isDuplicate ? 200 : 201).json({ success: true, data });
  } catch (error) {
    next(error);
  }
}

async function uploadSpeakingTake(req, res, next) {
  try {
    const userId = req.user.id;
    const { id } = req.params;
    const { itemId, targetText, durationSec, transcript, currentIndex, audioBase64, mimeType } =
      req.body || {};
    const file = req.file;
    let audioBuffer = file ? file.buffer : null;
    if (!audioBuffer && audioBase64) {
      audioBuffer = Buffer.from(String(audioBase64), 'base64');
    }
    const take = await attemptSessionService.uploadSpeakingTake({
      userId,
      attemptId: id,
      itemId,
      targetText,
      audioBuffer,
      mimeType: file ? file.mimetype : (mimeType || 'audio/wav'),
      durationSec,
      clientTranscript: transcript || '',
      currentIndex,
    });
    res.status(201).json({ success: true, data: take });
  } catch (error) {
    next(error);
  }
}

module.exports = {
  submitListening,
  submitSpeaking,
  listAttempts,
  getAttempt,
  deleteAttempt,
  deleteAllAttempts,
  startSession,
  getOpenAttempt,
  saveAnswer,
  syncOps,
  abandonSession,
  submitSession,
  uploadSpeakingTake,
};
