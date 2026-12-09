const { config } = require('../../config');
const { getGenAiInstance, isGeminiConfigured } = require('./gemini.client');
const { AppError } = require('../../middleware/error');

/**
 * Perform Speech-to-Text on audio buffer or base64 string
 * Supports 'gemini' (Multimodal Audio) and 'mock'
 */
async function transcribeAudio({ audioBuffer, mimeType = 'audio/webm', base64Data = null, referenceText = '' }) {
  const provider = config.ai.sttProvider || 'gemini';

  // 1. Fallback to mock if configured or in test mode without API key
  if (provider === 'mock' || (!isGeminiConfigured() && config.isTest)) {
    return {
      provider: 'mock',
      transcript: referenceText ? referenceText.trim() : 'I am an architecture student.',
      confidence: 0.95,
      isMock: true,
      durationSec: 3.5,
    };
  }

  // 2. Real Gemini Audio Multimodal STT
  if (provider === 'gemini') {
    if (!isGeminiConfigured()) {
      throw new AppError(
        'Dịch vụ STT (Gemini Audio) chưa khả dụng vì chưa cấu hình GEMINI_API_KEY ở backend',
        503,
        'STT_NOT_CONFIGURED'
      );
    }

    let b64 = base64Data;
    if (!b64 && audioBuffer) {
      b64 = audioBuffer.toString('base64');
    }

    if (!b64) {
      throw new AppError('Không có dữ liệu âm thanh để nhận dạng (audio rỗng)', 400, 'AUDIO_EMPTY');
    }

    try {
      const genAI = getGenAiInstance();
      const candidateModels = [
        config.ai.geminiModel,
        'gemini-2.5-flash',
        'gemini-flash-latest',
        'gemini-2.0-flash',
      ].filter(Boolean);

      const audioPart = {
        inlineData: {
          data: b64,
          mimeType: mimeType || 'audio/wav',
        },
      };

      // TUYỆT ĐỐI KHÔNG truyền referenceText vào prompt STT để tránh Gemini ảo giác/điền sẵn câu mẫu
      const prompt = `
Listen carefully to the audio recording and transcribe LITERALLY what the speaker actually said.

STRICT RULES:
1. Transcribe the exact words spoken in the EXACT language actually spoken in the audio.
2. NEVER translate Vietnamese (or any other language) into English.
3. NEVER guess, invent, or autocomplete words that were not clearly spoken.
4. If the speaker speaks Vietnamese or any language other than English, prefix your output with "[NON_ENGLISH] " followed by what they actually said.
5. If the audio is silent, only background noise, unintelligible mumbling, or random non-speech sounds, return ONLY: "[UNCLEAR]"
6. Return plain text only — no timestamps, no quotes, no commentary.
`.trim();

      let result = null;
      let lastModelErr = null;
      for (const modelName of candidateModels) {
        try {
          const model = genAI.getGenerativeModel({ model: modelName });
          result = await Promise.race([
            model.generateContent([audioPart, prompt]),
            new Promise((_, reject) =>
              setTimeout(() => reject(new Error('Timeout nhận dạng giọng nói STT (vượt quá 15s)')), 15000)
            ),
          ]);
          break;
        } catch (mErr) {
          lastModelErr = mErr;
          if (mErr.message && (mErr.message.includes('404') || mErr.message.includes('not found'))) {
            continue;
          }
          break;
        }
      }

      if (!result) {
        throw lastModelErr || new Error('Không thể gọi mô hình Gemini STT');
      }

      const rawText = result.response.text().trim().replace(/^["']|["']$/g, '');
      const hasNonEnglishTag = /^\[NON_ENGLISH\]/i.test(rawText);
      const cleanedTranscript = rawText.replace(/^\[NON_ENGLISH\]\s*/i, '').trim();
      const hasVietnameseChars = /[àáạảãâầấậẩẫăằắặẳẵèéẹẻẽêềếệểễìíịỉĩòóọỏõôồốộổỗơờớợởỡùúụủũưừứựửữỳýỵỷỹđ]/i.test(
        cleanedTranscript
      );
      const isNonEnglish = hasNonEnglishTag || hasVietnameseChars;
      const isUnclear =
        rawText.toUpperCase().includes('[UNCLEAR]') ||
        cleanedTranscript.length === 0;

      return {
        provider: 'gemini',
        transcript: isUnclear ? '' : cleanedTranscript,
        confidence: isUnclear ? 0.1 : isNonEnglish ? 0.2 : 0.92,
        isUnclear,
        isNonEnglish,
        isMock: false,
      };
    } catch (err) {
      throw new AppError(`Lỗi nhận dạng âm thanh STT: ${err.message}`, 502, 'STT_SERVICE_ERROR');
    }
  }

  throw new AppError(`Nhà cung cấp STT '${provider}' không được hỗ trợ`, 400, 'UNSUPPORTED_STT_PROVIDER');
}

module.exports = {
  transcribeAudio,
};
