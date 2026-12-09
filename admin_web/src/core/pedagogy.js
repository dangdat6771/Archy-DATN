/**
 * PEDAGOGY SYSTEM DEFINITION - HỆ THỐNG PHƯƠNG PHÁP SƯ PHẠM ARCHY
 * Dành cho sinh viên ngành Kiến trúc:
 * 1. Bốn nhóm luyện tập (4 Practice Groups)
 * 2. Triết lý "Một nội dung, nhiều cách học" - Lộ trình 5 bước sâu (5-Step Learning Pathway)
 * 3. Sổ câu nói cá nhân & Ôn tập cách quãng (Spaced Repetition)
 */

export const PRACTICE_GROUPS = [
  {
    id: 1,
    key: 'listening',
    number: 'Nhóm 1',
    name: 'Luyện nghe',
    headline: 'Nghe để hiểu âm thanh, từ vựng và ý nghĩa',
    description: 'Phát triển tai nghe chuyên ngành kiến trúc qua ngữ âm, từ vựng vật liệu và cấu trúc công trình.',
    iconName: 'Headphones',
    color: '#0284c7', // Sky blue
    lightBg: '#f0f9ff',
    borderColor: '#bae6fd',
    badgeClass: 'badge-sky',
    defaultStep: 1,
    subtypes: [
      {
        id: 'listening_mcq',
        name: 'Nghe chọn đáp án',
        desc: 'Nghe đoạn audio kiến trúc và chọn 1 đáp án chính xác trong các lựa chọn.',
        backendType: 'listening_mcq',
        step: 1,
        defaultInstruction: 'Hãy lắng nghe đoạn thuyết minh kiến trúc và chọn câu trả lời chính xác nhất.',
      },
      {
        id: 'listening_fill_blank',
        name: 'Nghe điền từ còn thiếu',
        desc: 'Nghe audio và điền từ vựng chuyên ngành vào chỗ trống (ký hiệu ___).',
        backendType: 'listening_fill_blank',
        step: 1,
        defaultInstruction: 'Hãy lắng nghe và điền từ vựng còn thiếu vào chỗ trống ___ trong câu.',
      },
      {
        id: 'listening_gist_detail',
        name: 'Nghe lấy ý chính và chi tiết',
        desc: 'Nghe bài thuyết trình công trình, nhận diện thông số kích thước, vật liệu và ý tưởng chính.',
        backendType: 'listening_mcq',
        step: 1,
        defaultInstruction: 'Lắng nghe tổng thể bài thuyết minh công trình và xác định ý chính cùng các thông số chi tiết.',
      },
      {
        id: 'listening_sentence_loop',
        name: 'Nghe chậm, nghe lại theo câu',
        desc: 'Luyện nghe tách câu với tốc độ chậm (0.8x-1.0x), giúp nhận diện nối âm và trọng âm câu.',
        backendType: 'listening_mcq',
        step: 1,
        defaultInstruction: 'Lắng nghe từng câu phát âm chậm, chú ý ngữ điệu và trọng âm từ khóa kiến trúc.',
      },
      {
        id: 'listening_word_order',
        name: 'Nghe và sắp xếp thứ tự từ',
        desc: 'Nghe từng câu trong audio rồi sắp xếp các ô từ bị xáo trộn theo đúng thứ tự của câu.',
        backendType: 'listening_word_order',
        step: 1,
        defaultInstruction: 'Hãy lắng nghe từng câu và sắp xếp các ô từ theo đúng trật tự câu hoàn chỉnh.',
      },
      {
        id: 'listening_image_choice',
        name: 'Nghe và chọn hình đúng',
        desc: 'Nghe câu chỉ đường hoặc mô tả kiến trúc/không gian rồi chọn hình ảnh minh họa khớp với nội dung nghe được.',
        backendType: 'listening_image_choice',
        step: 1,
        defaultInstruction: 'Hãy lắng nghe chỉ dẫn phương hướng hoặc mô tả công trình/không gian và chọn hình ảnh minh họa đúng nhất.',
      },
    ],
  },
  {
    id: 2,
    key: 'pronunciation_shadowing',
    number: 'Nhóm 2',
    name: 'Luyện phát âm và nói theo mẫu',
    headline: 'Có câu mẫu, hướng dẫn rõ ràng và ít áp lực',
    description: 'Xây dựng sự tự tin qua kỹ thuật Shadowing 3 bước và thay thế từ vựng kiến trúc linh hoạt.',
    iconName: 'Mic',
    color: '#0d9488', // Teal
    lightBg: '#f0fdfa',
    borderColor: '#99f6e4',
    badgeClass: 'badge-emerald',
    defaultStep: 2,
    subtypes: [
      {
        id: 'speaking_shadowing_3step',
        name: 'Shadowing 3 bước',
        desc: 'Bước 1 Nghe câu mẫu -> Bước 2 Nhại theo thầm -> Bước 3 Ghi âm đồng thanh chuẩn ngữ điệu.',
        backendType: 'speaking_shadowing',
        step: 2,
        defaultInstruction: 'Thực hiện Shadowing 3 bước: (1) Nghe kỹ, (2) Nhại thầm theo nhịp điệu, (3) Ghi âm đồng thanh.',
      },
      {
        id: 'speaking_read_record',
        name: 'Đọc câu mẫu và ghi âm',
        desc: 'Đọc to câu kiến trúc chuẩn và ghi âm để AI phân tích phát âm, ngữ điệu và độ trôi chảy.',
        backendType: 'speaking_shadowing',
        step: 2,
        defaultInstruction: 'Đọc to rõ ràng câu mô tả công trình theo mẫu và ghi âm lại để đánh giá.',
      },
      {
        id: 'speaking_substitution',
        name: 'Ghép câu, thay thế từ',
        desc: 'Thay đổi vật liệu, đặc điểm hoặc công năng để diễn đạt câu mới (ví dụ thay concrete bằng timber/steel).',
        backendType: 'speaking_shadowing',
        step: 3,
        defaultInstruction: 'Sử dụng mẫu câu cho sẵn, thay thế các từ khóa vật liệu hoặc công năng để tạo câu của riêng bạn.',
      },
      {
        id: 'speaking_read_answer',
        name: 'Đọc to đáp án sau bài nghe',
        desc: 'Đọc to câu trả lời trích xuất từ bài nghe để củng cố phản xạ âm thanh và cơ miệng.',
        backendType: 'speaking_shadowing',
        step: 2,
        defaultInstruction: 'Đọc to câu đáp án đúng trích từ bài nghe để ghi nhớ mẫu câu vào phản xạ tự nhiên.',
      },
    ],
  },
  {
    id: 3,
    key: 'communication',
    number: 'Nhóm 3',
    name: 'Luyện giao tiếp',
    headline: 'Nghe, phản hồi và duy trì cuộc hội thoại',
    description: 'Thực hành tương tác hỏi - đáp phản xạ tự nhiên theo vai kiến trúc sư, khách hàng và chuyên gia.',
    iconName: 'MessageSquare',
    color: '#d97706', // Amber/Orange
    lightBg: '#fffbeb',
    borderColor: '#fde68a',
    badgeClass: 'badge-amber',
    defaultStep: 4,
    subtypes: [
      {
        id: 'comm_roleplay',
        name: 'Hội thoại theo vai (Roleplay)',
        desc: 'Đóng vai KTS và khách hàng/chuyên gia kết cấu trong tình huống studio thực tế.',
        backendType: 'speaking_shadowing',
        step: 4,
        defaultInstruction: 'Đóng vai kiến trúc sư, lắng nghe yêu cầu của khách hàng và phản hồi giải pháp thiết kế phù hợp.',
      },
      {
        id: 'comm_progressive_qa',
        name: 'Hỏi đáp tăng dần',
        desc: 'App hỏi câu hỏi ngắn -> nâng cao dần: Why did you choose this material? How does it resist weather?',
        backendType: 'speaking_shadowing',
        step: 4,
        defaultInstruction: 'Lắng nghe câu hỏi từ trợ lý AI và trả lời phản xạ tự nhiên theo mức độ câu hỏi tăng dần.',
      },
      {
        id: 'comm_image_prompt',
        name: 'Nói theo ảnh công trình',
        desc: 'Quan sát phối cảnh, mặt bằng hoặc chi tiết cấu tạo kiến trúc để trả lời và mô tả.',
        backendType: 'speaking_shadowing',
        step: 4,
        defaultInstruction: 'Quan sát hình ảnh công trình kiến trúc bên dưới và trình bày nhận xét về vật liệu, ánh sáng và hình khối.',
      },
      {
        id: 'comm_info_gap',
        name: 'Tìm thông tin còn thiếu',
        desc: 'Hỏi đáp tương tác để hoàn thành bảng thông số công trình kiến trúc còn khuyết.',
        backendType: 'speaking_shadowing',
        step: 4,
        defaultInstruction: 'Trao đổi qua câu hỏi tiếng Anh để tìm kiếm và điền các thông số kỹ thuật công trình còn thiếu.',
      },
    ],
  },
  {
    id: 4,
    key: 'independent_presentation',
    number: 'Nhóm 4',
    name: 'Luyện nói độc lập & Ứng dụng',
    headline: 'Tự diễn đạt và vận dụng vào tình huống thực tế',
    description: 'Nâng cao khả năng diễn đạt lưu loát: Thử thách 30 giây, mô tả công trình và bảo vệ đồ án tốt nghiệp.',
    iconName: 'Award',
    color: '#7c3aed', // Purple/Violet
    lightBg: '#f5f3ff',
    borderColor: '#ddd6fe',
    badgeClass: 'badge-violet',
    defaultStep: 4,
    subtypes: [
      {
        id: 'app_timed_30s',
        name: 'Thử thách nói 30 giây',
        desc: 'Nói liên tục không ngắt quãng trong 30 giây về ý tưởng kiến trúc với đồng hồ đếm ngược.',
        backendType: 'speaking_shadowing',
        step: 4,
        defaultInstruction: 'Nói liên tục trong 30 giây về chủ đề thiết kế được giao mà không dừng ngắt quãng quá lâu.',
      },
      {
        id: 'app_listen_retell',
        name: 'Nghe rồi kể lại',
        desc: 'Nghe đoạn thuyết minh về một công trình nổi tiếng và tóm tắt lại bằng lời văn của chính mình.',
        backendType: 'speaking_shadowing',
        step: 4,
        defaultInstruction: 'Lắng nghe toàn bộ bài giới thiệu công trình, sau đó tự tóm tắt lại các điểm mấu chốt bằng tiếng Anh.',
      },
      {
        id: 'app_building_desc',
        name: 'Mô tả công trình',
        desc: 'Trình bày trọn vẹn: Vị trí, hình khối, vật liệu, công năng và giải pháp khí hậu.',
        backendType: 'speaking_shadowing',
        step: 4,
        defaultInstruction: 'Thuyết minh hoàn chỉnh một công trình: Vị trí, phong cách kiến trúc, vật liệu kết cấu và giải pháp công năng.',
      },
      {
        id: 'app_defense_pitch',
        name: 'Thuyết trình và bảo vệ đồ án',
        desc: 'Mô phỏng buổi bảo vệ đồ án: Giới thiệu concept kiến trúc và phản biện câu hỏi hội đồng.',
        backendType: 'speaking_shadowing',
        step: 4,
        defaultInstruction: 'Mô phỏng buổi bảo vệ đồ án kiến trúc: Giới thiệu ý tưởng thiết kế chính và trả lời câu hỏi phản biện của hội đồng.',
      },
    ],
  },
];

/**
 * TRIẾT LÝ: "MỘT NỘI DUNG, NHIỀU CÁCH HỌC" - LỘ TRÌNH 5 BƯỚC
 */
export const STEPS_5 = [
  {
    step: 1,
    title: 'Bước 1: Nghe hiểu',
    headline: 'Listening Comprehension',
    desc: 'Nghe đoạn giới thiệu công trình, trả lời câu hỏi về vật liệu và công năng.',
    example: 'Nghe audio giới thiệu công trình The Spiral Tower và xác định công năng chính.',
    groupRef: 1,
    badgeColor: '#0284c7',
  },
  {
    step: 2,
    title: 'Bước 2: Bắt chước câu mẫu',
    headline: 'Model Sentence Imitation',
    desc: 'Luyện shadowing với câu mẫu chuẩn ngữ điệu kiến trúc.',
    example: 'Shadowing câu: "The building is made of concrete and reinforced steel."',
    groupRef: 2,
    badgeColor: '#0d9488',
  },
  {
    step: 3,
    title: 'Bước 3: Tạo câu của riêng mình',
    headline: 'Creative Sentence Construction',
    desc: 'Thay đổi vật liệu, đặc điểm hoặc công năng để diễn đạt thông tin đồ án mới.',
    example: 'Thay đổi: "The pavilion is constructed from local timber and laminated glass."',
    groupRef: 2,
    badgeColor: '#10b981',
  },
  {
    step: 4,
    title: 'Bước 4: Giao tiếp thực tế',
    headline: 'Real-world Dialogue & Defense',
    desc: 'App hỏi: "Why did you choose this material?" Sinh viên tự trả lời phản xạ.',
    example: 'Tương tác phản hồi tự nhiên và bảo vệ đồ án trước hội đồng phản biện.',
    groupRef: 3,
    badgeColor: '#f59e0b',
  },
  {
    step: 5,
    title: 'Bước 5: Ôn tập và cá nhân hóa',
    headline: 'Personal Phrasebook & Spaced Repetition',
    desc: 'Lưu vào Sổ câu nói cá nhân, nhận diện điểm yếu phát âm và gợi ý ôn tập cách quãng.',
    example: 'Hệ thống tự động kích hoạt chu kỳ ôn tập ngắt quãng (1 ngày - 3 ngày - 7 ngày).',
    groupRef: 4,
    badgeColor: '#8b5cf6',
  },
];

/**
 * Regex phân tích tag sư phạm trong instructions:
 * Định dạng: [G{group}|{subTypeId}|B{step}] Hướng dẫn người dùng...
 */
const PEDAGOGY_TAG_REGEX = /^\[G([1-4])\|([a-zA-Z0-9_]+)\|B([1-5])\]\s*/;

/**
 * Trích xuất Nhóm, Dạng bài con và Bước học từ bài tập
 */
export function parseExercisePedagogy(exercise) {
  if (!exercise) {
    return {
      group: 1,
      subType: 'listening_mcq',
      step: 1,
      groupMeta: PRACTICE_GROUPS[0],
      subTypeMeta: PRACTICE_GROUPS[0].subtypes[0],
      cleanedInstructions: '',
    };
  }

  const rawInstructions = exercise.instructions || '';
  const match = rawInstructions.match(PEDAGOGY_TAG_REGEX);

  let groupId = 1;
  let subTypeId = '';
  let step = 1;
  let cleanedInstructions = rawInstructions;

  if (match) {
    groupId = parseInt(match[1], 10);
    subTypeId = match[2];
    step = parseInt(match[3], 10);
    cleanedInstructions = rawInstructions.replace(PEDAGOGY_TAG_REGEX, '');
  } else {
    // Fallback cho bài tập tạo trước đó (tương thích ngược 100%)
    if (exercise.type === 'listening_mcq') {
      groupId = 1;
      subTypeId = 'listening_mcq';
      step = 1;
    } else if (exercise.type === 'listening_fill_blank') {
      groupId = 1;
      subTypeId = 'listening_fill_blank';
      step = 1;
    } else if (exercise.type === 'listening_word_order') {
      groupId = 1;
      subTypeId = 'listening_word_order';
      step = 1;
    } else if (exercise.type === 'listening_image_choice') {
      groupId = 1;
      subTypeId = 'listening_image_choice';
      step = 1;
    } else if (exercise.type === 'speaking_shadowing') {
      groupId = 2;
      subTypeId = 'speaking_shadowing_3step';
      step = 2;
    } else {
      groupId = 1;
      subTypeId = 'listening_mcq';
      step = 1;
    }
  }

  const groupMeta = PRACTICE_GROUPS.find((g) => g.id === groupId) || PRACTICE_GROUPS[0];
  const subTypeMeta = groupMeta.subtypes.find((s) => s.id === subTypeId) || groupMeta.subtypes[0];

  return {
    group: groupId,
    subType: subTypeId || subTypeMeta.id,
    step: step || subTypeMeta.step,
    groupMeta,
    subTypeMeta,
    cleanedInstructions: cleanedInstructions.trim(),
  };
}

/**
 * Đóng gói tag sư phạm vào instructions khi gửi lên backend
 */
export function encodeExerciseInstructions(groupId, subTypeId, step, userInstructions) {
  const g = groupId || 1;
  const s = subTypeId || 'listening_mcq';
  const st = step || 1;
  const clean = (userInstructions || '').replace(PEDAGOGY_TAG_REGEX, '').trim();
  return `[G${g}|${s}|B${st}] ${clean}`;
}

/**
 * Lấy danh sách bài tập theo từng nhóm cho một Topic
 */
export function getTopicPedagogyStats(topicId, allExercises) {
  const topicExs = allExercises.filter((ex) => {
    const exTopicId = ex.topicId?.id || ex.topicId;
    return String(exTopicId) === String(topicId);
  });

  const stats = {
    total: topicExs.length,
    group1: 0, // Nghe
    group2: 0, // Phát âm / Mẫu
    group3: 0, // Giao tiếp
    group4: 0, // Ứng dụng
    step1: 0,
    step2: 0,
    step3: 0,
    step4: 0,
    step5: 0,
  };

  topicExs.forEach((ex) => {
    const { group, step } = parseExercisePedagogy(ex);
    if (group === 1) stats.group1++;
    else if (group === 2) stats.group2++;
    else if (group === 3) stats.group3++;
    else if (group === 4) stats.group4++;

    if (step >= 1 && step <= 5) {
      stats[`step${step}`]++;
    }
  });

  // Tự động kích hoạt bước 5 nếu đã có ít nhất bài tập nói / mẫu
  if (stats.group2 > 0 || stats.group3 > 0 || stats.group4 > 0) {
    stats.step5 = 1; // Sổ câu nói cá nhân tự động kích hoạt
  }

  // Tỉ lệ hoàn thiện 4 nhóm (0 - 100%)
  const coveredGroups = [stats.group1 > 0, stats.group2 > 0, stats.group3 > 0, stats.group4 > 0].filter(Boolean).length;
  stats.coveragePercent = Math.round((coveredGroups / 4) * 100);

  return stats;
}
