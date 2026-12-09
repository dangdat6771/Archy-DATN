const { connectDB } = require('../database/connection');
const { postgresAdapter } = require('../database/postgres.adapter');
const { setRepositoryAdapter } = require('../database/repositories');
const attemptService = require('../modules/attempts/attempt.service');
const r2Service = require('../modules/uploads/r2.service');

async function main() {
  console.log('--- Bắt đầu kiểm chứng lưu file ghi âm sinh viên lên R2 ---');
  
  // 1. Kết nối DB
  const pool = await connectDB();
  setRepositoryAdapter(postgresAdapter);

  // 2. Đảm bảo cột audio_url tồn tại trong bảng attempts
  await pool.query(`
    ALTER TABLE attempts ADD COLUMN IF NOT EXISTS audio_url VARCHAR(500);
  `);
  console.log('1. Đã đảm bảo cột audio_url trong bảng attempts tồn tại.');

  // 3. Kiểm tra cấu hình R2
  const r2Ok = r2Service.isR2Configured();
  console.log('2. Trạng thái Cloudflare R2 configured:', r2Ok);
  if (!r2Ok) {
    console.error('R2 chưa cấu hình!');
    process.exit(1);
  }

  // 4. Tìm 1 bài tập speaking_shadowing và 1 user sinh viên để test
  const exRes = await pool.query(`SELECT id, topic_id FROM exercises WHERE type = 'speaking_shadowing' LIMIT 1`);
  if (!exRes.rows.length) {
    console.error('Không tìm thấy bài tập speaking_shadowing!');
    process.exit(1);
  }
  const exercise = exRes.rows[0];

  const userRes = await pool.query(`SELECT id FROM users LIMIT 1`);
  const userId = userRes.rows[0]?.id;

  // 5. Tạo một buffer audio ngắn WAV để test
  const sampleRate = 8000;
  const numChannels = 1;
  const bitsPerSample = 16;
  const dataSize = 4000;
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
  const testBuffer = Buffer.concat([wavHeader, audioData]);

  const submissionId = `test_sub_${Date.now()}`;
  console.log('3. Đang gọi submitSpeaking với audioBuffer...');

  const result = await attemptService.submitSpeaking({
    userId,
    exerciseId: exercise.id,
    submissionId,
    transcript: 'Welcome to Da Nang, the city of famous bridges in Vietnam.',
    targetSentence: 'Welcome to Da Nang, the city of famous bridges in Vietnam.',
    sentenceIndex: 1,
    durationSec: 5,
    audioBuffer: testBuffer,
    mimeType: 'audio/wav',
  });

  console.log('4. Kết quả submitSpeaking:');
  console.log(' - Attempt ID:', result.attempt.id);
  console.log(' - Audio URL:', result.attempt.audioUrl);
  console.log(' - Speaking result audioUrl:', result.attempt.speaking?.audioUrl);
  console.log(' - Speaking result r2Key:', result.attempt.speaking?.r2Key);
  console.log(' - AI Feedback:', result.aiEvaluation.feedback);

  if (!result.attempt.audioUrl || !result.attempt.speaking?.r2Key) {
    throw new Error('Chưa lưu được audioUrl vào attempt!');
  }

  // 6. Đọc lại từ R2 qua getObjectFromR2
  console.log('5. Đang đọc lại object từ R2 key:', result.attempt.speaking.r2Key);
  const r2Obj = await r2Service.getObjectFromR2(result.attempt.speaking.r2Key);
  console.log(' - R2 ContentType:', r2Obj.ContentType);
  console.log(' - R2 ContentLength:', r2Obj.ContentLength);

  // 7. Truy vấn lại DB để kiểm tra cột audio_url
  const dbCheck = await pool.query('SELECT id, audio_url FROM attempts WHERE id = $1', [result.attempt.id]);
  console.log('6. Kiểm tra DB PostgreSQL:', dbCheck.rows[0]);

  console.log('\n>>> TẤT CẢ KIỂM CHỨNG THÀNH CÔNG! File ghi âm đã được lưu an toàn tại Cloudflare R2! <<<');
  process.exit(0);
}

main().catch((err) => {
  console.error('Lỗi kiểm chứng:', err);
  process.exit(1);
});
