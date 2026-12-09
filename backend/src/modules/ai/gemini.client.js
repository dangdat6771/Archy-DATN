const { GoogleGenerativeAI } = require('@google/generative-ai');
const { config } = require('../../config');
const { AppError } = require('../../middleware/error');

let genAiInstance = null;

/**
 * Get or initialize GoogleGenerativeAI instance
 */
function getGenAiInstance() {
  const apiKey = config.ai.geminiApiKey;
  if (!apiKey || apiKey.trim() === '') {
    return null;
  }
  if (!genAiInstance) {
    genAiInstance = new GoogleGenerativeAI(apiKey.trim());
  }
  return genAiInstance;
}

/**
 * Check if Gemini is configured with an API Key
 */
function isGeminiConfigured() {
  const apiKey = config.ai.geminiApiKey;
  return Boolean(apiKey && apiKey.trim().length > 10);
}

/**
 * Safely parse JSON from LLM output, extracting from markdown code block if present
 */
function parseJsonOutput(rawText) {
  if (!rawText || typeof rawText !== 'string') {
    throw new Error('Đầu ra từ AI rỗng hoặc không hợp lệ');
  }

  let cleaned = rawText.trim();
  // Strip ```json ... ``` or ``` ... ```
  if (cleaned.startsWith('```')) {
    cleaned = cleaned.replace(/^```(?:json)?\s*\n?/, '').replace(/\n?```\s*$/, '');
  }
  cleaned = cleaned.trim();

  try {
    return JSON.parse(cleaned);
  } catch (err) {
    // Attempt to extract the first outer JSON object {...} or array [...]
    const firstBrace = cleaned.indexOf('{');
    const lastBrace = cleaned.lastIndexOf('}');
    if (firstBrace !== -1 && lastBrace !== -1 && lastBrace > firstBrace) {
      const extracted = cleaned.substring(firstBrace, lastBrace + 1);
      return JSON.parse(extracted);
    }
    throw new Error(`AI trả về định dạng không phải JSON: ${err.message}. Nội dung thô: ${rawText.slice(0, 150)}...`);
  }
}

const CANDIDATE_MODELS = [
  config.ai.geminiModel,
  'gemini-2.5-flash',
  'gemini-flash-latest',
  'gemini-2.5-flash-lite',
  'gemini-1.5-flash',
].filter(Boolean);

/**
 * Ping / Healthcheck Gemini service with smart candidate model discovery
 */
async function pingGemini() {
  if (!isGeminiConfigured()) {
    return {
      connected: false,
      configured: false,
      model: config.ai.geminiModel,
      latencyMs: null,
      message: 'Chưa cấu hình GEMINI_API_KEY trong biến môi trường backend/.env',
    };
  }

  const genAI = getGenAiInstance();
  let lastError = null;

  for (const candidate of CANDIDATE_MODELS) {
    const startTime = Date.now();
    try {
      const model = genAI.getGenerativeModel({ model: candidate });
      const result = await Promise.race([
        model.generateContent('ping: respond with OK'),
        new Promise((_, reject) => setTimeout(() => reject(new Error('Timeout kết nối Gemini (vượt quá 8s)')), 8000)),
      ]);

      const latencyMs = Date.now() - startTime;
      const responseText = result.response.text();

      // If active candidate differs, update active config in-memory
      config.ai.geminiModel = candidate;

      return {
        connected: true,
        configured: true,
        model: candidate,
        latencyMs,
        message: 'Kết nối Google Gemini AI thành công',
        probeResponse: responseText.trim(),
      };
    } catch (err) {
      lastError = err;
      // If 404 model not found, try next candidate
      if (err.message && (err.message.includes('404') || err.message.includes('not found'))) {
        continue;
      }
      break;
    }
  }

  return {
    connected: false,
    configured: true,
    model: config.ai.geminiModel,
    latencyMs: null,
    message: `Lỗi kết nối Gemini: ${lastError ? lastError.message : 'Không xác định'}`,
  };
}

/**
 * Generate structured content using Gemini with automatic model discovery
 */
async function generateStructuredContent({ prompt, parts = [], temperature = 0.4, timeoutMs = 20000 }) {
  if (!isGeminiConfigured()) {
    throw new AppError(
      'Tính năng AI chưa sẵn sàng vì chưa cấu hình GEMINI_API_KEY ở backend',
      503,
      'AI_NOT_CONFIGURED'
    );
  }

  const genAI = getGenAiInstance();
  const modelsToTry = [
    config.ai.geminiModel,
    'gemini-2.5-flash',
    'gemini-2.5-flash-lite',
    'gemini-flash-latest',
  ].filter((v, i, a) => Boolean(v) && a.indexOf(v) === i);
  let lastErr = null;

  for (const modelName of modelsToTry) {
    try {
      const model = genAI.getGenerativeModel({
        model: modelName,
        generationConfig: {
          temperature,
          responseMimeType: 'application/json',
        },
      });

      const contents = parts.length > 0 ? [...parts, prompt] : prompt;

      const result = await Promise.race([
        model.generateContent(contents),
        new Promise((_, reject) =>
          setTimeout(() => reject(new Error(`AI phản hồi quá thời gian quy định (${timeoutMs / 1000}s)`)), timeoutMs)
        ),
      ]);

      const responseText = result.response.text();
      return parseJsonOutput(responseText);
    } catch (err) {
      lastErr = err;
      const msg = String(err.message || '');
      if (
        msg.includes('404') ||
        msg.includes('not found') ||
        msg.includes('503') ||
        msg.includes('Service Unavailable') ||
        msg.includes('overloaded')
      ) {
        continue;
      }
      break;
    }
  }

  const err = lastErr || new Error('Không thể kết nối với mô hình AI');
  if (err.message && err.message.includes('API_KEY_INVALID')) {
    throw new AppError('GEMINI_API_KEY không hợp lệ hoặc đã bị thu hồi', 401, 'INVALID_API_KEY');
  }
  if (err.message && (err.message.includes('RESOURCE_EXHAUSTED') || err.message.includes('quota'))) {
    throw new AppError('Đã vượt quá hạn mức miễn phí của Gemini (Rate Limit). Vui lòng thử lại sau giây lát', 429, 'AI_RATE_LIMIT');
  }
  throw new AppError(`Lỗi xử lý AI: ${err.message}`, 502, 'AI_SERVICE_ERROR');
}

module.exports = {
  getGenAiInstance,
  isGeminiConfigured,
  pingGemini,
  generateStructuredContent,
  parseJsonOutput,
};
