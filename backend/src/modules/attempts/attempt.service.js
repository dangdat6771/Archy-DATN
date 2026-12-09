const crypto = require('crypto');
const { repositories } = require('../../database/repositories');
const { AppError } = require('../../middleware/error');
const r2Service = require('../uploads/r2.service');
const sttService = require('../ai/stt.service');

/**
 * Phân tích năng lượng giọng nói từ buffer WAV 16-bit PCM để biết micro có thu được tiếng nói thực tế hay không
 */
function analyzeWavVoiceEnergy(buf) {
  if (!Buffer.isBuffer(buf) || buf.length <= 44) {
    return { hasVoice: false, maxAmp: 0, voiceFrames: 0 };
  }
  let maxPeak = 0;
  let voiceSamples = 0;
  const startOffset = 44;
  const totalSamples = Math.floor((buf.length - startOffset) / 2);
  if (totalSamples <= 0) {
    return { hasVoice: false, maxAmp: 0, voiceFrames: 0 };
  }
  for (let i = startOffset; i + 1 < buf.length; i += 2) {
    const sample = Math.abs(buf.readInt16LE(i));
    if (sample > maxPeak) maxPeak = sample;
    if (sample > 850) voiceSamples++;
  }
  const maxAmp = maxPeak / 32768;
  const voiceRatio = voiceSamples / totalSamples;
  return {
    hasVoice: maxAmp >= 0.035 && voiceRatio >= 0.005,
    maxAmp,
    voiceRatio,
  };
}

function computeFingerprint(exerciseId, answers) {
  return crypto
    .createHash('sha256')
    .update(JSON.stringify({ exerciseId: String(exerciseId), answers }))
    .digest('hex');
}

function computeWordSimilarity(targetText, studentTranscript) {
  const target = String(targetText || '').toLowerCase().match(/[a-z0-9']+/g) || [];
  const spoken = new Set(String(studentTranscript || '').toLowerCase().match(/[a-z0-9']+/g) || []);
  const missingWords = target.filter((word) => !spoken.has(word));
  const totalWords = target.length;
  const matchedWords = totalWords - missingWords.length;
  return {
    matchedWords,
    totalWords,
    percent: totalWords ? Math.round((matchedWords * 100) / totalWords) : 0,
    missingWords,
  };
}

function normalizeAnswerText(val) {
  return String(val || '')
    .trim()
    .toLowerCase()
    .replace(/\s+/g, ' ');
}

async function submitListening({ userId, exerciseId, submissionId, answers = [] }) {
  if (!exerciseId) {
    throw new AppError('Thiếu mã bài tập (exerciseId)', 400, 'VALIDATION_ERROR');
  }

  // Kiểm tra chống nộp trùng (Idempotency)
  if (submissionId) {
    const existing = await repositories.attempts.findBySubmission(userId, submissionId);
    if (existing) {
      return { attempt: existing, isDuplicate: true };
    }
  }

  const exercise = await repositories.exercises.findById(exerciseId);
  if (!exercise) {
    throw new AppError('Không tìm thấy bài tập nghe', 404, 'EXERCISE_NOT_FOUND');
  }

  const questions = Array.isArray(exercise.questions) ? exercise.questions : [];
  const answerMap = new Map();
  if (Array.isArray(answers)) {
    for (const ans of answers) {
      if (ans && ans.qid !== undefined) {
        answerMap.set(String(ans.qid), String(ans.value ?? ans.answer ?? ''));
      }
    }
  }

  let correctCount = 0;
  const itemResults = [];

  for (let i = 0; i < questions.length; i++) {
    const q = questions[i];
    const qid = String(q.qid || `q${i + 1}`);
    const ansObj = (Array.isArray(answers) && answers.find((a) => a && (String(a.qid) === qid || String(a.qid) === `q${i + 1}`))) || (answers && answers[i]);
    let studentAnswer = (
      answerMap.get(qid) ??
      answerMap.get(`q_${i}`) ??
      answerMap.get(`q${i + 1}`) ??
      (ansObj ? String(ansObj.value ?? ansObj.answer ?? '') : '')
    ).trim();

    if (!studentAnswer && ansObj && Array.isArray(ansObj.values) && ansObj.values.length > 0) {
      studentAnswer = ansObj.values.map((v) => String(v).trim()).filter(Boolean).join(', ');
    }

    const correctAnswers = Array.isArray(q.correctAnswers) && q.correctAnswers.length > 0
      ? q.correctAnswers
      : (q.correctAnswer ? [q.correctAnswer] : (q.correctOptionId ? [q.correctOptionId] : []));

    // Hỗ trợ tự động đối chiếu cả chữ cái A, B, C, D lẫn văn bản nội dung phương án và hình ảnh (listening_image_choice)
    const options = Array.isArray(q.options) ? q.options : [];
    const expandedCorrect = [...correctAnswers];
    if (q.correctOptionId) {
      expandedCorrect.push(String(q.correctOptionId));
    }

    for (let optIdx = 0; optIdx < options.length; optIdx++) {
      const optItem = options[optIdx];
      const optLetter = String.fromCharCode(65 + optIdx); // A, B, C, D
      if (typeof optItem === 'object' && optItem !== null) {
        const optId = String(optItem.id || optLetter).trim();
        const optVal = String(optItem.label || optItem.en || optItem.text || optItem.value || '').trim();
        const optVi = String(optItem.labelVi || optItem.vi || '').trim();
        const optImg = String(optItem.imageUrl || optItem.image || '').trim();
        const candidates = [optId, optLetter, optVal, optVi, optImg].filter(Boolean);
        const isCorrectOption =
          (q.correctOptionId && normalizeAnswerText(q.correctOptionId) === normalizeAnswerText(optId)) ||
          correctAnswers.some((c) => candidates.some((cand) => normalizeAnswerText(c) === normalizeAnswerText(cand)));
        if (isCorrectOption) {
          expandedCorrect.push(...candidates);
        }
      } else {
        const optVal = String(optItem || '');
        if (correctAnswers.some((c) => normalizeAnswerText(c) === normalizeAnswerText(optVal))) {
          expandedCorrect.push(optLetter);
        }
        if (correctAnswers.some((c) => normalizeAnswerText(c) === normalizeAnswerText(optLetter))) {
          expandedCorrect.push(optVal);
        }
      }
    }

    const acceptedVariants = Array.isArray(q.acceptedVariants) ? q.acceptedVariants : [];
    const allAccepted = [...expandedCorrect, ...acceptedVariants].map(normalizeAnswerText).filter(Boolean);

    let isCorrect = false;

    // Hỗ trợ bài Nghe & Sắp xếp thứ tự từ trong câu (listening_word_order), Nghe chọn hình (listening_image_choice) và Điền từ đa chỗ trống
    if (exercise.type === 'listening_word_order') {
      const stripPunct = (s) => normalizeAnswerText(String(s || '').replace(/[.,!?;:"'()[\]]+/g, ' '));
      let studentJoined = '';
      if (ansObj && Array.isArray(ansObj.values) && ansObj.values.length > 0) {
        studentJoined = stripPunct(ansObj.values.join(' '));
      } else {
        studentJoined = stripPunct(studentAnswer);
      }
      const targetJoined = stripPunct(correctAnswers.join(' '));
      const promptJoined = stripPunct(q.prompt || '');
      isCorrect =
        studentJoined.length > 0 &&
        (studentJoined === targetJoined ||
          (promptJoined.length > 0 && studentJoined === promptJoined) ||
          allAccepted.some((acc) => stripPunct(acc) === studentJoined));
    } else if (exercise.type === 'listening_image_choice') {
      const normStudent = normalizeAnswerText(studentAnswer);
      isCorrect = normStudent.length > 0 && allAccepted.includes(normStudent);
    } else if (correctAnswers.length > 1) {
      let studentParts = [];
      if (ansObj && Array.isArray(ansObj.values) && ansObj.values.length > 0) {
        studentParts = ansObj.values.map((v) => normalizeAnswerText(String(v)));
      } else {
        studentParts = studentAnswer.split(/[,;/|\n]+/).map((v) => normalizeAnswerText(v)).filter(Boolean);
      }

      if (studentParts.length >= correctAnswers.length) {
        let allMatched = true;
        for (let k = 0; k < correctAnswers.length; k++) {
          const target = normalizeAnswerText(correctAnswers[k]);
          const studentPart = studentParts[k] || '';
          if (studentPart !== target) {
            allMatched = false;
            break;
          }
        }
        isCorrect = allMatched;
      } else {
        const fullTarget = correctAnswers.map(normalizeAnswerText).join(', ');
        const fullNormStudent = normalizeAnswerText(studentAnswer);
        isCorrect = fullNormStudent.length > 0 && (fullNormStudent === fullTarget || allAccepted.includes(fullNormStudent));
      }
    } else {
      const normStudent = normalizeAnswerText(studentAnswer);
      isCorrect = normStudent.length > 0 && allAccepted.includes(normStudent);
    }

    if (isCorrect) correctCount++;

    itemResults.push({
      qid,
      prompt: q.prompt || '',
      promptVi: q.promptVi || '',
      isCorrect,
      studentAnswer,
      correctOptionId: q.correctOptionId || undefined,
      correctAnswers,
      options: exercise.type === 'listening_image_choice' ? options : undefined,
      explanation: q.explanation || '',
    });
  }

  const total = questions.length;
  const percent = total > 0 ? Math.round((correctCount * 100) / total) : 100;

  const attempt = await repositories.attempts.create({
    userId,
    exerciseId: exercise.id,
    topicId: exercise.topicId,
    submissionId: submissionId || `sub_${Date.now()}`,
    fingerprint: computeFingerprint(exerciseId, answers),
    skill: 'listening',
    type: exercise.type || 'listening_general',
    status: 'completed',
    result: {
      correct: correctCount,
      total,
      percent,
    },
    itemResults,
  });

  return { attempt, isDuplicate: false };
}

async function submitSpeaking({
  userId,
  exerciseId,
  submissionId,
  transcript,
  durationSec,
  sentenceIndex,
  turnIndex,
  targetSentence,
  audioBuffer,
  mimeType,
  audioBase64,
  hasVoice,
}) {
  if (!exerciseId) {
    throw new AppError('Thiếu mã bài tập (exerciseId)', 400, 'VALIDATION_ERROR');
  }

  if (submissionId) {
    const existing = await repositories.attempts.findBySubmission(userId, submissionId);
    if (existing) {
      return { attempt: existing, isDuplicate: true, aiEvaluation: existing.aiEvaluation };
    }
  }

  const exercise = await repositories.exercises.findById(exerciseId);
  if (!exercise) {
    throw new AppError('Không tìm thấy bài tập nói', 404, 'EXERCISE_NOT_FOUND');
  }

  // Xác định câu mục tiêu: ưu tiên targetSentence gửi lên, hoặc tìm theo turnIndex (roleplay) / sentenceIndex (shadowing, guided)
  let targetText = targetSentence || '';
  let matchedTurn = null;
  const resolvedTurnIdx = turnIndex != null ? Number(turnIndex) : (sentenceIndex != null ? Number(sentenceIndex) : null);

  if (exercise.type === 'speaking_roleplay' && Array.isArray(exercise.speaking?.roleplayTurns)) {
    if (resolvedTurnIdx != null) {
      matchedTurn =
        exercise.speaking.roleplayTurns.find((t) => Number(t.turnIndex) === resolvedTurnIdx) ||
        exercise.speaking.roleplayTurns[resolvedTurnIdx - 1] ||
        null;
    } else {
      matchedTurn = exercise.speaking.roleplayTurns[0] || null;
    }
    if (!targetText && matchedTurn) {
      targetText = matchedTurn.suggestedAnswer || matchedTurn.question || matchedTurn.line || '';
    }
  }

  if (!targetText && sentenceIndex != null && Array.isArray(exercise.speaking?.sentences)) {
    const sIdxNum = Number(sentenceIndex);
    const foundSent = exercise.speaking.sentences.find(
      (s) => s.sentenceIndex === sIdxNum || s.order === sIdxNum
    ) || exercise.speaking.sentences[sIdxNum - 1];
    if (foundSent?.text) {
      targetText = foundSent.text;
    }
  }
  if (!targetText) {
    targetText =
      exercise.speaking?.suggestedAnswer ||
      exercise.speaking?.targetText ||
      exercise.transcriptEn ||
      '';
  }

  // 1. Giải mã file ghi âm thực tế từ Microphone (multipart buffer hoặc audioBase64)
  let bufferToUpload = audioBuffer;
  let uploadMime = mimeType || 'audio/wav';

  if (!bufferToUpload && audioBase64) {
    try {
      const cleanBase64 = String(audioBase64).replace(/^data:audio\/[^;]+;base64,/, '');
      bufferToUpload = Buffer.from(cleanBase64, 'base64');
    } catch (e) {
      console.warn('[AttemptService] Lỗi giải mã audioBase64:', e.message);
    }
  }

  const hasRealAudioBuffer = Boolean(bufferToUpload && bufferToUpload.length > 100);
  const wavEnergy = hasRealAudioBuffer ? analyzeWavVoiceEnergy(bufferToUpload) : { hasVoice: false, maxAmp: 0 };
  const clientDetectedVoice = hasVoice === true || hasVoice === 'true' || wavEnergy.hasVoice;

  // 2. Nhận diện giọng nói thật (Speech-to-Text qua Gemini Multimodal Audio) nếu có file ghi âm
  let resolvedTranscript = String(transcript || '').trim();
  let sttProviderUsed = 'archy_stt';
  let sttIsNonEnglish = false;
  let sttErrorNote = '';

  if (hasRealAudioBuffer && !resolvedTranscript) {
    if (!clientDetectedVoice) {
      // Micro không thu được tiếng động / giọng nói nào (im lặng hoàn toàn)
      resolvedTranscript = '';
      sttProviderUsed = 'mic_silence_detector';
    } else {
      try {
        // Không truyền referenceText để STT nghe trung thực, tuyệt đối không ảo giác câu mẫu
        const sttRes = await sttService.transcribeAudio({
          audioBuffer: bufferToUpload,
          mimeType: uploadMime,
        });
        sttProviderUsed = sttRes.provider || 'gemini';
        sttIsNonEnglish = Boolean(sttRes.isNonEnglish);
        if (sttRes.transcript && sttRes.transcript.trim().length > 0) {
          resolvedTranscript = sttRes.transcript.trim();
        } else {
          resolvedTranscript = '';
        }
      } catch (sttErr) {
        console.warn('[AttemptService] Lỗi Gemini STT:', sttErr.message);
        resolvedTranscript = '';
        sttErrorNote = sttErr.message || 'Lỗi kết nối nhận diện giọng nói';
      }
    }
  }

  // Kiểm tra thêm dấu tiếng Việt phòng trường hợp client gửi trực tiếp transcript tiếng Việt
  if (!sttIsNonEnglish && /[àáạảãâầấậẩẫăằắặẳẵèéẹẻẽêềếệểễìíịỉĩòóọỏõôồốộổỗơờớợởỡùúụủũưừứựửữỳýỵỷỹđ]/i.test(resolvedTranscript)) {
    sttIsNonEnglish = true;
  }

  const rawSim = computeWordSimilarity(targetText, resolvedTranscript);
  const sim = sttIsNonEnglish
    ? { ...rawSim, matchedWords: 0, percent: 0 }
    : rawSim;

  // Kiểm tra thêm độ khớp từ khóa (keywords) cho bài nhập vai trả lời câu hỏi
  let matchedKeywords = [];
  let missingKeywords = [];
  const turnKeywords = Array.isArray(matchedTurn?.keywords) && matchedTurn.keywords.length > 0
    ? matchedTurn.keywords
    : (Array.isArray(exercise.speaking?.keywords) ? exercise.speaking.keywords : []);

  if (turnKeywords.length > 0 && !sttIsNonEnglish) {
    const normTranscript = String(resolvedTranscript || '').toLowerCase();
    turnKeywords.forEach((kw) => {
      const cleanKw = String(kw || '').trim();
      if (!cleanKw) return;
      if (normTranscript.includes(cleanKw.toLowerCase())) {
        matchedKeywords.push(cleanKw);
      } else {
        missingKeywords.push(cleanKw);
      }
    });
  } else if (turnKeywords.length > 0) {
    missingKeywords = turnKeywords.map((kw) => String(kw || '').trim()).filter(Boolean);
  }

  const isRoleplay = exercise.type === 'speaking_roleplay';
  const noVoiceDetected = hasRealAudioBuffer && !clientDetectedVoice && !resolvedTranscript;
  const aiFeedback = noVoiceDetected
    ? 'Chưa thu được giọng nói từ Micro. Hãy kiểm tra lại quyền Micro / Tai nghe Bluetooth (hoặc bật "Virtual microphone uses host audio input" trong Extended Controls của máy ảo) và nói to, rõ hơn nhé!'
    : sttIsNonEnglish
    ? 'Hệ thống nhận thấy bạn đang nói tiếng Việt (hoặc không phải tiếng Anh). Hãy nhìn gợi ý và nói lại bằng tiếng Anh nhé!'
    : (!resolvedTranscript && hasRealAudioBuffer)
    ? (sttErrorNote
        ? 'Không thể nhận diện giọng nói lúc này. Vui lòng nói rõ ràng hơn và thử lại!'
        : 'Chưa nghe rõ câu tiếng Anh của bạn. Hãy nói chậm, rõ từng từ theo gợi ý rồi thử lại nhé!')
    : isRoleplay
    ? (sim.percent >= 80
        ? `Câu trả lời nhập vai rất tự nhiên và đúng trọng tâm câu hỏi! Bạn đã vận dụng tốt các từ khóa kiến trúc${matchedKeywords.length ? ` (${matchedKeywords.join(', ')})` : ''}.`
        : sim.percent >= 55
        ? `Bạn đã trả lời đúng ý chính của câu hỏi. Hãy bổ sung thêm từ khóa gợi ý${missingKeywords.length ? ` như "${missingKeywords.join(', ')}"` : ''} để câu trả lời đầy đủ hơn.`
        : 'Câu trả lời chưa khớp nội dung tiếng Anh yêu cầu. Hãy xem kỹ Gợi ý (Hints) và bấm micro nói lại rõ ràng hơn nhé!')
    : (sim.percent >= 85
        ? 'Phát âm rất tốt, nhịp điệu và ngữ điệu tự nhiên, từ vựng kiến trúc chuẩn xác.'
        : sim.percent >= 60
        ? 'Bạn đã phát âm đúng phần lớn từ khóa. Chú ý nhấn trọng âm và ngữ điệu tự nhiên hơn ở cuối câu.'
        : 'Phát âm chưa khớp câu mẫu. Hãy nghe kỹ audio câu mẫu rồi bấm micro đọc lại rõ ràng hơn nhé!');

  // 3. Lưu file âm thanh ghi âm của sinh viên lên Cloudflare R2
  let audioUrl = null;
  let r2Key = null;

  // Nếu client chưa gửi dữ liệu âm thanh nhị phân (chế độ giả lập micro mobile),
  // tự động tạo 1 buffer WAV chuẩn ngắn để lưu lên Cloudflare R2 cho việc kiểm chứng
  if (!bufferToUpload && r2Service.isR2Configured()) {
    try {
      const sampleRate = 8000;
      const numChannels = 1;
      const bitsPerSample = 16;
      const dataSize = 8000; // ~0.5s audio clip
      const wavHeader = Buffer.alloc(44);
      wavHeader.write('RIFF', 0);
      wavHeader.writeUInt32LE(36 + dataSize, 4);
      wavHeader.write('WAVE', 8);
      wavHeader.write('fmt ', 12);
      wavHeader.writeUInt32LE(16, 16);
      wavHeader.writeUInt16LE(1, 20); // PCM
      wavHeader.writeUInt16LE(numChannels, 22);
      wavHeader.writeUInt32LE(sampleRate, 24);
      wavHeader.writeUInt32LE(sampleRate * numChannels * (bitsPerSample / 8), 28);
      wavHeader.writeUInt16LE(numChannels * (bitsPerSample / 8), 32);
      wavHeader.writeUInt16LE(bitsPerSample, 34);
      wavHeader.write('data', 36);
      wavHeader.writeUInt32LE(dataSize, 40);
      const audioData = Buffer.alloc(dataSize);
      bufferToUpload = Buffer.concat([wavHeader, audioData]);
      uploadMime = 'audio/wav';
    } catch (createBufErr) {
      console.warn('[AttemptService] Lỗi tạo placeholder audio buffer:', createBufErr.message);
    }
  }

  if (bufferToUpload && r2Service.isR2Configured()) {
    try {
      const ext = uploadMime.includes('wav')
        ? '.wav'
        : uploadMime.includes('mp3')
        ? '.mp3'
        : uploadMime.includes('webm')
        ? '.webm'
        : '.m4a';

      const uploadRes = await r2Service.uploadBufferToR2(bufferToUpload, {
        userId,
        folder: 'student-recordings',
        ext,
        contentType: uploadMime,
        purpose: 'student_speaking_shadowing',
      });
      audioUrl = uploadRes.url;
      r2Key = uploadRes.key;
    } catch (err) {
      console.warn('[AttemptService] Lưu file ghi âm lên R2 thất bại:', err.message);
    }
  }

  const displayTranscript = resolvedTranscript || (noVoiceDetected ? '[Chưa thu được giọng nói từ Micro]' : targetText);

  const speakingResult = {
    sttProvider: sttProviderUsed,
    sttStatus: 'completed',
    transcript: displayTranscript,
    targetText,
    audioUrl,
    r2Key,
    similarity: {
      matchedWords: sim.matchedWords,
      totalWords: sim.totalWords,
      percent: sim.percent,
      missingWords: sim.missingWords,
    },
    matchedWords: sim.matchedWords,
    totalWords: sim.totalWords,
    percent: sim.percent,
    missingWords: sim.missingWords,
    matchedKeywords,
    missingKeywords,
    feedbackStatus: 'completed',
    feedbackText: aiFeedback,
    durationSec: Number(durationSec) || 0,
    sentenceIndex: resolvedTurnIdx || 1,
    turnIndex: resolvedTurnIdx || 1,
  };

  const attempt = await repositories.attempts.create({
    userId,
    exerciseId: exercise.id,
    topicId: exercise.topicId,
    submissionId: submissionId || `sub_${Date.now()}`,
    skill: 'speaking',
    type: exercise.type || 'speaking_shadowing',
    status: 'completed',
    result: {
      correct: sim.matchedWords,
      total: sim.totalWords,
      percent: sim.percent,
      matchedWords: sim.matchedWords,
      totalWords: sim.totalWords,
      missingWords: sim.missingWords,
      matchedKeywords,
      missingKeywords,
      audioUrl,
      r2Key,
    },
    transcript: transcript || '',
    audioDurationSec: Number(durationSec) || 0,
    audioUrl,
  });

  // Gắn speaking result vào response để student_app hiển thị đầy đủ
  attempt.speaking = speakingResult;
  attempt.audioUrl = audioUrl;

  return {
    attempt,
    isDuplicate: false,
    aiEvaluation: {
      feedback: aiFeedback,
      feedbackText: aiFeedback,
      percent: sim.percent,
      matchedWords: sim.matchedWords,
      totalWords: sim.totalWords,
      missingWords: sim.missingWords,
      matchedKeywords,
      missingKeywords,
    },
  };
}

async function getUserAttempts({ userId, page = 1, limit = 20, skill, topicId, status }) {
  const attemptSessionService = require('./attempt-session.service');
  const { config } = require('../../config');
  await attemptSessionService.expireStaleAttempts(userId);
  return repositories.attempts.listOwned({
    userId,
    page,
    limit,
    skill,
    topicId,
    status,
    abandonedRetentionDays: config.attempts?.abandonedRetentionDays || 30,
  });
}

async function getAttemptById({ userId, attemptId }) {
  const attempt = await repositories.attempts.findOwned(userId, attemptId);
  if (!attempt) {
    throw new AppError('Không tìm thấy lịch sử bài làm', 404, 'ATTEMPT_NOT_FOUND');
  }
  const { getPool } = require('../../database/connection');
  const pool = getPool();
  const [ansRes, takesRes] = await Promise.all([
    pool.query(
      `SELECT qid, answer, client_rev, answered_at FROM attempt_answers WHERE attempt_id = $1 ORDER BY answered_at ASC`,
      [attemptId]
    ),
    pool.query(
      `SELECT id, item_id, take_no, target_text, audio_url, audio_duration_sec, scoring_status, transcript, result, error_message, created_at, scored_at
       FROM speaking_takes WHERE attempt_id = $1 ORDER BY item_id ASC, take_no DESC`,
      [attemptId]
    ),
  ]);
  return {
    ...attempt,
    answers: ansRes.rows.map((a) => ({
      qid: a.qid,
      answer: a.answer,
      clientRev: Number(a.client_rev) || 1,
      answeredAt: a.answered_at,
    })),
    takes: takesRes.rows.map((t) => ({
      id: t.id,
      itemId: t.item_id,
      takeNo: Number(t.take_no) || 1,
      targetText: t.target_text || '',
      audioUrl: t.audio_url || null,
      audioDurationSec: parseFloat(t.audio_duration_sec) || 0,
      scoringStatus: t.scoring_status,
      transcript: t.transcript || '',
      result: t.result || null,
      errorMessage: t.error_message || null,
      createdAt: t.created_at,
      scoredAt: t.scored_at || null,
    })),
  };
}

async function deleteAttemptById({ userId, attemptId }) {
  const deleted = await repositories.attempts.deleteOwned(userId, attemptId);
  if (!deleted) {
    throw new AppError('Không tìm thấy lịch sử bài làm cần xóa', 404, 'ATTEMPT_NOT_FOUND');
  }
  return { id: attemptId, deleted: true };
}

async function deleteAllUserAttempts({ userId }) {
  const deletedCount = await repositories.attempts.deleteAllOwned(userId);
  return { deletedCount };
}

module.exports = {
  submitListening,
  submitSpeaking,
  getUserAttempts,
  getAttemptById,
  deleteAttemptById,
  deleteAllUserAttempts,
  computeFingerprint,
  computeWordSimilarity,
};
