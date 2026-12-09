const crypto = require('crypto');
const { getPool } = require('../../database/connection');
const { repositories } = require('../../database/repositories');
const { config } = require('../../config');
const { AppError } = require('../../middleware/error');
const geminiClient = require('./gemini.client');

function getDailyLimits() {
  return {
    roleplay_session: config.ai?.dailyLimits?.roleplaySessions || 2,
    vocab_lookup: config.ai?.dailyLimits?.vocabLookups || 20,
    mistake_explain: config.ai?.dailyLimits?.mistakeExplains || 15,
    speaking_eval: config.ai?.dailyLimits?.speakingEvals || 10,
    roleplay_hint: config.ai?.dailyLimits?.roleplayHints || 10,
    maxRoleplayTurns: config.ai?.dailyLimits?.maxRoleplayTurnsPerSession || 5,
  };
}

function normalizeTerm(term) {
  return String(term || '')
    .trim()
    .toLowerCase()
    .replace(/^[^a-z0-9]+|[^a-z0-9]+$/gi, '')
    .replace(/\s+/g, ' ');
}

function makeContextKey(contextSentence) {
  const clean = String(contextSentence || '').trim().toLowerCase().replace(/\s+/g, ' ');
  if (!clean) return '';
  return crypto.createHash('sha1').update(clean).digest('hex').slice(0, 16);
}

function computeWordSimilarity(targetText, studentTranscript) {
  const clean = (s) =>
    String(s || '')
      .toLowerCase()
      .replace(/[^a-z0-9\s']/g, ' ')
      .split(/\s+/)
      .filter(Boolean);
  const targetWords = clean(targetText);
  const spokenWords = clean(studentTranscript);
  if (targetWords.length === 0) {
    return { score: spokenWords.length > 0 ? 75 : 0, missingWords: [] };
  }
  if (spokenWords.length === 0) {
    return { score: 0, missingWords: targetWords.slice(0, 5) };
  }
  const spokenBag = [...spokenWords];
  const missing = [];
  let matched = 0;
  for (const tw of targetWords) {
    const idx = spokenBag.indexOf(tw);
    if (idx !== -1) {
      matched++;
      spokenBag.splice(idx, 1);
    } else {
      missing.push(tw);
    }
  }
  const recall = matched / targetWords.length;
  const precision = matched / spokenWords.length;
  const f1 = recall + precision > 0 ? Math.round(((2 * recall * precision) / (recall + precision)) * 100) : 0;
  return { score: f1, missingWords: missing.slice(0, 5) };
}

async function getDailyUsageCount(pool, userId, feature) {
  if (!userId) return 0;
  const res = await pool.query(
    `SELECT used_count FROM ai_user_daily_usage
     WHERE user_id = $1 AND usage_date = CURRENT_DATE AND feature = $2`,
    [userId, feature]
  );
  return Number(res.rows[0]?.used_count) || 0;
}

async function incrementDailyUsage(pool, userId, feature) {
  if (!userId) return 1;
  const res = await pool.query(
    `INSERT INTO ai_user_daily_usage (user_id, usage_date, feature, used_count, updated_at)
     VALUES ($1, CURRENT_DATE, $2, 1, NOW())
     ON CONFLICT (user_id, usage_date, feature)
     DO UPDATE SET used_count = ai_user_daily_usage.used_count + 1, updated_at = NOW()
     RETURNING used_count`,
    [userId, feature]
  );
  return Number(res.rows[0]?.used_count) || 1;
}

/**
 * Trả về hạn mức AI còn lại trong ngày của từng sinh viên
 */
async function getUserDailyQuota(userId) {
  const pool = getPool();
  const limits = getDailyLimits();
  const res = await pool.query(
    `SELECT feature, used_count FROM ai_user_daily_usage
     WHERE user_id = $1 AND usage_date = CURRENT_DATE`,
    [userId]
  );
  const usedMap = {};
  for (const row of res.rows) {
    usedMap[row.feature] = Number(row.used_count) || 0;
  }

  const buildBucket = (featureKey, limitVal) => {
    const used = usedMap[featureKey] || 0;
    return {
      used,
      limit: limitVal,
      remaining: Math.max(0, limitVal - used),
    };
  };

  return {
    geminiConfigured: geminiClient.isGeminiConfigured(),
    feedbackEnabled: Boolean(config.ai?.feedbackEnabled),
    roleplaySessions: buildBucket('roleplay_session', limits.roleplay_session),
    vocabLookups: buildBucket('vocab_lookup', limits.vocab_lookup),
    mistakeExplains: buildBucket('mistake_explain', limits.mistake_explain),
    speakingEvals: buildBucket('speaking_eval', limits.speaking_eval),
    roleplayHints: buildBucket('roleplay_hint', limits.roleplay_hint),
  };
}

/**
 * 1. TRA NGHĨA TỪ VỰNG THEO NGỮ CẢNH (CÓ CACHE DB DÙNG CHUNG)
 */
async function lookupArchitectureTerm({
  userId = null,
  term,
  contextSentence = '',
  topicTitle = '',
  lessonTitle = '',
}) {
  const cleanTerm = normalizeTerm(term);
  if (!cleanTerm) {
    throw new AppError('Vui lòng chọn hoặc nhập từ vựng cần tra nghĩa', 400, 'VALIDATION_ERROR');
  }

  const pool = getPool();
  const ctxKey = makeContextKey(contextSentence);
  const limits = getDailyLimits();

  // 1) Kiểm tra cache DB trước (0 tốn quota AI!)
  const cacheRes = await pool.query(
    `SELECT id, result_json FROM ai_vocab_cache
     WHERE normalized_term = $1 AND (context_key = $2 OR context_key = '')
     ORDER BY CASE WHEN context_key = $2 THEN 0 ELSE 1 END
     LIMIT 1`,
    [cleanTerm, ctxKey]
  );
  if (cacheRes.rows.length > 0) {
    const cachedRow = cacheRes.rows[0];
    await pool.query(
      `UPDATE ai_vocab_cache SET hit_count = hit_count + 1, updated_at = NOW() WHERE id = $1`,
      [cachedRow.id]
    );
    const used = await getDailyUsageCount(pool, userId, 'vocab_lookup');
    return {
      ...cachedRow.result_json,
      term: cachedRow.result_json.term || term.trim(),
      source: 'cache',
      cached: true,
      quota: {
        used,
        limit: limits.vocab_lookup,
        remaining: Math.max(0, limits.vocab_lookup - used),
      },
    };
  }

  // 2) Kiểm tra hạn mức cá nhân trong ngày & gọi Gemini
  const usedToday = await getDailyUsageCount(pool, userId, 'vocab_lookup');
  const canUseAi =
    geminiClient.isGeminiConfigured() &&
    config.ai?.feedbackEnabled &&
    usedToday < limits.vocab_lookup;

  if (canUseAi) {
    try {
      const prompt = `Bạn là gia sư tiếng Anh cho sinh viên Việt Nam. Hãy giải thích từ/cụm từ tiếng Anh "${term.trim()}" ngắn gọn, dễ hiểu.
Ngữ cảnh câu: "${contextSentence || 'Không có'}"
Chủ đề/Bài học: "${topicTitle || ''} ${lessonTitle || ''}"

Trả về DUY NHẤT JSON hợp lệ với đúng các trường sau:
{
  "term": "${term.trim()}",
  "ipa": "/phiên âm IPA/",
  "partOfSpeech": "danh từ / động từ / tính từ / cụm từ",
  "meaningVi": "nghĩa tiếng Việt ngắn gọn (tối đa 12 từ)",
  "contextMeaningVi": "nghĩa trong câu ngữ cảnh (tối đa 18 từ)",
  "exampleEn": "1 câu ví dụ tiếng Anh ngắn dễ nhớ",
  "exampleVi": "dịch tiếng Việt của câu ví dụ",
  "memoryTip": "1 mẹo nhớ nhanh ngắn gọn (tối đa 16 từ)"
}`;

      const aiJson = await geminiClient.generateStructuredContent({
        prompt,
        temperature: 0.25,
        timeoutMs: 12000,
      });

      const normalizedResult = {
        term: aiJson.term || term.trim(),
        ipa: aiJson.ipa || '',
        partOfSpeech: aiJson.partOfSpeech || 'từ vựng',
        meaningVi: aiJson.meaningVi || 'Chưa có nghĩa',
        contextMeaningVi: aiJson.contextMeaningVi || aiJson.meaningVi || '',
        exampleEn: aiJson.exampleEn || '',
        exampleVi: aiJson.exampleVi || '',
        memoryTip: aiJson.memoryTip || '',
      };

      // Lưu vào cache DB để mọi sinh viên sau tra lại miễn phí
      await pool.query(
        `INSERT INTO ai_vocab_cache (normalized_term, context_key, term_display, result_json)
         VALUES ($1, $2, $3, $4::jsonb)
         ON CONFLICT (normalized_term, context_key)
         DO UPDATE SET result_json = EXCLUDED.result_json, updated_at = NOW()`,
        [cleanTerm, ctxKey, normalizedResult.term, JSON.stringify(normalizedResult)]
      );

      const nextUsed = await incrementDailyUsage(pool, userId, 'vocab_lookup');
      return {
        ...normalizedResult,
        source: 'ai',
        cached: false,
        quota: {
          used: nextUsed,
          limit: limits.vocab_lookup,
          remaining: Math.max(0, limits.vocab_lookup - nextUsed),
        },
      };
    } catch (err) {
      console.warn('[AI Vocab] Gemini fallback:', err.message);
    }
  }

  // 3) Fallback từ bảng lessons.vocabulary trong DB (không bao giờ lỗi app)
  const vocabRes = await pool.query(
    `SELECT vocabulary FROM lessons WHERE status = 'published' AND vocabulary IS NOT NULL LIMIT 30`
  );
  for (const row of vocabRes.rows) {
    const list = Array.isArray(row.vocabulary) ? row.vocabulary : [];
    const found = list.find(
      (v) => v && normalizeTerm(v.word || v.term || '') === cleanTerm
    );
    if (found) {
      return {
        term: found.word || found.term || term.trim(),
        ipa: found.ipa || found.phonetic || '',
        partOfSpeech: found.pos || found.partOfSpeech || 'từ vựng',
        meaningVi: found.meaning || found.meaningVi || '',
        contextMeaningVi: found.meaning || found.meaningVi || '',
        exampleEn: found.example || '',
        exampleVi: found.exampleVi || '',
        memoryTip: 'Từ vựng trọng tâm có sẵn trong bài học.',
        source: 'lesson_vocab',
        cached: true,
        quota: {
          used: usedToday,
          limit: limits.vocab_lookup,
          remaining: Math.max(0, limits.vocab_lookup - usedToday),
        },
      };
    }
  }

  const quotaExceeded = usedToday >= limits.vocab_lookup;
  return {
    term: term.trim(),
    ipa: '',
    partOfSpeech: 'từ vựng',
    meaningVi: quotaExceeded
      ? `Bạn đã dùng hết ${limits.vocab_lookup} lượt tra từ AI hôm nay (các từ đã lưu vẫn tra miễn phí).`
      : 'AI tạm bận, bạn hãy thử tra lại sau ít phút nhé.',
    contextMeaningVi: '',
    exampleEn: '',
    exampleVi: '',
    memoryTip: '',
    source: 'fallback',
    cached: false,
    quotaExceeded,
    quota: {
      used: usedToday,
      limit: limits.vocab_lookup,
      remaining: Math.max(0, limits.vocab_lookup - usedToday),
    },
  };
}

/**
 * 2. GIA SƯ ĐÁNH GIÁ & GÓP Ý CHỈNH SỬA BÀI NÓI
 */
async function evaluateSpeaking({
  userId = null,
  targetText = '',
  studentTranscript = '',
  exerciseType = 'speaking_shadowing',
}) {
  const pool = getPool();
  const limits = getDailyLimits();
  const baseline = computeWordSimilarity(targetText, studentTranscript);

  const fallbackEval = {
    overallScore: baseline.score,
    score: baseline.score,
    pronunciationScore: baseline.score,
    fluencyScore: baseline.score,
    missingWords: baseline.missingWords,
    feedbackVi:
      baseline.score >= 85
        ? 'Phát âm rất rõ ràng và tự nhiên!'
        : baseline.score >= 60
          ? 'Khá tốt! Hãy chú ý đọc rõ các từ còn thiếu và giữ nhịp đều hơn.'
          : 'Hãy nghe lại câu mẫu và đọc chậm, rõ từng từ hơn nhé.',
    betterSentence: targetText || '',
    pronunciationTip:
      baseline.missingWords.length > 0
        ? `Chú ý phát âm rõ hơn các từ: ${baseline.missingWords.join(', ')}.`
        : 'Giữ ngữ điệu lên xuống tự nhiên ở cuối câu.',
    source: 'local_fallback',
  };

  if (!studentTranscript || !studentTranscript.trim()) {
    return fallbackEval;
  }

  const usedToday = userId ? await getDailyUsageCount(pool, userId, 'speaking_eval') : 0;
  const canUseAi =
    geminiClient.isGeminiConfigured() &&
    config.ai?.feedbackEnabled &&
    (!userId || usedToday < limits.speaking_eval);

  if (!canUseAi) {
    return {
      ...fallbackEval,
      quotaExceeded: Boolean(userId && usedToday >= limits.speaking_eval),
    };
  }

  try {
    const prompt = `Bạn là gia sư phát âm tiếng Anh thân thiện cho sinh viên Việt Nam.
Dạng bài: ${exerciseType}
Câu mẫu chuẩn: "${targetText}"
Câu sinh viên đọc (STT): "${studentTranscript}"
Điểm so khớp từ tham khảo: ${baseline.score}%

Trả về DUY NHẤT JSON hợp lệ:
{
  "overallScore": <số nguyên 0-100>,
  "pronunciationScore": <số nguyên 0-100>,
  "fluencyScore": <số nguyên 0-100>,
  "missingWords": ["tối đa 4 từ bị thiếu hoặc đọc nhầm"],
  "feedbackVi": "nhận xét khích lệ + góp ý sửa ngắn gọn bằng tiếng Việt (tối đa 25 từ)",
  "betterSentence": "câu tiếng Anh gợi ý chuẩn/tự nhiên hơn",
  "pronunciationTip": "1 mẹo phát âm cụ thể ngắn gọn (tối đa 18 từ)"
}`;

    const aiJson = await geminiClient.generateStructuredContent({
      prompt,
      temperature: 0.3,
      timeoutMs: 12000,
    });

    if (userId) {
      await incrementDailyUsage(pool, userId, 'speaking_eval');
    }

    const score = Math.max(0, Math.min(100, Math.round(Number(aiJson.overallScore) || baseline.score)));
    return {
      overallScore: score,
      score,
      pronunciationScore: Math.max(0, Math.min(100, Math.round(Number(aiJson.pronunciationScore) || score))),
      fluencyScore: Math.max(0, Math.min(100, Math.round(Number(aiJson.fluencyScore) || score))),
      missingWords: Array.isArray(aiJson.missingWords) ? aiJson.missingWords.slice(0, 5) : baseline.missingWords,
      feedbackVi: aiJson.feedbackVi || fallbackEval.feedbackVi,
      betterSentence: aiJson.betterSentence || targetText,
      pronunciationTip: aiJson.pronunciationTip || fallbackEval.pronunciationTip,
      source: 'ai',
    };
  } catch (err) {
    console.warn('[AI SpeakingEval] Fallback cục bộ:', err.message);
    return fallbackEval;
  }
}

/**
 * 3. GIẢI THÍCH CÂU LÀM SAI THEO YÊU CẦU (ON-DEMAND MISTAKE EXPLAINER)
 */
async function explainListeningMistake({
  userId,
  questionText = '',
  studentAnswer = '',
  correctAnswer = '',
  options = [],
  transcript = '',
  staticExplanation = '',
  exerciseType = 'listening_mcq',
}) {
  const pool = getPool();
  const limits = getDailyLimits();
  const usedToday = await getDailyUsageCount(pool, userId, 'mistake_explain');

  const fallback = {
    whyWrongVi:
      staticExplanation && String(staticExplanation).trim().length > 0
        ? String(staticExplanation).trim()
        : `Đáp án đúng là "${correctAnswer}". Hãy đối chiếu lại với câu "${studentAnswer || '(chưa trả lời)'}" bạn đã chọn.`,
    listeningTipVi: 'Nghe lại đúng đoạn chứa từ khóa và chú ý âm nối hoặc từ đồng âm.',
    keyPhraseEn: correctAnswer || '',
    keyPhraseVi: '',
    source: 'fallback',
    quotaExceeded: usedToday >= limits.mistake_explain,
    quota: {
      used: usedToday,
      limit: limits.mistake_explain,
      remaining: Math.max(0, limits.mistake_explain - usedToday),
    },
  };

  if (
    !geminiClient.isGeminiConfigured() ||
    !config.ai?.feedbackEnabled ||
    usedToday >= limits.mistake_explain
  ) {
    return fallback;
  }

  try {
    const prompt = `Bạn là gia sư tiếng Anh giải thích ngắn gọn vì sao sinh viên làm sai câu bài nghe.
Dạng bài: ${exerciseType}
Câu hỏi: "${questionText}"
Sinh viên trả lời: "${studentAnswer || '(bỏ trống)'}"
Đáp án đúng: "${correctAnswer}"
${Array.isArray(options) && options.length ? `Các lựa chọn: ${JSON.stringify(options)}` : ''}
${transcript ? `Đoạn transcript liên quan: "${String(transcript).slice(0, 500)}"` : ''}

Trả về DUY NHẤT JSON hợp lệ:
{
  "whyWrongVi": "giải thích rõ vì sao sai và vì sao đáp án đúng (tiếng Việt, tối đa 35 từ)",
  "listeningTipVi": "1 mẹo nghe cụ thể để lần sau không bị bẫy (tối đa 22 từ)",
  "keyPhraseEn": "cụm từ khóa tiếng Anh cần nghe bắt được",
  "keyPhraseVi": "nghĩa tiếng Việt của cụm từ khóa"
}`;

    const aiJson = await geminiClient.generateStructuredContent({
      prompt,
      temperature: 0.3,
      timeoutMs: 12000,
    });

    const nextUsed = await incrementDailyUsage(pool, userId, 'mistake_explain');
    return {
      whyWrongVi: aiJson.whyWrongVi || fallback.whyWrongVi,
      listeningTipVi: aiJson.listeningTipVi || fallback.listeningTipVi,
      keyPhraseEn: aiJson.keyPhraseEn || correctAnswer,
      keyPhraseVi: aiJson.keyPhraseVi || '',
      source: 'ai',
      quotaExceeded: false,
      quota: {
        used: nextUsed,
        limit: limits.mistake_explain,
        remaining: Math.max(0, limits.mistake_explain - nextUsed),
      },
    };
  } catch (err) {
    console.warn('[AI Explain] Fallback:', err.message);
    return fallback;
  }
}

/**
 * 4. NHẬP VAI TRÒ CHUYỆN VỚI AI (GIỚI HẠN 2 BÀI/NGÀY/SINH VIÊN + TỰ ĐỘNG LÙI VỀ KỊCH BẢN SẴN)
 */
async function roleplayTurn({
  userId,
  exerciseId = null,
  sessionId,
  turnIndex = 0,
  studentMessage = '',
  audioBase64 = null,
  mimeType = 'audio/wav',
  hasVoice = true,
  history = [],
  scriptTurns = [],
  missions = [],
  targetKeywords = [],
  topicTitle = '',
  scenario = '',
  personaName = 'Alex',
}) {
  const pool = getPool();
  const limits = getDailyLimits();
  const maxTurns = limits.maxRoleplayTurns || 5;
  const safeSessionId = sessionId || `rp_${userId}_${Date.now()}`;
  const sttService = require('./stt.service');

  // Kiểm tra phiên hiện có (nếu đang tiếp tục phiên dở trong cùng ngày)
  const existingRes = await pool.query(
    `SELECT * FROM ai_roleplay_sessions WHERE user_id = $1 AND client_session_id = $2 LIMIT 1`,
    [userId, safeSessionId]
  );
  let session = existingRes.rows[0] || null;
  let usedSessionsToday = await getDailyUsageCount(pool, userId, 'roleplay_session');

  const buildQuota = () => ({
    used: usedSessionsToday,
    limit: limits.roleplay_session,
    remaining: Math.max(0, limits.roleplay_session - usedSessionsToday),
    turnsUsed: session ? Number(session.turns_count) || 0 : 0,
    maxTurns,
  });

  // 1. Nếu client gửi audioBase64 -> chạy STT trung thực trước (KHÔNG trừ lượt nếu im lặng / nói tiếng Việt)
  let resolvedMessage = String(studentMessage || '').trim();
  if (!resolvedMessage && audioBase64) {
    if (hasVoice === false || hasVoice === 'false') {
      return {
        sessionId: safeSessionId,
        mode: 'ai',
        rejected: true,
        rejectionReason: 'silence',
        studentTranscript: '',
        feedbackVi: 'Chưa thu được giọng nói từ Micro. Hãy nói to và rõ bằng tiếng Anh nhé (không bị trừ lượt)!',
        score: 0,
        grammarFix: '',
        naturalAlternative: '',
        aiReplyEn: '',
        aiReplyVi: '',
        isConversationDone: false,
        quota: buildQuota(),
      };
    }

    try {
      const sttRes = await sttService.transcribeAudio({
        base64Data: audioBase64,
        mimeType: mimeType || 'audio/wav',
      });
      if (sttRes.isNonEnglish) {
        return {
          sessionId: safeSessionId,
          mode: 'ai',
          rejected: true,
          rejectionReason: 'non_english',
          studentTranscript: sttRes.transcript || '',
          feedbackVi: 'Hệ thống phát hiện bạn đang nói tiếng Việt. Hãy nói lại bằng tiếng Anh nhé (không bị trừ lượt)!',
          score: 0,
          grammarFix: '',
          naturalAlternative: '',
          aiReplyEn: '',
          aiReplyVi: '',
          isConversationDone: false,
          quota: buildQuota(),
        };
      }
      if (sttRes.isUnclear || !sttRes.transcript) {
        return {
          sessionId: safeSessionId,
          mode: 'ai',
          rejected: true,
          rejectionReason: 'unclear',
          studentTranscript: '',
          feedbackVi: 'Chưa nghe rõ câu tiếng Anh của bạn. Hãy nói chậm, rõ hơn và thử lại (không bị trừ lượt)!',
          score: 0,
          grammarFix: '',
          naturalAlternative: '',
          aiReplyEn: '',
          aiReplyVi: '',
          isConversationDone: false,
          quota: buildQuota(),
        };
      }
      resolvedMessage = sttRes.transcript.trim();
    } catch (sttErr) {
      return {
        sessionId: safeSessionId,
        mode: 'ai',
        rejected: true,
        rejectionReason: 'stt_error',
        studentTranscript: '',
        feedbackVi: 'Tạm thời không nhận diện được giọng nói. Vui lòng thử lại (không bị trừ lượt)!',
        score: 0,
        grammarFix: '',
        naturalAlternative: '',
        aiReplyEn: '',
        aiReplyVi: '',
        isConversationDone: false,
        quota: buildQuota(),
      };
    }
  }

  // Kiểm tra trường hợp gửi text rỗng hoặc tiếng Việt có dấu
  if (!resolvedMessage) {
    return {
      sessionId: safeSessionId,
      mode: 'ai',
      rejected: true,
      rejectionReason: 'empty',
      studentTranscript: '',
      feedbackVi: 'Chưa nhận được câu trả lời tiếng Anh. Hãy bấm micro và nói nhé (không bị trừ lượt)!',
      score: 0,
      grammarFix: '',
      naturalAlternative: '',
      aiReplyEn: '',
      aiReplyVi: '',
      isConversationDone: false,
      quota: buildQuota(),
    };
  }
  if (/[àáạảãâầấậẩẫăằắặẳẵèéẹẻẽêềếệểễìíịỉĩòóọỏõôồốộổỗơờớợởỡùúụủũưừứựửữỳýỵỷỹđ]/i.test(resolvedMessage)) {
    return {
      sessionId: safeSessionId,
      mode: 'ai',
      rejected: true,
      rejectionReason: 'non_english',
      studentTranscript: resolvedMessage,
      feedbackVi: 'Hệ thống phát hiện bạn đang nói tiếng Việt. Hãy nói lại bằng tiếng Anh nhé (không bị trừ lượt)!',
      score: 0,
      grammarFix: '',
      naturalAlternative: '',
      aiReplyEn: '',
      aiReplyVi: '',
      isConversationDone: false,
      quota: buildQuota(),
    };
  }

  // 2. Kiểm tra hạn mức phiên AI trước khi gọi Gemini (KHÔNG trừ trước; chỉ trừ sau khi Gemini trả lời thành công)
  if (!geminiClient.isGeminiConfigured() || !config.ai?.feedbackEnabled) {
    return {
      sessionId: safeSessionId,
      mode: 'scripted',
      rejected: true,
      rejectionReason: 'ai_not_configured',
      fallbackNotice: 'Dịch vụ AI hiện đang tạm tắt. Bạn hãy luyện bằng chế độ Nói theo kịch bản nhé!',
      studentTranscript: resolvedMessage,
      score: 0,
      grammarFix: '',
      naturalAlternative: '',
      aiReplyEn: '',
      aiReplyVi: '',
      isConversationDone: false,
      quota: buildQuota(),
    };
  }

  if (!session && usedSessionsToday >= limits.roleplay_session) {
    return {
      sessionId: safeSessionId,
      mode: 'scripted',
      rejected: true,
      rejectionReason: 'daily_quota_exceeded',
      fallbackNotice: `Bạn đã dùng hết ${limits.roleplay_session}/${limits.roleplay_session} phiên AI hôm nay. Hạn mức sẽ mở lại lúc 00:00 ngày mai — bạn vẫn có thể luyện Nói theo kịch bản không giới hạn!`,
      studentTranscript: resolvedMessage,
      score: 0,
      grammarFix: '',
      naturalAlternative: '',
      aiReplyEn: '',
      aiReplyVi: '',
      isConversationDone: false,
      quota: buildQuota(),
    };
  }

  const currentTurnsUsed = session ? Number(session.turns_count) || 0 : 0;
  if (session && currentTurnsUsed >= maxTurns) {
    return {
      sessionId: safeSessionId,
      mode: 'ai',
      rejected: false,
      studentTranscript: resolvedMessage,
      score: 85,
      grammarFix: '',
      naturalAlternative: '',
      feedbackVi: `Bạn đã hoàn thành đủ ${maxTurns}/${maxTurns} lượt của phiên hội thoại AI này!`,
      aiReplyEn: 'Thank you for the great conversation! See you next time!',
      aiReplyVi: 'Cảm ơn bạn vì cuộc trò chuyện tuyệt vời! Hẹn gặp lại lần sau nhé!',
      isConversationDone: true,
      quota: buildQuota(),
    };
  }

  // 3. Gọi Gemini phản hồi tự nhiên + chấm Rubric 3 tiêu chí + theo dõi Nhiệm vụ & Từ khóa Kiến trúc
  try {
    const recentHistory = Array.isArray(history) ? history.slice(-8) : [];
    const nextTurnNumber = currentTurnsUsed + 1;
    const isFinalTurn = nextTurnNumber >= maxTurns;
    const missionList = Array.isArray(missions) ? missions : [];
    const kwList = Array.isArray(targetKeywords)
      ? targetKeywords.map((k) => String(k || '').trim()).filter(Boolean)
      : [];

    // Kiểm tra chính xác từ khóa xuất hiện trong câu nói của sinh viên
    const lowerMsg = resolvedMessage.toLowerCase();
    const detectedKeywords = kwList.filter((kw) =>
      lowerMsg.includes(kw.toLowerCase())
    );

    const prompt = `Bạn là ${personaName}, người đối thoại tiếng Anh chuyên ngành Kiến trúc thân thiện nhưng giữ đúng vai với sinh viên Việt Nam (trình độ A1-B1).
Chủ đề bài học: "${topicTitle || 'Giao tiếp tiếng Anh chuyên ngành Kiến trúc'}"
${scenario ? `Bối cảnh nhập vai: "${scenario}"` : ''}
${missionList.length ? `Danh sách Nhiệm vụ sinh viên cần hoàn thành (missions): ${JSON.stringify(missionList)}` : ''}
${kwList.length ? `Từ khóa kiến trúc mục tiêu: ${kwList.join(', ')}` : ''}
Lịch sử hội thoại gần nhất: ${JSON.stringify(recentHistory)}
Câu tiếng Anh sinh viên vừa nói ở lượt ${nextTurnNumber}/${maxTurns}: "${resolvedMessage}"
${isFinalTurn ? 'Đây là LƯỢT CUỐI CÙNG: hãy phản hồi ngắn và nói lời chào kết thúc tự nhiên đúng vai.' : `Còn ${maxTurns - nextTurnNumber} lượt nữa: hãy phản hồi trực tiếp ý sinh viên vừa nói rồi đặt 1 câu hỏi ngắn tự nhiên để dẫn dắt sinh viên hoàn thành các nhiệm vụ chưa xong.`}

QUY TẮC CHỐNG LẠC ĐỀ & CHẤM ĐIỂM RUBRIC (0-100):
- Nếu sinh viên nói LẠC ĐỀ (không liên quan bối cảnh/kiến trúc, ví dụ hỏi ăn cơm chưa, thời tiết vu vơ): đặt "offTopic": true, chấm "task" dưới 40, KHÔNG đánh dấu hoàn thành nhiệm vụ nào, và trong "aiReplyEn" hãy giữ đúng vai lịch sự kéo sinh viên quay lại chủ đề bài học!
- Nếu sinh viên trả lời đúng ý & hợp ngữ cảnh: đánh giá công tâm 3 tiêu chí:
  + task (0-100): mức độ đúng bối cảnh và đóng góp vào nhiệm vụ giao tiếp.
  + vocab (0-100): mức độ sử dụng từ vựng phù hợp/chuyên ngành.
  + grammar (0-100): độ chính xác ngữ pháp & tự nhiên.
- "completedMissionIds": mảng các id nhiệm vụ (ví dụ ["m1"]) mà câu nói NÀY (hoặc cả hội thoại tính tới lúc này) đã hoàn thành rõ ràng.

Trả về DUY NHẤT JSON hợp lệ:
{
  "offTopic": <true hoặc false>,
  "rubric": {
    "task": <số nguyên 0-100>,
    "vocab": <số nguyên 0-100>,
    "grammar": <số nguyên 0-100>
  },
  "completedMissionIds": ["m1"],
  "grammarFix": "sửa lỗi ngữ pháp ngắn nếu có, nếu đã đúng thì để chuỗi rỗng",
  "naturalAlternative": "1 cách nói tiếng Anh tự nhiên & chuyên nghiệp hơn cho ý của sinh viên",
  "feedbackVi": "nhận xét + góp ý ngắn gọn bằng tiếng Việt (tối đa 24 từ)",
  "aiReplyEn": "câu đáp lại bằng tiếng Anh của ${personaName} (1-2 câu ngắn, rõ ràng)",
  "aiReplyVi": "dịch tiếng Việt tự nhiên của aiReplyEn"
}`;

    const aiJson = await geminiClient.generateStructuredContent({
      prompt,
      temperature: 0.5,
      timeoutMs: 12000,
    });

    // CHỈ sau khi Gemini trả lời thành công mới lưu phiên & trừ lượt (đảm bảo quy tắc 2 & 5)
    if (!session) {
      const insRes = await pool.query(
        `INSERT INTO ai_roleplay_sessions (user_id, exercise_id, client_session_id, usage_date, mode, turns_count)
         VALUES ($1, $2, $3, CURRENT_DATE, 'ai', 1)
         RETURNING *`,
        [userId, exerciseId || null, safeSessionId]
      );
      session = insRes.rows[0];
      usedSessionsToday = await incrementDailyUsage(pool, userId, 'roleplay_session');
    } else {
      const updRes = await pool.query(
        `UPDATE ai_roleplay_sessions SET turns_count = turns_count + 1, updated_at = NOW() WHERE id = $1 RETURNING *`,
        [session.id]
      );
      session = updRes.rows[0] || { ...session, turns_count: nextTurnNumber };
    }

    const updatedTurns = Number(session.turns_count) || nextTurnNumber;
    const offTopic = aiJson.offTopic === true;
    const rawRubric = aiJson.rubric && typeof aiJson.rubric === 'object' ? aiJson.rubric : {};
    const taskScore = Math.max(
      0,
      Math.min(100, Math.round(Number(rawRubric.task ?? aiJson.score) || (offTopic ? 30 : 75)))
    );
    const vocabScore = Math.max(
      0,
      Math.min(100, Math.round(Number(rawRubric.vocab ?? aiJson.score) || 72))
    );
    const grammarScore = Math.max(
      0,
      Math.min(100, Math.round(Number(rawRubric.grammar ?? aiJson.score) || 75))
    );
    const overallScore = Math.round(
      taskScore * 0.4 + vocabScore * 0.3 + grammarScore * 0.3
    );
    const completedMissionIds = Array.isArray(aiJson.completedMissionIds) && !offTopic
      ? aiJson.completedMissionIds.map((x) => String(x || '').trim()).filter(Boolean)
      : [];

    return {
      sessionId: safeSessionId,
      mode: 'ai',
      rejected: false,
      offTopic,
      fallbackReason: null,
      fallbackNotice: null,
      studentTranscript: resolvedMessage,
      score: overallScore,
      rubric: {
        task: taskScore,
        vocab: vocabScore,
        grammar: grammarScore,
      },
      completedMissionIds,
      usedKeywords: detectedKeywords,
      grammarFix: aiJson.grammarFix || '',
      naturalAlternative: aiJson.naturalAlternative || '',
      feedbackVi: aiJson.feedbackVi || (offTopic
        ? 'Bạn hơi lạc đề rồi! Hãy bám sát bối cảnh bài học và các nhiệm vụ nhé.'
        : 'Phản hồi tự nhiên lắm!'),
      aiReplyEn: aiJson.aiReplyEn || 'That sounds interesting! Could you tell me more about the design?',
      aiReplyVi: aiJson.aiReplyVi || 'Nghe thú vị đấy! Bạn có thể chia sẻ thêm về thiết kế không?',
      isConversationDone: updatedTurns >= maxTurns,
      quota: {
        used: usedSessionsToday,
        limit: limits.roleplay_session,
        remaining: Math.max(0, limits.roleplay_session - usedSessionsToday),
        turnsUsed: updatedTurns,
        maxTurns,
      },
    };
  } catch (err) {
    console.warn('[AI Roleplay] Gemini lỗi/quá tải (KHÔNG trừ lượt):', err.message);
    return {
      sessionId: safeSessionId,
      mode: 'ai',
      rejected: true,
      rejectionReason: err.code === 'AI_RATE_LIMIT' ? 'ai_rate_limit' : 'ai_error',
      fallbackNotice:
        err.code === 'AI_RATE_LIMIT'
          ? 'AI đang tạm quá tải. Lượt này KHÔNG bị trừ — bạn có thể thử lại hoặc chuyển sang Nói theo kịch bản!'
          : 'Không thể kết nối AI lúc này. Lượt này KHÔNG bị trừ — vui lòng thử lại sau giây lát!',
      studentTranscript: resolvedMessage,
      score: 0,
      grammarFix: '',
      naturalAlternative: '',
      aiReplyEn: '',
      aiReplyVi: '',
      isConversationDone: false,
      quota: buildQuota(),
    };
  }
}

/**
 * 5. GỢI Ý 2 CÁCH TRẢ LỜI KHI BÍ Ý TRONG NHẬP VAI
 */
async function roleplayHint({
  userId,
  topicTitle = '',
  aiLastMessage = '',
  expectedSample = '',
}) {
  const pool = getPool();
  const limits = getDailyLimits();
  const usedToday = await getDailyUsageCount(pool, userId, 'roleplay_hint');

  const fallback = {
    simpleEn: expectedSample || 'Sure, that sounds great to me!',
    simpleVi: 'Câu gợi ý mẫu đơn giản theo kịch bản.',
    naturalEn: expectedSample || 'I would love to! Could you tell me a bit more?',
    naturalVi: 'Cách nói tự nhiên mở rộng hội thoại.',
    source: 'fallback',
    quota: {
      used: usedToday,
      limit: limits.roleplay_hint,
      remaining: Math.max(0, limits.roleplay_hint - usedToday),
    },
  };

  if (
    !geminiClient.isGeminiConfigured() ||
    !config.ai?.feedbackEnabled ||
    usedToday >= limits.roleplay_hint
  ) {
    return fallback;
  }

  try {
    const prompt = `Sinh viên Việt Nam đang nhập vai tiếng Anh chủ đề "${topicTitle}" và bị bí ý.
Người đối thoại vừa nói: "${aiLastMessage}"
Hãy gợi ý 2 cách trả lời ngắn gọn: 1 câu đơn giản (A1-A2) và 1 câu tự nhiên hơn (B1).
Trả về DUY NHẤT JSON:
{
  "simpleEn": "câu tiếng Anh đơn giản",
  "simpleVi": "nghĩa tiếng Việt",
  "naturalEn": "câu tiếng Anh tự nhiên hơn",
  "naturalVi": "nghĩa tiếng Việt"
}`;

    const aiJson = await geminiClient.generateStructuredContent({
      prompt,
      temperature: 0.5,
      timeoutMs: 10000,
    });
    const nextUsed = await incrementDailyUsage(pool, userId, 'roleplay_hint');
    return {
      simpleEn: aiJson.simpleEn || fallback.simpleEn,
      simpleVi: aiJson.simpleVi || fallback.simpleVi,
      naturalEn: aiJson.naturalEn || fallback.naturalEn,
      naturalVi: aiJson.naturalVi || fallback.naturalVi,
      source: 'ai',
      quota: {
        used: nextUsed,
        limit: limits.roleplay_hint,
        remaining: Math.max(0, limits.roleplay_hint - nextUsed),
      },
    };
  } catch (err) {
    console.warn('[AI Hint] Fallback:', err.message);
    return fallback;
  }
}

// ============================================================
// Admin AI Status & Settings Helpers
// ============================================================
const aiFeaturesState = {
  vocabLookup: true,
  speakingEvaluation: true,
  mistakeExplanation: true,
  roleplayChat: true,
  exerciseGeneration: true,
};

async function getAiStatus() {
  const ping = await geminiClient.pingGemini();
  return {
    ...ping,
    gemini: {
      connected: Boolean(ping.connected),
      isConfigured: Boolean(ping.configured),
      configured: Boolean(ping.configured),
      model: ping.model || config.ai?.geminiModel || 'gemini-2.5-flash',
      latencyMs: ping.latencyMs || null,
      message: ping.message || '',
    },
    features: { ...aiFeaturesState },
    feedbackEnabled: Boolean(config.ai?.feedbackEnabled),
    dailyLimits: config.ai?.dailyLimits || {},
  };
}

function updateAiSettings({ features, feedbackEnabled }) {
  if (features && typeof features === 'object') {
    Object.assign(aiFeaturesState, features);
  }
  if (typeof feedbackEnabled === 'boolean') {
    config.ai.feedbackEnabled = feedbackEnabled;
  }
  return {
    features: { ...aiFeaturesState },
    feedbackEnabled: Boolean(config.ai.feedbackEnabled),
    dailyLimits: config.ai?.dailyLimits || {},
  };
}

async function getSystemContentForAi() {
  const [topics, exercises] = await Promise.all([
    repositories.topics.listPublished(),
    repositories.exercises.listPublished(),
  ]);
  return { topics, exercises };
}

async function generateExerciseDraft() {
  throw new AppError('Tính năng tạo bản nháp Admin đang bảo trì', 501, 'NOT_IMPLEMENTED');
}

async function extractLessonVocabulary() {
  throw new AppError('Tính năng trích xuất từ vựng Admin đang bảo trì', 501, 'NOT_IMPLEMENTED');
}

async function saveDraftAsExercise() {
  throw new AppError('Tính năng lưu bản nháp Admin đang bảo trì', 501, 'NOT_IMPLEMENTED');
}

module.exports = {
  getUserDailyQuota,
  lookupArchitectureTerm,
  evaluateSpeaking,
  explainListeningMistake,
  roleplayTurn,
  roleplayHint,
  getAiStatus,
  updateAiSettings,
  getSystemContentForAi,
  generateExerciseDraft,
  extractLessonVocabulary,
  saveDraftAsExercise,
};
