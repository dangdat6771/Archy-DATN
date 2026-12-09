/**
 * Prompt Template for Contextual Word & Phrase Lookup
 * Conforms to AI_SPEC.md §3.4
 * Explains vocabulary based on the specific lesson and topic in the system
 */

function buildDictionaryPrompt({ term, contextSentence = '', topicTitle = '', lessonTitle = '' }) {
  const contextHeader = [
    topicTitle ? `Chủ đề: "${topicTitle}"` : '',
    lessonTitle ? `Bài học: "${lessonTitle}"` : '',
  ]
    .filter(Boolean)
    .join(' - ');

  return `
Bạn là chuyên gia ngôn ngữ học và sư phạm tiếng Anh thuộc hệ thống Archy.
Nhiệm vụ của bạn là tra cứu và giải nghĩa từ hoặc cụm từ tiếng Anh dựa trên bối cảnh của bài học và chủ đề trong hệ thống.

--- ĐẦU VÀO ---
- Từ hoặc cụm từ: "${term}"
- Ngữ cảnh bài học: ${contextHeader || 'Chủ đề giao tiếp tổng quát'}
- Câu chứa từ trong bài học: "${contextSentence || 'Không có câu ngữ cảnh kèm theo'}"

--- QUY TẮC GIẢI NGHĨA (TUÂN THỦ AI_SPEC.md §3.4) ---
1. Ưu tiên nghĩa phù hợp nhất với bối cảnh của câu và bài học đang xét (bất kể là giao tiếp hàng ngày, đời sống sinh viên hay kiến thức chuyên ngành).
2. Cung cấp phiên âm chuẩn quốc tế IPA (Anh - Mỹ / General American).
3. Chỉ rõ từ loại (Noun, Verb, Adjective, Phrasal verb, Idiom...).
4. Giải thích nghĩa tiếng Việt chính xác theo ngữ cảnh; nếu là từ đa nghĩa, giải thích ngắn tại sao lại chọn nghĩa đó cho bài học này.
5. Với cụm từ / Idiom, giải nghĩa cả cụm nguyên vẹn, không dịch word-by-word.
6. Đưa ra 1-2 câu ví dụ ngắn gọn, chuẩn mực liên quan đến ngữ cảnh chủ đề kèm bản dịch tiếng Việt.
7. Trả về đúng định dạng JSON theo schema bên dưới, KHÔNG kèm văn bản thừa.

--- SCHEMA ĐẦU RA (JSON) ---
{
  "term": "${term}",
  "partOfSpeech": "noun / verb / adj / idiom / phrasal verb",
  "ipa": "/.../",
  "contextMeaningVi": "Nghĩa tiếng Việt chuẩn xác theo ngữ cảnh bài học",
  "otherCommonMeanings": [
    "Nghĩa thông dụng khác nếu có"
  ],
  "topicDomain": "${topicTitle || 'Giao tiếp tổng quát'}",
  "explanation": "Giải thích ngắn vì sao từ này mang nghĩa đó trong bài học",
  "examples": [
    {
      "en": "Câu ví dụ tiếng Anh liên quan",
      "vi": "Bản dịch tiếng Việt"
    }
  ]
}
`.trim();
}

/**
 * Prompt Template to automatically extract core vocabulary from a lesson transcript
 */
function buildExtractLessonVocabPrompt({ lessonTitle, topicTitle = '', transcript = '' }) {
  return `
Bạn là trợ lý AI sư phạm tiếng Anh cho hệ thống Archy.
Nhiệm vụ của bạn là đọc transcript bài học và trích xuất danh sách 4 đến 8 từ vựng / cụm từ cốt lõi (key vocabulary) quan trọng nhất cho người học.

--- THÔNG TIN BÀI HỌC ---
- Chủ đề: "${topicTitle}"
- Tên bài học: "${lessonTitle}"
- Nội dung Transcript:
"${transcript}"

--- YÊU CẦU ĐẦU RA ---
1. Chọn lọc các từ vựng hoặc cụm từ có ý nghĩa giao tiếp quan trọng nhất trong transcript trên.
2. Với mỗi từ, cung cấp:
   - "term": Từ hoặc cụm từ tiếng Anh nguyên thể
   - "ipa": Phiên âm IPA chuẩn
   - "partOfSpeech": Từ loại (noun, verb, adj, phrase...)
   - "meaningVi": Nghĩa tiếng Việt chuẩn xác theo ngữ cảnh bài học
   - "example": Câu chứa từ trong bài học hoặc câu ví dụ ngắn
3. Trả về JSON theo schema:
{
  "lessonTitle": "${lessonTitle}",
  "vocabularyList": [
    {
      "term": "từ vựng",
      "ipa": "/.../",
      "partOfSpeech": "noun/verb...",
      "meaningVi": "nghĩa tiếng Việt",
      "example": "câu ví dụ"
    }
  ]
}
`.trim();
}

module.exports = {
  buildDictionaryPrompt,
  buildExtractLessonVocabPrompt,
};
