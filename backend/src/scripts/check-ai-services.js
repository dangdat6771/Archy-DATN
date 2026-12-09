const path = require('path');
const dotenv = require('dotenv');

// Load environment variables from backend/.env
dotenv.config({ path: path.resolve(__dirname, '../../.env') });

const { config } = require('../config');
const { pingGemini, generateStructuredContent, isGeminiConfigured } = require('../modules/ai/gemini.client');
const { transcribeAudio } = require('../modules/ai/stt.service');

async function checkAllServices() {
  console.log('================================================================');
  console.log('  ARCHY SYSTEM DIAGNOSTIC — AI & EXTERNAL SERVICES CHECK');
  console.log('================================================================\n');

  // 1. Kiểm tra cấu hình Gemini API Key
  const rawKey = process.env.GEMINI_API_KEY || '';
  const keyConfigured = rawKey.trim().length > 10;
  const maskedKey = keyConfigured
    ? `${rawKey.substring(0, 7)}...${rawKey.substring(rawKey.length - 4)} (Độ dài: ${rawKey.length} ký tự)`
    : '[CHƯA CẤU HÌNH]';

  console.log('1. CẤU HÌNH BIẾN MÔI TRƯỜNG (.env):');
  console.log(`   - GEMINI_API_KEY:       ${maskedKey}`);
  console.log(`   - GEMINI_MODEL:         ${process.env.GEMINI_MODEL || config.ai.geminiModel}`);
  console.log(`   - STT_PROVIDER:         ${process.env.STT_PROVIDER || config.ai.sttProvider}`);
  console.log(`   - AI_FEEDBACK_ENABLED:  ${process.env.AI_FEEDBACK_ENABLED || 'true'}`);

  // 2. Kiểm tra Kết nối Trực tiếp Google Gemini API
  console.log('\n2. KIỂM TRA DỊCH VỤ GOOGLE GEMINI (LLM):');
  if (!keyConfigured) {
    console.log('   ❌ Thất bại: Chưa tìm thấy GEMINI_API_KEY hợp lệ trong backend/.env');
  } else {
    try {
      console.log('   🔄 Đang gửi yêu cầu ping đến Google AI Studio...');
      const pingRes = await pingGemini();
      if (pingRes.connected) {
        console.log(`   ✅ KẾT NỐI GEMINI THÀNH CÔNG!`);
        console.log(`      - Model:      ${pingRes.model}`);
        console.log(`      - Độ trễ:     ${pingRes.latencyMs} ms`);
        console.log(`      - Phản hồi:   "${pingRes.probeResponse}"`);
      } else {
        console.log(`   ❌ Lỗi kết nối Gemini: ${pingRes.message}`);
      }
    } catch (err) {
      console.log(`   ❌ Lỗi ngoại lệ khi gọi Gemini: ${err.message}`);
    }
  }

  // 3. Kiểm tra khả năng sinh JSON Schema sư phạm theo AI_SPEC.md
  console.log('\n3. KIỂM CHỨNG TÍNH NĂNG SINH HỌC LIỆU KIẾN TRÚC (AI_SPEC §3.5):');
  if (keyConfigured) {
    try {
      console.log('   🔄 Đang thử nghiệm yêu cầu AI sinh 1 câu hỏi trắc nghiệm kiến trúc...');
      const testPrompt = `
Bạn là trợ lý AI chuyên môn tiếng Anh kiến trúc cho Archy.
Hãy tạo 1 câu hỏi trắc nghiệm (MCQ) ngắn về từ vựng "blueprint" trình độ A1.
Trả về JSON đúng format:
{
  "question": "Câu hỏi",
  "options": ["A...", "B...", "C...", "D..."],
  "answer": "A...",
  "explanation": "Giải thích tiếng Việt ngắn"
}
      `.trim();

      const aiResult = await generateStructuredContent({ prompt: testPrompt, temperature: 0.3, timeoutMs: 15000 });
      console.log(`   ✅ AI SINH JSON THÀNH CÔNG!`);
      console.log(`      - Câu hỏi:    ${aiResult.question}`);
      console.log(`      - Đáp án:     ${aiResult.answer}`);
      console.log(`      - Giải thích: ${aiResult.explanation}`);
    } catch (err) {
      console.log(`   ❌ Lỗi sinh JSON: ${err.message}`);
    }
  } else {
    console.log('   ⚠️ Bỏ qua do chưa có API key.');
  }

  // 4. Ki?m tra Cloudflare R2 Storage
  console.log('\n5. KIỂM TRA LƯU TRỮ MEDIA (CLOUDFLARE R2):');
  const r2Configured = Boolean(
    process.env.R2_ACCOUNT_ID &&
    process.env.R2_ACCESS_KEY_ID &&
    process.env.R2_SECRET_ACCESS_KEY &&
    process.env.R2_BUCKET_NAME
  );
  if (r2Configured) {
    console.log(`   ✅ Đã cấu hình Cloudflare R2:`);
    console.log(`      - Bucket:     ${process.env.R2_BUCKET_NAME}`);
    console.log(`      - Account ID: ${process.env.R2_ACCOUNT_ID.substring(0, 6)}...`);
    console.log(`      - Public URL: ${process.env.R2_PUBLIC_URL || '[Chưa thiết lập domain công khai]'}`);
  } else {
    console.log('   ℹ️  Cloudflare R2 chưa điền đủ thông số (hệ thống sẽ dùng local storage fallback khi demo).');
  }

  console.log('\n================================================================');
  console.log('  CHẨN ĐOÁN HOÀN TẤT');
  console.log('================================================================');

}

checkAllServices().catch((err) => {
  console.error('Lỗi chạy script kiểm tra:', err);
  process.exit(1);
});
