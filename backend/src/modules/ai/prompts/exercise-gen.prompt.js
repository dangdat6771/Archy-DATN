/**
 * Prompt Template for Admin Exercise Draft Generation
 * Conforms to AI_SPEC.md §3.5
 * Generates exercises based on any topic or existing lesson in the system
 */

function buildExerciseGenPrompt({
  topicTitle,
  topicLevel = 'A1',
  exerciseType,
  count = 3,
  extraNote = '',
  sourceLessonTitle = '',
  sourceLessonTranscript = '',
}) {
  const sourceContext = sourceLessonTranscript
    ? `
--- BÀI HỌC NGUỒN TRONG HỆ THỐNG ---
- Tên bài học gốc: "${sourceLessonTitle || 'Bài học hiện có'}"
- Transcript bài học gốc:
"${sourceLessonTranscript}"
- LƯU Ý: Hãy biên soạn câu hỏi, từ vựng và bài tập DỰA TRỰC TIẾP trên nội dung transcript bài học nguồn này để đảm bảo tính liên kết chặt chẽ.
`
    : `
--- CHỦ ĐỀ HỌC TẬP TRONG HỆ THỐNG ---
- Chủ đề: "${topicTitle}"
- Trình độ CEFR: ${topicLevel}
- Hãy tạo bài học mới hoàn chỉnh bám sát chủ đề "${topicTitle}" ở trình độ ${topicLevel}.
`;

  return `
Bạn là trợ lý AI sư phạm biên soạn bài học tiếng Anh cho hệ thống Archy.
Nhiệm vụ của bạn là hỗ trợ Quản trị viên biên soạn nội dung bài tập bản nháp bám sát chủ đề và bài học có trong hệ thống.

${sourceContext}

--- YÊU CẦU BIÊN SOẠN ---
- Loại bài tập cần tạo: "${exerciseType}"
- Số lượng câu hỏi / lượt thoại: ${count}
- Ghi chú bổ sung của Quản trị viên: "${extraNote || 'Không có'}"

--- QUY TẮC SOẠN NỘI DUNG (TUÂN THỦ AI_SPEC.md) ---
1. Nội dung phải phù hợp tự nhiên với chủ đề "${topicTitle}" và đối tượng người học ở trình độ ${topicLevel}.
2. Tùy thuộc vào loại bài tập:
   - "listening_mcq" (Trắc nghiệm): Cung cấp transcript bài nghe (lấy từ bài học gốc nếu có), câu hỏi, 4 phương án lựa chọn (A, B, C, D), đáp án đúng và lời giải thích tiếng Việt.
   - "listening_fill_blank" (Điền từ): Cung cấp transcript có các vị trí điền từ đánh dấu [blank] hoặc ___, đáp án đúng và các biến thể hợp lệ (acceptedVariants), giải thích tiếng Việt.
   - "listening_image_choice" (Nghe chọn hình): Cung cấp câu chỉ đường hoặc câu mô tả hình ảnh tiếng Anh (prompt), bản dịch tiếng Việt (promptVi), 4 phương án hình ảnh (A, B, C, D) kèm mô tả hình và link ảnh minh họa, đáp án hình đúng và lời giải thích tiếng Việt.
   - "speaking_shadowing" (Luyện nhắc lại): Cung cấp các câu mẫu tiếng Anh ngắn gọn từ bài học, kèm phiên âm IPA, nghĩa tiếng Việt và lời khuyên ngữ điệu.
   - "speaking_guided" (Nói theo gợi ý): Cung cấp câu hỏi tình huống, cấu trúc/từ khóa gợi ý tiếng Anh, câu trả lời mẫu hoàn chỉnh.
   - "speaking_roleplay" (Hội thoại nhập vai): Kịch bản tình huống phù hợp với chủ đề, 2 vai (Role A và Role B), các lượt thoại tự nhiên, có bản dịch tiếng Việt.
   - "speaking_situational" (Nói theo tình huống): Đề bài tình huống (3-5 câu), danh sách từ khóa bắt buộc, câu trả lời mẫu.
3. Mọi bài tập phải có bản dịch nghĩa và giải thích ngắn gọn bằng tiếng Việt.
4. Trả về đúng định dạng JSON theo schema bên dưới, KHÔNG kèm văn bản thừa bên ngoài.

--- SCHEMA ĐẦU RA (JSON) ---
{
  "title": "Tên bài học tiếng Anh ngắn gọn",
  "titleVi": "Tên bài học tiếng Việt",
  "cefrLevel": "${topicLevel}",
  "type": "${exerciseType}",
  "instructions": "Hướng dẫn làm bài ngắn gọn cho người học bằng tiếng Việt",
  "transcriptEn": "Đoạn transcript mẫu tiếng Anh phục vụ bài học",
  "transcriptVi": "Bản dịch tiếng Việt tương ứng của transcript",
  "questions": [
    {
      "qid": "q1",
      "prompt": "Câu hỏi hoặc câu cần điền",
      "options": ["A. Option 1", "B. Option 2", "C. Option 3", "D. Option 4"],
      "correctAnswers": ["A. Option 1"],
      "acceptedVariants": [],
      "explanation": "Giải thích chi tiết vì sao đúng bằng tiếng Việt"
    }
  ],
  "speakingDetails": {
    "referenceText": "Câu mẫu nếu là shadowing",
    "promptQuestion": "Câu hỏi gợi ý nếu là guided/situational",
    "suggestedAnswer": "Câu trả lời mẫu hoàn chỉnh",
    "keywords": ["từ vựng 1", "từ vựng 2"],
    "scenario": "Bối cảnh tình huống bằng tiếng Việt",
    "roleplayTurns": [
      { "role": "A", "speakerName": "Speaker A", "text": "Câu thoại...", "vietnamese": "Nghĩa..." },
      { "role": "B", "speakerName": "Speaker B", "text": "Câu thoại...", "vietnamese": "Nghĩa..." }
    ]
  }
}
`.trim();
}

module.exports = {
  buildExerciseGenPrompt,
};
