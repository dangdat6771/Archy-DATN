import React, { useState, useEffect, useRef } from 'react';
import { useSearchParams, useNavigate } from 'react-router-dom';
import {
  Layers,
  Headphones,
  Mic,
  Plus,
  Search,
  CheckCircle2,
  EyeOff,
  Edit3,
  Trash2,
  AlertCircle,
  RefreshCw,
  Play,
  Pause,
  Check,
  X,
  Sparkles,
  HelpCircle,
  ExternalLink,
  AlertTriangle,
  BookOpen,
  ArrowUp,
  ArrowDown,
  Wand2,
  Volume2,
  FileText,
  Upload,
  Image as ImageIcon,
  Compass,
} from 'lucide-react';
import { api } from '../core/api/client';
import Modal from '../components/Modal';

// Bộ thư viện hình ảnh mẫu phục vụ soạn nhanh bài Luyện nghe chọn hình (Chỉ đường & Mô tả kiến trúc Đà Nẵng)
const IMAGE_CHOICE_GALLERY = [
  {
    key: 'dragon_bridge',
    label: 'Walking straight across the Dragon Bridge',
    labelVi: 'Đi thẳng qua Cầu Rồng vòm thép vàng',
    imageUrl: 'https://images.unsplash.com/photo-1559592413-7cec4d0cae2b?auto=format&fit=crop&w=800&q=80',
  },
  {
    key: 'mykhe_beach',
    label: 'Blue ocean and sandy coast at My Khe Beach',
    labelVi: 'Biển xanh và bờ cát trắng tại bãi biển Mỹ Khê',
    imageUrl: 'https://images.unsplash.com/photo-1507525428034-b723cf961d3e?auto=format&fit=crop&w=800&q=80',
  },
  {
    key: 'taxi_avenue',
    label: 'Taking a taxi along a wide city avenue',
    labelVi: 'Đi taxi dọc theo đại lộ Võ Văn Kiệt',
    imageUrl: 'https://images.unsplash.com/photo-1449965408869-eaa3f722e40d?auto=format&fit=crop&w=800&q=80',
  },
  {
    key: 'cham_museum',
    label: 'Sandstone sculptures at the Cham Museum',
    labelVi: 'Bảo tàng Điêu khắc Chăm cổ kính',
    imageUrl: 'https://images.unsplash.com/photo-1583417319070-4a69db38a482?auto=format&fit=crop&w=800&q=80',
  },
  {
    key: 'garden_cafe',
    label: 'Outdoor cafe terrace with wooden louvers',
    labelVi: 'Sân hiên quán cà phê với hệ lam gỗ thoáng mát',
    imageUrl: 'https://images.unsplash.com/photo-1501339847302-ac426a4a7cbb?auto=format&fit=crop&w=800&q=80',
  },
  {
    key: 'tropical_cafe',
    label: 'Tropical green garden cafe space',
    labelVi: 'Không gian cà phê sân vườn nhiệt đới xanh mát',
    imageUrl: 'https://images.unsplash.com/photo-1554118811-1e0d58224f24?auto=format&fit=crop&w=800&q=80',
  },
  {
    key: 'arch_studio',
    label: 'Architecture student working on blueprints and models',
    labelVi: 'Sinh viên kiến trúc với bản vẽ và mô hình công trình',
    imageUrl: 'https://images.unsplash.com/photo-1503387762-592deb58ef4e?auto=format&fit=crop&w=800&q=80',
  },
  {
    key: 'glass_tower',
    label: 'Modern high-rise building with glass facade',
    labelVi: 'Tòa nhà cao tầng hiện đại mặt đứng kính',
    imageUrl: 'https://images.unsplash.com/photo-1486406146926-c627a92ad1ab?auto=format&fit=crop&w=800&q=80',
  },
  {
    key: 'library',
    label: 'Reading inside a quiet university library',
    labelVi: 'Đọc sách trong thư viện trường đại học',
    imageUrl: 'https://images.unsplash.com/photo-1521587760476-6c12a4b040da?auto=format&fit=crop&w=800&q=80',
  },
  {
    key: 'cable_car',
    label: 'Taking a mountain cable car',
    labelVi: 'Đi cáp treo lên đỉnh núi',
    imageUrl: 'https://images.unsplash.com/photo-1509316975850-ff9c5deb0cd9?auto=format&fit=crop&w=800&q=80',
  },
];

// Định nghĩa 2 nhóm lớn và 9 phương pháp học theo đúng yêu cầu người dùng
const PRACTICE_GROUPS = [
  {
    id: 'listening',
    name: 'Luyện nghe',
    subTitle: 'Listening Practice',
    icon: Headphones,
    color: '#0284c7',
    bg: '#f0f9ff',
    border: '#bae6fd',
    methods: [
      {
        id: 'listening_general',
        number: '1',
        title: 'Nghe hiểu tổng quát',
        titleEn: 'General Listening',
        description: 'Sinh viên nghe toàn bộ audio để nắm nội dung chính trước khi làm bài tập chi tiết.',
        features: [
          'Nghe một lần không hiển thị transcript.',
          'Có thể nghe lại hoặc điều chỉnh tốc độ phát (0.75x, 1.0x, 1.25x).',
          'Sau khi nghe, trả lời câu hỏi về nội dung chính (Main Idea).',
        ],
        example: 'Đoạn hội thoại giới thiệu bản thân nói về những thông tin nào?',
        badgeColor: '#0284c7',
      },
      {
        id: 'listening_mcq',
        number: '2',
        title: 'Nghe và trả lời trắc nghiệm',
        titleEn: 'Listening Multiple Choice',
        description: 'Sinh viên nghe audio rồi chọn đáp án đúng trong các phương án lựa chọn.',
        features: [
          'Câu hỏi về thông tin cụ thể trong đoạn audio.',
          'Có 4 phương án lựa chọn (A, B, C, D) hoặc 2 phương án (True / False).',
          'Hiển thị đáp án đúng và giải thích chi tiết sau khi trả lời.',
        ],
        example: 'Where is the architecture studio located? (First floor / Second floor / Third floor)',
        badgeColor: '#2563eb',
      },
      {
        id: 'listening_fill_blank',
        number: '3',
        title: 'Nghe và điền từ',
        titleEn: 'Listening Fill in the Blanks',
        description: 'Sinh viên nghe và điền từ hoặc cụm từ còn thiếu trong câu.',
        features: [
          'Cho phép phát lại audio để nghe bắt từ chính xác.',
          'Kiểm tra đáp án chuẩn và các biến thể được chấp nhận (accepted variants).',
          'Hiển thị transcript đầy đủ sau khi hoàn thành.',
        ],
        example: 'The main facade of the building uses ___ glass panels.',
        badgeColor: '#0d9488',
      },
      {
        id: 'listening_word_order',
        number: '4',
        title: 'Nghe và sắp xếp thứ tự từ',
        titleEn: 'Listening & Word Order',
        description: 'Sinh viên nghe từng câu trong audio rồi sắp xếp các ô từ bị xáo trộn theo đúng thứ tự của câu.',
        features: [
          'Cắt đoạn audio theo từng câu giống bài Nghe điền từ còn thiếu (Nghe câu · Nghe lại · Chậm 0.75x).',
          'Các ô từ hiển thị tinh gọn (chỉ hiện chữ của từ, không hiện icon hay số) nằm theo thứ tự câu từ trái sang phải.',
          'Tự động tách từng câu từ bản Transcript chủ đề thành các ô từ để sinh viên sắp xếp.',
        ],
        example: 'Welcome / to / Da Nang, / the / city / of / famous / bridges / in / Vietnam.',
        badgeColor: '#10b981',
      },
      {
        id: 'listening_image_choice',
        number: '5',
        title: 'Nghe và chọn hình đúng',
        titleEn: 'Listening & Image Choice',
        description: 'Sinh viên nghe câu chỉ đường hoặc mô tả kiến trúc/không gian rồi chọn hình ảnh minh họa khớp với nội dung nghe được.',
        features: [
          'Thiết kế tối ưu cho các chủ đề Chỉ đường (Asking for Directions) và Mô tả công trình / không gian (Describing Spaces).',
          'Audio được tự động cắt theo từng câu hoặc cho phép tải file Audio riêng cho từng câu hỏi.',
          'Mỗi câu có 2–4 hình ảnh trực quan (hỗ trợ tải ảnh trực tiếp lên Cloudflare R2 hoặc chọn nhanh từ thư viện ảnh mẫu Đà Nẵng & Kiến trúc).',
        ],
        example: 'Audio: "From the Cham Museum, walk straight across the Dragon Bridge towards the east coast." → Sinh viên chọn hình đi qua Cầu Rồng.',
        badgeColor: '#0891b2',
      },
    ],
  },
  {
    id: 'speaking',
    name: 'Luyện nói',
    subTitle: 'Speaking Practice',
    icon: Mic,
    color: '#7c3aed',
    bg: '#f5f3ff',
    border: '#ddd6fe',
    methods: [
      {
        id: 'speaking_shadowing',
        number: '1',
        title: 'Nghe và nhắc lại — Shadowing',
        titleEn: 'Shadowing Technique',
        description: 'Sinh viên nghe audio và bắt chước cách phát âm, nhịp điệu và ngữ điệu câu chuẩn.',
        features: [
          'Nghe câu mẫu rõ ràng với ngữ điệu chuẩn.',
          'Nghe và nhắc lại theo từng câu.',
          'Luyện nói khi không nhìn transcript để tăng phản xạ tai - miệng.',
        ],
        example: 'I am a first-year architecture student at Hanoi University of Civil Engineering.',
        badgeColor: '#7c3aed',
      },
      {
        id: 'speaking_roleplay',
        number: '2',
        title: 'Hội thoại nhập vai',
        titleEn: 'Role-play Conversation',
        description: 'Luyện phản xạ giao tiếp hai chiều theo kịch bản tình huống thực tế ngành Kiến trúc.',
        features: [
          'Khoa Ngoại ngữ tạo kịch bản bối cảnh và các lượt thoại (turns) độc lập.',
          'Sinh viên chọn chế độ Nói theo kịch bản hoặc Nói tự do với AI (Mission-based).',
          'Có thể xem gợi ý trước rồi chuyển sang chế độ ẩn gợi ý khi nói.',
        ],
        example: 'Vai A (Giảng viên): Could you explain the concept? — Vai B (Sinh viên): Our design aims to...',
        badgeColor: '#c026d3',
      },
      {
        id: 'speaking_situational',
        number: '3',
        title: 'Nói theo tình huống',
        titleEn: 'Situational Speaking',
        description: 'Sinh viên nhận một tình huống thực tế và tự diễn đạt bằng tiếng Anh dựa trên từ khóa hoặc câu gợi ý.',
        features: [
          'Tình huống mở: Yêu cầu tự diễn đạt từ 3–5 câu liên tục.',
          'Rất phù hợp với chủ đề mô tả công trình, trình bày ý tưởng và bảo vệ đồ án kiến trúc.',
          'Đánh giá dựa trên độ trôi chảy, từ vựng và ngữ cảnh thực tế.',
        ],
        example: 'Describe your favorite building in 3–5 sentences (mention architect, materials, and form).',
        badgeColor: '#d97706',
      },
    ],
  },
];

export default function PracticePage() {
  const navigate = useNavigate();
  const [searchParams] = useSearchParams();
  const urlTopicId = searchParams.get('topicId') || '';
  const urlLessonId = searchParams.get('lessonId') || '';

  const [lessons, setLessons] = useState([]);
  const [topics, setTopics] = useState([]);
  const [exercises, setExercises] = useState([]);
  const [loading, setLoading] = useState(true);
  const [error, setError] = useState(null);
  const [actionSuccess, setActionSuccess] = useState(null);

  // Tab nhóm lớn: 'listening' hoặc 'speaking'
  const [activeGroup, setActiveGroup] = useState('listening');

  // Phương pháp đang chọn trong nhóm:
  const [activeMethodId, setActiveMethodId] = useState('listening_general');

  // Bộ lọc (Chủ đề -> Bài học)
  const [selectedTopicFilter, setSelectedTopicFilter] = useState(urlTopicId);
  const [selectedLessonFilter, setSelectedLessonFilter] = useState(urlLessonId);
  const [searchQuery, setSearchQuery] = useState('');
  const [statusFilter, setStatusFilter] = useState('');

  // Audio Playback
  const [playingId, setPlayingId] = useState(null);
  const audioRef = useRef(new Audio());

  // Modals
  const [isCreateModalOpen, setIsCreateModalOpen] = useState(false);
  const [isEditModalOpen, setIsEditModalOpen] = useState(false);
  const [isDeleteModalOpen, setIsDeleteModalOpen] = useState(false);
  const [previewExercise, setPreviewExercise] = useState(null);
  const [selectedExercise, setSelectedExercise] = useState(null);
  const [exerciseToDelete, setExerciseToDelete] = useState(null);

  // Trạng thái công cụ đục lỗ tự động cho từng câu điền từ
  const [quickBlankTools, setQuickBlankTools] = useState({});

  // Form State
  const [formData, setFormData] = useState({
    lessonId: '',
    topicId: '',
    title: '',
    titleVi: '',
    type: 'listening_general',
    instructions: '',
    status: 'published',
    order: 1,
    cefrLevel: 'A1',
    audioUrl: '',
    transcriptEn: '',
    transcriptVi: '',
    // Listening General & MCQ: Danh sách câu hỏi trắc nghiệm
    questions: [
      {
        prompt: '',
        options: ['', '', '', ''],
        correctAnswer: '',
        correctAnswers: [''],
        explanation: '',
      },
    ],
    // Fill in blanks: Danh sách câu điền từ còn thiếu
    fillBlankQuestions: [
      {
        prompt: '',
        answer: '',
        variants: '',
        explanation: '',
      },
    ],
    // Word Order: Danh sách câu nghe & sắp xếp thứ tự từ
    wordOrderQuestions: [
      {
        sentence: 'Welcome to Da Nang, the city of famous bridges in Vietnam.',
        translation: 'Chào mừng đến với Đà Nẵng, thành phố của những cây cầu nổi tiếng tại Việt Nam.',
      },
    ],
    // Image Choice: Danh sách câu nghe & chọn hình đúng
    imageChoiceQuestions: [
      {
        prompt: 'The Dragon Bridge is 666 meters long and looks like a steel dragon.',
        promptVi: 'Cầu Rồng dài 666 mét và trông giống như một con rồng thép.',
        questionText: 'Hình ảnh nào khớp với mô tả kiến trúc Cầu Rồng trong câu nghe?',
        audioUrl: '',
        correctOptionId: 'A',
        explanation: 'Câu nghe mô tả Cầu Rồng dài 666 mét mang hình dáng rồng thép — tương ứng hình A.',
        options: [
          {
            id: 'A',
            label: 'The Dragon Bridge shaped like a golden steel dragon',
            labelVi: 'Cầu Rồng với kết cấu rồng thép màu vàng',
            imageUrl: 'https://images.unsplash.com/photo-1559592413-7cec4d0cae2b?auto=format&fit=crop&w=800&q=80',
          },
          {
            id: 'B',
            label: 'High-rise glass office tower',
            labelVi: 'Tòa tháp văn phòng mặt dựng kính',
            imageUrl: 'https://images.unsplash.com/photo-1486406146926-c627a92ad1ab?auto=format&fit=crop&w=800&q=80',
          },
          {
            id: 'C',
            label: 'Reading inside a quiet library',
            labelVi: 'Không gian phòng đọc sách trong nhà',
            imageUrl: 'https://images.unsplash.com/photo-1521587760476-6c12a4b040da?auto=format&fit=crop&w=800&q=80',
          },
          {
            id: 'D',
            label: 'Architecture blueprint and scale model',
            labelVi: 'Bản vẽ kỹ thuật và mô hình tỷ lệ',
            imageUrl: 'https://images.unsplash.com/photo-1503387762-592deb58ef4e?auto=format&fit=crop&w=800&q=80',
          },
        ],
      },
    ],
    // Speaking Fields
    speaking: {
      targetText: '',
      maxSeconds: 30,
      promptQuestion: '',
      suggestedAnswer: '',
      keywordsText: '',
      scenario: '',
      contextVietnamese: '',
      sentences: [
        {
          sentenceIndex: 1,
          text: '',
          translation: '',
          hint: '',
          maxSeconds: 15,
        },
      ],
      roleplayTurns: [
        { role: 'A', speaker: 'Lecturer', line: '', hint: '' },
        { role: 'B', speaker: 'Architecture Student', line: '', hint: '' },
      ],
    },
  });

  const [formSubmitting, setFormSubmitting] = useState(false);
  const [deleteSubmitting, setDeleteSubmitting] = useState(false);
  const [formError, setFormError] = useState(null);
  const [audioUploading, setAudioUploading] = useState(false);
  const [turnAudioUploadingIdx, setTurnAudioUploadingIdx] = useState(null);
  const [imageUploadingKey, setImageUploadingKey] = useState(null);
  const [questionAudioUploadingIdx, setQuestionAudioUploadingIdx] = useState(null);
  const [formAudioPlaying, setFormAudioPlaying] = useState(false);
  const formAudioRef = useRef(new Audio());

  // Chuẩn hóa URL audio (tự động chuyển link R2 thành stream endpoint của backend nếu cần)
  function normalizeAudioUrl(rawUrl) {
    if (!rawUrl || typeof rawUrl !== 'string') return '';
    const trimmed = rawUrl.trim();
    const r2Match = trimmed.match(/r2\.cloudflarestorage\.com\/(.+)$/);
    if (r2Match) {
      return `/api/v1/uploads/file/${r2Match[1]}`;
    }
    return trimmed;
  }

  // Quản lý audio thử nghiệm trong form tạo/sửa bài tập
  useEffect(() => {
    const a = formAudioRef.current;
    a.onended = () => setFormAudioPlaying(false);
    a.onerror = () => setFormAudioPlaying(false);
    return () => {
      a.pause();
      a.src = '';
    };
  }, []);

  function toggleFormAudio(url) {
    const playUrl = normalizeAudioUrl(url);
    if (!playUrl) return;
    const a = formAudioRef.current;
    if (formAudioPlaying) {
      a.pause();
      setFormAudioPlaying(false);
    } else {
      a.pause();
      a.src = playUrl;
      a.play().then(() => setFormAudioPlaying(true)).catch((err) => {
        console.warn('Audio preview error:', err);
        setFormAudioPlaying(false);
      });
    }
  }

  // Dừng phát audio khi unmount
  useEffect(() => {
    const audio = audioRef.current;
    audio.onended = () => setPlayingId(null);
    audio.onerror = () => setPlayingId(null);
    return () => {
      audio.pause();
      audio.src = '';
    };
  }, []);

  function toggleAudio(id, url) {
    const playUrl = normalizeAudioUrl(url);
    if (!playUrl) return;
    const audio = audioRef.current;
    if (playingId === id) {
      audio.pause();
      setPlayingId(null);
    } else {
      audio.pause();
      audio.src = playUrl;
      audio.play().then(() => setPlayingId(id)).catch((err) => {
        console.warn('Audio toggle error:', err);
        setPlayingId(null);
      });
    }
  }

  // Tải dữ liệu
  async function fetchData() {
    try {
      setLoading(true);
      setError(null);

      const [exercisesRes, topicsRes, lessonsRes] = await Promise.all([
        api.get('/admin/exercises?category=practice&limit=300'),
        api.get('/admin/topics?limit=100'),
        api.get('/admin/lessons?limit=300'),
      ]);

      const items = exercisesRes?.data?.items || [];
      const loadedLessons = lessonsRes?.data?.items || [];
      setExercises(items);
      setLessons(loadedLessons);
      setTopics(topicsRes?.data?.items || []);
    } catch (err) {
      setError(err.message || 'Không thể tải dữ liệu bài tập');
    } finally {
      setLoading(false);
    }
  }

  useEffect(() => {
    fetchData();
  }, []);

  // Lấy thông tin nhóm và phương pháp hiện tại
  const currentGroupObj = PRACTICE_GROUPS.find((g) => g.id === activeGroup) || PRACTICE_GROUPS[0];
  const currentMethodObj =
    currentGroupObj.methods.find((m) => m.id === activeMethodId) || currentGroupObj.methods[0];

  // Khi chuyển nhóm tab lớn -> chọn phương pháp đầu tiên của nhóm đó
  function handleSelectGroup(groupId) {
    setActiveGroup(groupId);
    const grp = PRACTICE_GROUPS.find((g) => g.id === groupId);
    if (grp && grp.methods.length > 0) {
      setActiveMethodId(grp.methods[0].id);
    }
  }

  // Mở modal tạo bài tập cho phương pháp hiện tại
  function handleOpenCreate() {
    setSelectedExercise(null);
    const initialLesson = lessons.find((l) => l.id === selectedLessonFilter)
      || lessons.find((l) => l.topicId === selectedTopicFilter)
      || lessons[0]
      || null;
    const initialTopicId = initialLesson?.topicId || selectedTopicFilter || topics[0]?.id || '';

    const initialQuestions = [
      {
        prompt: 'How long is the Dragon Bridge in Da Nang?',
        options: ['666 meters long', '300 meters long', '90 meters long', '1,000 meters long'],
        correctAnswer: '666 meters long',
        correctAnswers: ['666 meters long'],
        explanation: 'Cầu Rồng dài 666 mét và có hình dáng như một con rồng thép.',
      },
    ];

    const initialFillBlankQuestions = [
      {
        prompt: 'The Dragon Bridge is 666 ___ long and looks like a steel ___.',
        answer: 'meters, dragon',
        variants: 'metres',
        explanation: 'Dịch nghĩa: Cầu Rồng dài 666 mét và trông giống như một con rồng thép.',
      },
    ];

    const initialShadowingSentences = [
      {
        sentenceIndex: 1,
        text: 'Welcome to Da Nang, the city of famous bridges in Vietnam.',
        translation: 'Chào mừng đến với Đà Nẵng, thành phố của những cây cầu nổi tiếng tại Việt Nam.',
        hint: 'Nhấn rõ các từ khóa: Welcome, Da Nang, famous bridges.',
        maxSeconds: 15,
      },
      {
        sentenceIndex: 2,
        text: 'The Dragon Bridge is 666 meters long and looks like a steel dragon.',
        translation: 'Cầu Rồng dài 666 mét và trông giống như một con rồng thép.',
        hint: 'Phát âm chuẩn cụm: Dragon Bridge, 666 meters, steel dragon.',
        maxSeconds: 18,
      },
    ];

    const initialGuidedSentences = [
      {
        sentenceIndex: 1,
        text: 'The Dragon Bridge is 666 meters long and looks like a steel dragon.',
        translation: 'Cầu Rồng dài 666 mét và trông giống như một con rồng thép.',
        hint: 'Cấu trúc mẫu: The Dragon Bridge is [length] and looks like [shape]...',
        keywordsText: 'Dragon Bridge, 666 meters, steel dragon',
        maxSeconds: 20,
      },
    ];

    // Hội thoại nhập vai (speaking_roleplay) soạn độc lập 100%, KHÔNG kế thừa audio/transcript của bài học
    const initialRoleplayTurns = [
      {
        turnIndex: 1,
        role: 'interviewer',
        speaker: 'Bên A • Giảng viên / Khách tham quan',
        question: '',
        line: '',
        translation: '',
        audioUrl: '',
        englishPrefix: '',
        vietnameseRest: '',
        hint: '',
        suggestedAnswer: '',
        keywordsText: '',
        maxSeconds: 30,
      },
    ];

    const initialTranscriptEn = initialLesson?.transcriptEn || initialLesson?.transcript || 'Welcome to Da Nang, the city of famous bridges in Vietnam. The Dragon Bridge is 666 meters long and looks like a steel dragon. It breathes fire and water on weekend nights. The Han River Bridge is the first swing bridge in Vietnam. It turns 90 degrees at night to help big ships pass. The Thuan Phuoc Bridge is the longest suspension bridge in the country. These bridges are beautiful and famous symbols of Da Nang.';
    const initialTranscriptVi = initialLesson?.transcriptVi || 'Chào mừng đến với Đà Nẵng, thành phố của những cây cầu nổi tiếng tại Việt Nam. Cầu Rồng dài 666 mét và trông giống như một con rồng thép. Cầu phun lửa và nước vào các tối cuối tuần. Cầu Sông Hàn là cây cầu quay đầu tiên ở Việt Nam. Cầu xoay 90 độ vào ban đêm để giúp tàu lớn đi qua. Cầu Thuận Phước là cây cầu treo dài nhất cả nước. Những cây cầu này là các biểu tượng xinh đẹp và nổi tiếng của Đà Nẵng.';
    const autoSplit = splitTranscriptToSentences(initialTranscriptEn, initialTranscriptVi);
    const autoFillBlank = generateFillBlankQuestionsFromTranscript(initialTranscriptEn, initialTranscriptVi);
    const autoWordOrder = generateWordOrderQuestionsFromTranscript(initialTranscriptEn, initialTranscriptVi);
    const isRoleplayInit = currentMethodObj.id === 'speaking_roleplay';
    const isImageChoiceInit = currentMethodObj.id === 'listening_image_choice';
    const isSituationalInit = currentMethodObj.id === 'speaking_situational';
    const isIndependentInit = isRoleplayInit || isImageChoiceInit || isSituationalInit;

    const blankImageChoiceQuestions = [
      {
        audioText: '',
        translation: '',
        questionText: 'Hình ảnh nào minh họa đúng nội dung bạn vừa nghe?',
        audioUrl: '',
        correctOptionId: 'A',
        explanation: '',
        options: [
          { id: 'A', label: 'Phương án A', imageUrl: '' },
          { id: 'B', label: 'Phương án B', imageUrl: '' },
          { id: 'C', label: 'Phương án C', imageUrl: '' },
          { id: 'D', label: 'Phương án D', imageUrl: '' },
        ],
      },
    ];

    setFormData({
      lessonId: initialLesson ? initialLesson.id : '',
      topicId: initialTopicId,
      title: `${currentMethodObj.title} - Bài thực hành`,
      titleVi: '',
      type: currentMethodObj.id,
      instructions: currentMethodObj.description,
      status: 'published',
      order: exercises.filter((e) => e.type === currentMethodObj.id).length + 1,
      cefrLevel: initialLesson?.cefrLevel || 'A1',
      audioUrl: isIndependentInit ? '' : (initialLesson?.audioUrl || ''),
      transcriptEn: isIndependentInit ? '' : initialTranscriptEn,
      transcriptVi: isIndependentInit ? '' : initialTranscriptVi,
      questions: initialQuestions,
      fillBlankQuestions: currentMethodObj.id === 'listening_fill_blank' && autoFillBlank.length > 0
        ? autoFillBlank
        : initialFillBlankQuestions,
      wordOrderQuestions: autoWordOrder.length > 0
        ? autoWordOrder
        : [
          {
            sentence: 'Welcome to Da Nang, the city of famous bridges in Vietnam.',
            translation: 'Chào mừng đến với Đà Nẵng, thành phố của những cây cầu nổi tiếng tại Việt Nam.',
          },
        ],
      imageChoiceQuestions: blankImageChoiceQuestions,
      speaking: {
        targetText: currentMethodObj.id === 'speaking_shadowing'
          ? initialTranscriptEn
          : (currentMethodObj.id === 'speaking_guided'
            ? initialGuidedSentences.map((s) => s.text).join(' ')
            : (isRoleplayInit
              ? initialRoleplayTurns.map((t) => t.suggestedAnswer || t.question).join(' ')
              : (currentMethodObj.example || ''))),
        maxSeconds: currentMethodObj.id === 'speaking_guided' ? 45 : (isRoleplayInit ? 90 : (isSituationalInit ? 60 : 30)),
        promptQuestion: isRoleplayInit ? initialRoleplayTurns[0].question : (isSituationalInit ? '' : (currentMethodObj.example || '')),
        suggestedAnswer: isRoleplayInit ? initialRoleplayTurns[0].suggestedAnswer : '',
        sentenceFramesText: '',
        keywordsText: isSituationalInit ? '' : (currentMethodObj.id === 'speaking_guided' ? 'orientation, natural ventilation, low-carbon concrete' : 'Dragon Bridge, steel dragon, glass walls, wooden cafe'),
        scenario: isRoleplayInit ? 'Đối thoại nhập vai giữa Bên A (Giảng viên / Khách tham quan) và Bên B (Sinh viên Kiến trúc)' : (isSituationalInit ? '' : 'Thảo luận trong xưởng thiết kế đồ án Kiến trúc'),
        contextVietnamese: isIndependentInit ? '' : initialTranscriptVi,
        sentences: currentMethodObj.id === 'speaking_shadowing'
          ? (autoSplit.length > 0 ? autoSplit : initialShadowingSentences)
          : (currentMethodObj.id === 'speaking_guided' ? initialGuidedSentences : initialShadowingSentences),
        roleplayTurns: initialRoleplayTurns,
      },
    });

    setQuickBlankTools({});
    setFormError(null);
    setIsCreateModalOpen(true);
  }

  // Mở modal sửa bài tập
  function handleOpenEdit(ex) {
    setSelectedExercise(ex);
    const exTopicId = ex.topicId?.id || ex.topicId || '';

    // Chuẩn bị danh sách câu hỏi trắc nghiệm từ exercise hiện tại
    const mappedQuestions = (ex.questions && ex.questions.length > 0)
      ? ex.questions.map((q) => {
        const opts = (q.options && q.options.length > 0) ? [...q.options] : ['', '', '', ''];
        const corr = (q.correctAnswers && q.correctAnswers[0]) ? q.correctAnswers[0] : (opts[0] || '');
        return {
          prompt: q.prompt || '',
          promptVi: q.promptVi || '',
          options: opts,
          correctAnswer: corr,
          correctAnswers: [corr],
          explanation: q.explanation || '',
          includeInChallenge: Boolean(q.includeInChallenge),
        };
      })
      : [
        {
          prompt: '',
          options: ['', '', '', ''],
          correctAnswer: '',
          correctAnswers: [''],
          explanation: '',
          includeInChallenge: false,
        },
      ];

    // Chuẩn bị danh sách câu điền từ từ exercise hiện tại
    const mappedFillBlank = (ex.questions && ex.questions.length > 0)
      ? ex.questions.map((q) => {
        const answers = Array.isArray(q.correctAnswers) && q.correctAnswers.length > 0
          ? q.correctAnswers
          : (q.correctAnswer ? [q.correctAnswer] : []);
        return {
          prompt: q.prompt || '',
          answer: answers.join(', '),
          correctAnswers: answers,
          variants: (q.acceptedVariants || []).join(', '),
          explanation: q.explanation || '',
          includeInChallenge: Boolean(q.includeInChallenge),
        };
      })
      : [
        {
          prompt: 'The main facade of the building uses ___ glass panels.',
          answer: 'tempered',
          variants: 'safety, laminated',
          explanation: '',
          includeInChallenge: false,
        },
      ];

    // Chuẩn bị danh sách câu Shadowing / Guided từ exercise hiện tại
    const mappedSentences = (ex.speaking?.sentences && ex.speaking.sentences.length > 0)
      ? ex.speaking.sentences.map((s, idx) => ({
        sentenceIndex: s.sentenceIndex || idx + 1,
        text: s.text || '',
        translation: s.translation || '',
        hint: s.hint || '',
        keywordsText: Array.isArray(s.keywords) ? s.keywords.join(', ') : (s.keywordsText || ''),
        maxSeconds: s.maxSeconds || (ex.type === 'speaking_guided' ? 20 : 15),
        includeInChallenge: Boolean(s.includeInChallenge),
      }))
      : (ex.speaking?.targetText
        ? ex.speaking.targetText
          .split(/(?<=[.!?])\s+|\n+/)
          .map((t) => t.trim())
          .filter(Boolean)
          .map((t, idx) => ({
            sentenceIndex: idx + 1,
            text: t,
            translation: '',
            hint: '',
            keywordsText: (ex.speaking?.keywords || []).join(', '),
            maxSeconds: ex.type === 'speaking_guided' ? 20 : 15,
          }))
        : (ex.type === 'speaking_guided'
          ? [
            {
              sentenceIndex: 1,
              text: 'The building orientation is designed to maximize natural ventilation and daylight.',
              translation: 'Hướng của tòa nhà được thiết kế để tối đa hóa thông gió tự nhiên và ánh sáng ban ngày.',
              hint: 'Mẫu câu: The [element] is designed to [purpose]...',
              keywordsText: 'orientation, natural ventilation, daylight',
              maxSeconds: 20,
            },
          ]
          : [
            {
              sentenceIndex: 1,
              text: 'The Dragon Bridge is 666 meters long and looks like a steel dragon.',
              translation: 'Cầu Rồng dài 666 mét và trông giống như một con rồng thép.',
              hint: '',
              keywordsText: '',
              maxSeconds: 15,
            },
          ]
        )
      );

    // Chuẩn bị danh sách lượt câu hỏi Roleplay từ exercise hiện tại
    const mappedRoleplayTurns = (ex.speaking?.roleplayTurns && ex.speaking.roleplayTurns.length > 0)
      ? ex.speaking.roleplayTurns.map((t, idx) => {
        const suggested = t.suggestedAnswer || '';
        const defaultPrefix = suggested ? suggested.split(/\s+/).slice(0, 2).join(' ') : 'It is';
        return {
          turnIndex: t.turnIndex || idx + 1,
          role: 'interviewer',
          speaker: t.speaker || 'Bên A • Giảng viên / Khách tham quan',
          question: t.question || t.line || '',
          line: t.line || t.question || '',
          translation: t.translation || '',
          audioUrl: t.audioUrl || '',
          englishPrefix: t.englishPrefix || defaultPrefix,
          vietnameseRest: t.vietnameseRest || t.hint || '',
          hint: t.hint || '',
          suggestedAnswer: suggested,
          keywords: Array.isArray(t.keywords) ? t.keywords : [],
          keywordsText: Array.isArray(t.keywords) ? t.keywords.join(', ') : (t.keywordsText || ''),
          maxSeconds: t.maxSeconds || 30,
        };
      })
      : [
        {
          turnIndex: 1,
          role: 'interviewer',
          speaker: 'Bên A • Giảng viên / Khách tham quan',
          question: ex.speaking?.promptQuestion || 'What is the modern architectural symbol of Da Nang City, and what material is it made of?',
          line: ex.speaking?.promptQuestion || 'What is the modern architectural symbol of Da Nang City, and what material is it made of?',
          translation: 'Biểu tượng kiến trúc hiện đại của thành phố Đà Nẵng là gì, và nó được làm bằng vật liệu gì?',
          audioUrl: '',
          englishPrefix: 'It is',
          vietnameseRest: 'Cầu Rồng với hình tượng con rồng bằng thép màu vàng lớn bắc qua sông Hàn.',
          hint: 'It is ... [Cầu Rồng với hình tượng con rồng bằng thép màu vàng lớn bắc qua sông Hàn.]',
          suggestedAnswer: ex.speaking?.suggestedAnswer || 'It is the Dragon Bridge with a big yellow steel dragon across the Han River.',
          keywords: ['Dragon Bridge', 'yellow steel dragon', 'Han River'],
          keywordsText: 'Dragon Bridge, yellow steel dragon, Han River',
          maxSeconds: 30,
        },
      ];

    // Chuẩn bị danh sách câu nghe & sắp xếp thứ tự từ từ exercise hiện tại
    const mappedWordOrder = (ex.questions && ex.questions.length > 0 && ex.type === 'listening_word_order')
      ? ex.questions.map((q) => {
        const tokens = Array.isArray(q.correctAnswers) && q.correctAnswers.length > 0
          ? q.correctAnswers
          : (q.prompt || '').replace(/[.!?]+$/, '').trim().split(/\s+/).filter(Boolean);
        const sentenceText = (q.prompt && !q.prompt.includes('___'))
          ? q.prompt
          : `${tokens.join(' ')}.`;
        const viText = (q.promptVi || q.explanation || '').replace(/^Dịch nghĩa:\s*/i, '').trim();
        return {
          sentence: sentenceText,
          translation: viText,
          includeInChallenge: Boolean(q.includeInChallenge),
        };
      })
      : generateWordOrderQuestionsFromTranscript(
        ex.transcriptEn || ex.transcript || 'Welcome to Da Nang, the city of famous bridges in Vietnam.',
        ex.transcriptVi || 'Chào mừng đến với Đà Nẵng, thành phố của những cây cầu nổi tiếng tại Việt Nam.'
      );

    // Chuẩn bị danh sách câu nghe & chọn hình đúng từ exercise hiện tại
    const mappedImageChoice = (ex.questions && ex.questions.length > 0 && ex.type === 'listening_image_choice')
      ? ex.questions.map((q) => {
        const rawOpts = Array.isArray(q.options) && q.options.length >= 2
          ? q.options
          : IMAGE_CHOICE_GALLERY.slice(0, 4);
        const normOpts = rawOpts.slice(0, 4).map((opt, idx) => {
          const letter = String.fromCharCode(65 + idx);
          if (typeof opt === 'string') {
            return {
              id: letter,
              label: `Option ${letter}`,
              labelVi: `Hình ${letter}`,
              imageUrl: opt,
            };
          }
          return {
            id: String(opt?.id || letter).toUpperCase(),
            label: opt?.label || opt?.en || opt?.text || `Option ${letter}`,
            labelVi: opt?.labelVi || opt?.vi || '',
            imageUrl: opt?.imageUrl || opt?.image || IMAGE_CHOICE_GALLERY[idx % IMAGE_CHOICE_GALLERY.length].imageUrl,
          };
        });
        let corrId = String(q.correctOptionId || '').toUpperCase();
        if (!corrId || !normOpts.some((o) => o.id === corrId)) {
          const corrArr = Array.isArray(q.correctAnswers) ? q.correctAnswers : [];
          const foundOpt = normOpts.find((o) =>
            corrArr.some((c) => String(c).toUpperCase() === o.id || c === o.label || c === o.imageUrl)
          );
          corrId = foundOpt ? foundOpt.id : 'A';
        }
        return {
          prompt: q.prompt || '',
          promptVi: q.promptVi || '',
          questionText: q.questionText || 'Hình ảnh nào minh họa đúng chỉ dẫn / mô tả bạn vừa nghe?',
          audioUrl: q.audioUrl || '',
          correctOptionId: corrId,
          explanation: q.explanation || '',
          options: normOpts,
        };
      })
      : generateImageChoiceQuestionsFromTranscript(
        ex.transcriptEn || ex.transcript || '',
        ex.transcriptVi || ''
      );

    const isEditRoleplay = (ex.type || currentMethodObj.id) === 'speaking_roleplay';
    const isEditSituational = (ex.type || currentMethodObj.id) === 'speaking_situational';
    const isEditIndependent = isEditRoleplay || isEditSituational || (ex.type || currentMethodObj.id) === 'listening_image_choice';
    setFormData({
      lessonId: ex.lessonId || '',
      topicId: exTopicId,
      title: ex.title || '',
      titleVi: ex.titleVi || '',
      type: ex.type || currentMethodObj.id,
      instructions: ex.instructions || '',
      status: ex.status || 'draft',
      order: ex.order || 0,
      cefrLevel: ex.cefrLevel || 'A1',
      audioUrl: isEditIndependent ? '' : (ex.audioUrl || ''),
      transcriptEn: isEditIndependent ? '' : (ex.transcriptEn || ex.transcript || ''),
      transcriptVi: isEditIndependent ? '' : (ex.transcriptVi || ''),
      questions: mappedQuestions,
      fillBlankQuestions: mappedFillBlank,
      wordOrderQuestions: mappedWordOrder,
      imageChoiceQuestions: mappedImageChoice.length > 0 ? mappedImageChoice : getImageChoicePresetTemplate('directions'),
      speaking: {
        targetText: ex.speaking?.targetText || '',
        maxSeconds: ex.speaking?.maxSeconds || 30,
        promptQuestion: ex.speaking?.promptQuestion || '',
        suggestedAnswer: ex.speaking?.suggestedAnswer || '',
        keywordsText: (ex.speaking?.keywords || []).join(', '),
        sentenceFramesText: Array.isArray(ex.speaking?.sentenceFrames) ? ex.speaking.sentenceFrames.join('\n') : '',
        scenario: ex.speaking?.scenario || (isEditRoleplay ? 'Đối thoại nhập vai giữa Bên A (Giảng viên / Khách tham quan) và Bên B (Sinh viên Kiến trúc)' : ''),
        contextVietnamese: isEditRoleplay ? '' : (ex.speaking?.contextVietnamese || ''),
        sentences: mappedSentences,
        roleplayTurns: mappedRoleplayTurns.slice(0, 10),
      },
    });

    setQuickBlankTools({});
    setFormError(null);
    setIsEditModalOpen(true);
  }

  // --- Handlers cho câu hỏi trắc nghiệm (MCQ) ---
  function handleAddMcqQuestion() {
    setFormData((prev) => ({
      ...prev,
      questions: [
        ...prev.questions,
        {
          prompt: '',
          options: ['', '', '', ''],
          correctAnswer: '',
          correctAnswers: [''],
          explanation: '',
        },
      ],
    }));
  }

  function handleRemoveMcqQuestion(qIdx) {
    if (formData.questions.length <= 1) return;
    setFormData((prev) => ({
      ...prev,
      questions: prev.questions.filter((_, idx) => idx !== qIdx),
    }));
  }

  function handleMoveMcqQuestion(qIdx, direction) {
    const targetIdx = qIdx + direction;
    if (targetIdx < 0 || targetIdx >= formData.questions.length) return;
    setFormData((prev) => {
      const qs = [...prev.questions];
      const temp = qs[qIdx];
      qs[qIdx] = qs[targetIdx];
      qs[targetIdx] = temp;
      return { ...prev, questions: qs };
    });
  }

  function handleUpdateMcqPrompt(qIdx, val) {
    setFormData((prev) => {
      const qs = [...prev.questions];
      qs[qIdx] = { ...qs[qIdx], prompt: val };
      return { ...prev, questions: qs };
    });
  }

  function handleUpdateMcqPromptVi(qIdx, val) {
    setFormData((prev) => {
      const qs = [...prev.questions];
      qs[qIdx] = { ...qs[qIdx], promptVi: val };
      return { ...prev, questions: qs };
    });
  }

  function handleUpdateMcqOption(qIdx, optIdx, val) {
    setFormData((prev) => {
      const qs = [...prev.questions];
      const targetQ = { ...qs[qIdx] };
      const opts = [...(targetQ.options || [])];
      const oldVal = opts[optIdx];
      opts[optIdx] = val;

      let newCorrect = targetQ.correctAnswer;
      if (newCorrect === oldVal && oldVal !== '') {
        newCorrect = val;
      }
      targetQ.options = opts;
      targetQ.correctAnswer = newCorrect;
      targetQ.correctAnswers = [newCorrect];
      qs[qIdx] = targetQ;
      return { ...prev, questions: qs };
    });
  }

  function handleSelectMcqCorrectAnswer(qIdx, optionVal) {
    setFormData((prev) => {
      const qs = [...prev.questions];
      qs[qIdx] = {
        ...qs[qIdx],
        correctAnswer: optionVal,
        correctAnswers: [optionVal],
      };
      return { ...prev, questions: qs };
    });
  }

  function handleAddMcqOption(qIdx) {
    setFormData((prev) => {
      const qs = [...prev.questions];
      const targetQ = { ...qs[qIdx] };
      if ((targetQ.options || []).length >= 6) return prev;
      targetQ.options = [...(targetQ.options || []), ''];
      qs[qIdx] = targetQ;
      return { ...prev, questions: qs };
    });
  }

  function handleRemoveMcqOption(qIdx, optIdx) {
    setFormData((prev) => {
      const qs = [...prev.questions];
      const targetQ = { ...qs[qIdx] };
      if ((targetQ.options || []).length <= 2) return prev;
      const removedVal = targetQ.options[optIdx];
      const opts = targetQ.options.filter((_, i) => i !== optIdx);
      let newCorrect = targetQ.correctAnswer;
      if (newCorrect === removedVal) {
        newCorrect = opts[0] || '';
      }
      targetQ.options = opts;
      targetQ.correctAnswer = newCorrect;
      targetQ.correctAnswers = [newCorrect];
      qs[qIdx] = targetQ;
      return { ...prev, questions: qs };
    });
  }

  function handleUpdateMcqExplanation(qIdx, val) {
    setFormData((prev) => {
      const qs = [...prev.questions];
      qs[qIdx] = { ...qs[qIdx], explanation: val };
      return { ...prev, questions: qs };
    });
  }

  // --- Handlers cho bài tập điền từ còn thiếu (Fill in the Blanks) ---
  function handleAddFillBlankQuestion() {
    setFormData((prev) => ({
      ...prev,
      fillBlankQuestions: [
        ...prev.fillBlankQuestions,
        {
          prompt: '',
          answer: '',
          variants: '',
          explanation: '',
        },
      ],
    }));
  }

  function handleRemoveFillBlankQuestion(fbIdx) {
    if (formData.fillBlankQuestions.length <= 1) return;
    setFormData((prev) => ({
      ...prev,
      fillBlankQuestions: prev.fillBlankQuestions.filter((_, idx) => idx !== fbIdx),
    }));
  }

  function handleMoveFillBlankQuestion(fbIdx, direction) {
    const targetIdx = fbIdx + direction;
    if (targetIdx < 0 || targetIdx >= formData.fillBlankQuestions.length) return;
    setFormData((prev) => {
      const list = [...prev.fillBlankQuestions];
      const temp = list[fbIdx];
      list[fbIdx] = list[targetIdx];
      list[targetIdx] = temp;
      return { ...prev, fillBlankQuestions: list };
    });
  }

  function handleUpdateFillBlank(fbIdx, field, val) {
    setFormData((prev) => {
      const list = [...prev.fillBlankQuestions];
      list[fbIdx] = { ...list[fbIdx], [field]: val };
      return { ...prev, fillBlankQuestions: list };
    });
  }

  function handleInsertBlankPlaceholder(fbIdx) {
    setFormData((prev) => {
      const list = [...prev.fillBlankQuestions];
      const currentPrompt = list[fbIdx]?.prompt || '';
      const separator = currentPrompt.endsWith(' ') || currentPrompt.length === 0 ? '' : ' ';
      list[fbIdx] = {
        ...list[fbIdx],
        prompt: `${currentPrompt}${separator}___`,
      };
      return { ...prev, fillBlankQuestions: list };
    });
  }

  function reconstructFullSentence(promptText, answerText) {
    const prompt = String(promptText || '');
    const answers = String(answerText || '')
      .split(',')
      .map((s) => s.trim())
      .filter(Boolean);
    if (!prompt.includes('___') || answers.length === 0) return prompt;
    let idx = 0;
    return prompt.replace(/_{2,}/g, () => {
      const replacement = answers[idx];
      idx += 1;
      return replacement || '___';
    });
  }

  function toggleQuickBlankTool(fbIdx) {
    const currentItem = formData.fillBlankQuestions[fbIdx] || {};
    const reconstructed = reconstructFullSentence(currentItem.prompt, currentItem.answer);
    setQuickBlankTools((prev) => {
      const nextOpen = !prev[fbIdx]?.isOpen;
      return {
        ...prev,
        [fbIdx]: {
          isOpen: nextOpen,
          fullSentence: nextOpen
            ? (reconstructed || prev[fbIdx]?.fullSentence || '')
            : (prev[fbIdx]?.fullSentence || reconstructed),
          wordToBlank: nextOpen
            ? (currentItem.answer || prev[fbIdx]?.wordToBlank || '')
            : (prev[fbIdx]?.wordToBlank || ''),
          error: null,
        },
      };
    });
  }

  function handleApplyQuickBlank(fbIdx) {
    const tool = quickBlankTools[fbIdx];
    const sentence = String(tool?.fullSentence || '').trim();
    const rawTargets = String(tool?.wordToBlank || '')
      .split(/[,;]+/)
      .map((w) => w.trim())
      .filter(Boolean);

    if (!sentence || rawTargets.length === 0) {
      setQuickBlankTools((prev) => ({
        ...prev,
        [fbIdx]: {
          ...prev[fbIdx],
          error: 'Vui lòng nhập đầy đủ "Câu hoàn chỉnh" và ít nhất 1 từ/cụm từ cần đục lỗ.',
        },
      }));
      return;
    }

    // Tìm vị trí từng từ/cụm từ trong câu hoàn chỉnh (không phân biệt hoa thường)
    const lowerSentence = sentence.toLowerCase();
    const matches = [];
    const usedRanges = [];

    for (const target of rawTargets) {
      const escaped = target.replace(/[-/\\^$*+?.()|[\]{}]/g, '\\$&');
      const regex = new RegExp(escaped, 'gi');
      let foundMatch = null;
      let m;
      while ((m = regex.exec(sentence)) !== null) {
        const start = m.index;
        const end = start + m[0].length;
        const overlaps = usedRanges.some((r) => !(end <= r.start || start >= r.end));
        if (!overlaps) {
          foundMatch = { start, end, text: m[0] };
          break;
        }
      }

      if (!foundMatch) {
        const hint = sentence.includes('___')
          ? ' (Lưu ý: ô "Câu hoàn chỉnh" vẫn còn dấu ___ — hãy điền câu đầy đủ chữ gốc trước khi áp dụng).'
          : '';
        setQuickBlankTools((prev) => ({
          ...prev,
          [fbIdx]: {
            ...prev[fbIdx],
            error: `Không tìm thấy "${target}" trong câu hoàn chỉnh.${hint}`,
          },
        }));
        return;
      }

      usedRanges.push({ start: foundMatch.start, end: foundMatch.end });
      matches.push(foundMatch);
    }

    // Sắp xếp theo thứ tự xuất hiện từ trái sang phải trong câu để đáp án khớp đúng thứ tự chỗ trống
    matches.sort((a, b) => a.start - b.start);

    let newPrompt = '';
    let cursor = 0;
    const orderedAnswers = [];
    for (const match of matches) {
      newPrompt += sentence.slice(cursor, match.start) + '___';
      orderedAnswers.push(match.text.trim());
      cursor = match.end;
    }
    newPrompt += sentence.slice(cursor);

    setFormError(null);
    handleUpdateFillBlank(fbIdx, 'prompt', newPrompt);
    handleUpdateFillBlank(fbIdx, 'answer', orderedAnswers.join(', '));

    setQuickBlankTools((prev) => ({
      ...prev,
      [fbIdx]: {
        ...prev[fbIdx],
        fullSentence: sentence,
        wordToBlank: orderedAnswers.join(', '),
        error: null,
        isOpen: false,
      },
    }));
  }

  // ==================== BỘ TỪ KHÓA & BỘ LỌC ĐỤC LỖ TỰ ĐỘNG (FILL BLANKS) ====================
  const FILL_BLANK_STOP_WORDS = new Set([
    'the', 'a', 'an', 'is', 'are', 'was', 'were', 'be', 'been', 'being',
    'have', 'has', 'had', 'do', 'does', 'did', 'shall', 'will', 'should', 'would',
    'may', 'might', 'must', 'can', 'could', 'and', 'but', 'or', 'nor', 'so', 'yet',
    'in', 'on', 'at', 'to', 'for', 'with', 'by', 'about', 'against', 'between',
    'into', 'through', 'during', 'before', 'after', 'above', 'below', 'from', 'up',
    'down', 'of', 'off', 'over', 'under', 'again', 'further', 'then', 'once', 'here',
    'there', 'when', 'where', 'why', 'how', 'all', 'any', 'both', 'each', 'few',
    'more', 'most', 'other', 'some', 'such', 'no', 'not', 'only', 'own', 'same',
    'than', 'too', 'very', 's', 't', 'just', 'don', 'now', 'it', 'its', "it's",
    'this', 'that', 'these', 'those', 'i', 'you', 'he', 'she', 'we', 'they',
    'me', 'him', 'her', 'us', 'them', 'my', 'your', 'his', 'their', 'our',
    'also', 'like', 'help', 'every'
  ]);

  const ARCHITECTURE_KEY_TERMS = new Set([
    'bridge', 'bridges', 'dragon', 'steel', 'river', 'pedestrian', 'cable', 'cables',
    'tower', 'towers', 'concrete', 'meters', 'famous', 'degrees', 'ships', 'symbols',
    'design', 'structure', 'structures', 'modern', 'historic', 'arches', 'arch',
    'yellow', 'night', 'pass', 'fire', 'water', 'breathes', 'swing', 'longest',
    'suspension', 'facade', 'foundation', 'column', 'columns', 'beam', 'beams',
    'sustainable', 'materials', 'daylight', 'studio', 'exhibition', 'louvers',
    'orientation', 'ventilation', 'wood', 'glass', 'stone', 'brick', 'scale', 'model',
    'vietnam', 'da', 'nang', 'han', 'first', 'central'
  ]);

  // Tự động phân tích bản Transcript tiếng Anh, tách từng câu và đục 1 đến 2 chỗ trống cho sinh viên điền
  function generateFillBlankQuestionsFromTranscript(rawEn, rawVi) {
    if (!rawEn || !rawEn.trim()) return [];

    const rawSentences = rawEn
      .split(/(?<=[.!?])\s+|\n+/)
      .map((s) => s.trim())
      .filter((s) => s.length > 0);

    const rawViSentences = (rawVi || '')
      .split(/(?<=[.!?])\s+|\n+/)
      .map((s) => s.trim())
      .filter((s) => s.length > 0);

    return rawSentences.map((sentence, idx) => {
      let cleanSentence = sentence;
      let speaker = '';
      const colonIdx = sentence.indexOf(':');
      if (colonIdx > 0 && colonIdx < 20) {
        speaker = sentence.substring(0, colonIdx + 1);
        cleanSentence = sentence.substring(colonIdx + 1).trim();
      }

      const tokens = cleanSentence.split(/\s+/);
      const candidates = [];

      tokens.forEach((token, tIdx) => {
        const cleanWord = token.replace(/^[^\w]+|[^\w]+$/g, '');
        const lower = cleanWord.toLowerCase();

        if (cleanWord.length >= 3 && !FILL_BLANK_STOP_WORDS.has(lower)) {
          let score = cleanWord.length;
          if (ARCHITECTURE_KEY_TERMS.has(lower)) {
            score += 20; // Ưu tiên hàng đầu từ khóa chuyên ngành kiến trúc / bối cảnh chủ đề
          }
          candidates.push({
            tokenIndex: tIdx,
            originalToken: token,
            word: cleanWord,
            lower,
            score,
          });
        }
      });

      candidates.sort((a, b) => b.score - a.score);

      // Chọn 1 đến 2 từ cần đục lỗ (nếu câu đủ dài và có >= 2 ứng viên cách nhau thì đục 2 từ)
      const selectedTokens = [];
      if (candidates.length >= 2 && tokens.length >= 7) {
        selectedTokens.push(candidates[0]);
        const second = candidates.slice(1).find((c) => Math.abs(c.tokenIndex - candidates[0].tokenIndex) > 1) || candidates[1];
        if (second) {
          selectedTokens.push(second);
        }
      } else if (candidates.length >= 1) {
        selectedTokens.push(candidates[0]);
      } else if (tokens.length > 0) {
        const midIdx = Math.floor(tokens.length / 2);
        selectedTokens.push({
          tokenIndex: midIdx,
          originalToken: tokens[midIdx],
          word: tokens[midIdx].replace(/^[^\w]+|[^\w]+$/g, ''),
          lower: tokens[midIdx].toLowerCase(),
          score: 1,
        });
      }

      selectedTokens.sort((a, b) => a.tokenIndex - b.tokenIndex);

      const newTokens = [...tokens];
      const answers = [];

      selectedTokens.forEach((sel) => {
        const token = newTokens[sel.tokenIndex];
        const leadingPunct = token.match(/^[^\w]+/)?.[0] || '';
        const trailingPunct = token.match(/[^\w]+$/)?.[0] || '';
        newTokens[sel.tokenIndex] = `${leadingPunct}___${trailingPunct}`;
        answers.push(sel.word);
      });

      const promptWithBlanks = (speaker ? `${speaker} ` : '') + newTokens.join(' ');
      const viTrans = rawViSentences[idx] || '';

      return {
        prompt: promptWithBlanks,
        answer: answers.join(', '),
        correctAnswers: answers,
        variants: '',
        explanation: viTrans ? `Dịch nghĩa: ${viTrans}` : '',
      };
    });
  }

  function handleAutoSplitTranscriptToFillBlank() {
    const rawEn = formData.transcriptEn || '';
    if (!rawEn.trim()) {
      setFormError('Vui lòng nhập hoặc chọn bài học có bản Transcript tiếng Anh trước khi bấm Tách câu tự động.');
      return;
    }

    const newFillBlank = generateFillBlankQuestionsFromTranscript(rawEn, formData.transcriptVi);
    if (newFillBlank.length === 0) {
      setFormError('Không tìm thấy câu hợp lệ trong bản Transcript để tạo chỗ trống.');
      return;
    }

    setFormData((prev) => ({
      ...prev,
      fillBlankQuestions: newFillBlank,
    }));

    setActionSuccess(`✨ Đã tự động tách thành ${newFillBlank.length} câu điền từ (1-2 chỗ trống/câu) từ Transcript bài nghe!`);
    setTimeout(() => setActionSuccess(null), 3500);
  }

  // ==================== BỘ TÁCH CÂU & TẠO Ô TỪ TỰ ĐỘNG CHO BÀI NGHE & SẮP XẾP THỨ TỰ TỪ ====================
  function tokenizeWordOrderSentence(rawSentence) {
    const clean = String(rawSentence || '')
      .trim()
      .replace(/^[A-Za-z0-9_ ]{1,18}:\s*/, '') // Bỏ nhãn người nói nếu có
      .replace(/[.!?]+$/, '')
      .trim();
    if (!clean) return [];
    return clean.split(/\s+/).filter(Boolean);
  }

  function generateWordOrderQuestionsFromTranscript(rawEn, rawVi) {
    if (!rawEn || !rawEn.trim()) return [];
    const rawSentences = rawEn
      .split(/(?<=[.!?])\s+|\n+/)
      .map((s) => s.trim())
      .filter((s) => s.length > 0);

    const rawViSentences = (rawVi || '')
      .split(/(?<=[.!?])\s+|\n+/)
      .map((s) => s.trim())
      .filter((s) => s.length > 0);

    return rawSentences.map((sentence, idx) => ({
      sentence,
      translation: rawViSentences[idx] || '',
    }));
  }

  function handleAutoSplitTranscriptToWordOrder() {
    const rawEn = formData.transcriptEn || '';
    if (!rawEn.trim()) {
      setFormError('Vui lòng nhập hoặc chọn bài học có bản Transcript tiếng Anh trước khi bấm Tách câu tự động.');
      return;
    }

    const newWordOrder = generateWordOrderQuestionsFromTranscript(rawEn, formData.transcriptVi);
    if (newWordOrder.length === 0) {
      setFormError('Không tìm thấy câu hợp lệ trong bản Transcript để tạo bài sắp xếp từ.');
      return;
    }

    setFormData((prev) => ({
      ...prev,
      wordOrderQuestions: newWordOrder,
    }));

    setActionSuccess(`✨ Đã tự động tách thành ${newWordOrder.length} câu nghe & sắp xếp thứ tự từ từ Transcript!`);
    setTimeout(() => setActionSuccess(null), 3500);
  }

  function handleAddWordOrderQuestion() {
    setFormData((prev) => ({
      ...prev,
      wordOrderQuestions: [
        ...(prev.wordOrderQuestions || []),
        {
          sentence: '',
          translation: '',
        },
      ],
    }));
  }

  function handleRemoveWordOrderQuestion(woIdx) {
    if ((formData.wordOrderQuestions || []).length <= 1) return;
    setFormData((prev) => ({
      ...prev,
      wordOrderQuestions: prev.wordOrderQuestions.filter((_, idx) => idx !== woIdx),
    }));
  }

  function handleMoveWordOrderQuestion(woIdx, direction) {
    const list = formData.wordOrderQuestions || [];
    const targetIdx = woIdx + direction;
    if (targetIdx < 0 || targetIdx >= list.length) return;
    setFormData((prev) => {
      const next = [...(prev.wordOrderQuestions || [])];
      const temp = next[woIdx];
      next[woIdx] = next[targetIdx];
      next[targetIdx] = temp;
      return { ...prev, wordOrderQuestions: next };
    });
  }

  function handleUpdateWordOrderQuestion(woIdx, field, val) {
    setFormData((prev) => {
      const next = [...(prev.wordOrderQuestions || [])];
      next[woIdx] = { ...next[woIdx], [field]: val };
      return { ...prev, wordOrderQuestions: next };
    });
  }

  // ==================== BỘ TÁCH CÂU & TẠO PHƯƠNG ÁN HÌNH ẢNH CHO BÀI NGHE CHỌN HÌNH (LISTENING IMAGE CHOICE) ====================
  function getImageChoicePresetTemplate(templateType = 'directions') {
    if (templateType === 'description') {
      return [
        {
          prompt: 'This bridge across the Han River looks amazing, especially its golden steel arches.',
          promptVi: 'Cây cầu bắc qua sông Hàn này trông tuyệt đẹp, đặc biệt là hệ vòm thép màu vàng.',
          questionText: 'Hình ảnh nào khớp với mô tả kiến trúc vòm thép màu vàng bắc qua sông Hàn?',
          audioUrl: '',
          correctOptionId: 'A',
          explanation: 'Trong đoạn nghe mô tả hệ vòm thép màu vàng của Cầu Rồng bắc qua sông Hàn — tương ứng hình A.',
          options: [
            {
              id: 'A',
              label: IMAGE_CHOICE_GALLERY[0].label,
              labelVi: IMAGE_CHOICE_GALLERY[0].labelVi,
              imageUrl: IMAGE_CHOICE_GALLERY[0].imageUrl,
            },
            {
              id: 'B',
              label: IMAGE_CHOICE_GALLERY[7].label,
              labelVi: IMAGE_CHOICE_GALLERY[7].labelVi,
              imageUrl: IMAGE_CHOICE_GALLERY[7].imageUrl,
            },
            {
              id: 'C',
              label: IMAGE_CHOICE_GALLERY[4].label,
              labelVi: IMAGE_CHOICE_GALLERY[4].labelVi,
              imageUrl: IMAGE_CHOICE_GALLERY[4].imageUrl,
            },
            {
              id: 'D',
              label: IMAGE_CHOICE_GALLERY[8].label,
              labelVi: IMAGE_CHOICE_GALLERY[8].labelVi,
              imageUrl: IMAGE_CHOICE_GALLERY[8].imageUrl,
            },
          ],
        },
        {
          prompt: 'Look at the green garden and wooden louvers of this cafe overlooking Son Tra Peninsula.',
          promptVi: 'Nhìn khu vườn xanh và hệ lam gỗ của quán cà phê này nhìn ra bán đảo Sơn Trà xem.',
          questionText: 'Hình ảnh nào minh họa không gian quán cà phê có khu vườn xanh và hệ lam gỗ?',
          audioUrl: '',
          correctOptionId: 'C',
          explanation: 'Câu nghe mô tả khu vườn xanh và hệ lam gỗ thoáng mát của quán cà phê — tương ứng hình C.',
          options: [
            {
              id: 'A',
              label: IMAGE_CHOICE_GALLERY[2].label,
              labelVi: IMAGE_CHOICE_GALLERY[2].labelVi,
              imageUrl: IMAGE_CHOICE_GALLERY[2].imageUrl,
            },
            {
              id: 'B',
              label: IMAGE_CHOICE_GALLERY[6].label,
              labelVi: IMAGE_CHOICE_GALLERY[6].labelVi,
              imageUrl: IMAGE_CHOICE_GALLERY[6].imageUrl,
            },
            {
              id: 'C',
              label: IMAGE_CHOICE_GALLERY[5].label,
              labelVi: IMAGE_CHOICE_GALLERY[5].labelVi,
              imageUrl: IMAGE_CHOICE_GALLERY[5].imageUrl,
            },
            {
              id: 'D',
              label: IMAGE_CHOICE_GALLERY[9].label,
              labelVi: IMAGE_CHOICE_GALLERY[9].labelVi,
              imageUrl: IMAGE_CHOICE_GALLERY[9].imageUrl,
            },
          ],
        },
      ];
    }

    // Mặc định: Chủ đề Chỉ đường (Directions)
    return [
      {
        prompt: 'From the Cham Museum, walk straight across the Dragon Bridge towards the east coast.',
        promptVi: 'Từ Bảo tàng Điêu khắc Chăm, bạn đi thẳng qua Cầu Rồng về hướng bờ biển phía đông.',
        questionText: 'Hình ảnh nào minh họa đúng chỉ dẫn đi thẳng qua Cầu Rồng?',
        audioUrl: '',
        correctOptionId: 'A',
        explanation: 'Lan chỉ đường đi thẳng qua Cầu Rồng về hướng bờ biển phía đông — tương ứng hình A.',
        options: [
          {
            id: 'A',
            label: IMAGE_CHOICE_GALLERY[0].label,
            labelVi: IMAGE_CHOICE_GALLERY[0].labelVi,
            imageUrl: IMAGE_CHOICE_GALLERY[0].imageUrl,
          },
          {
            id: 'B',
            label: IMAGE_CHOICE_GALLERY[9].label,
            labelVi: IMAGE_CHOICE_GALLERY[9].labelVi,
            imageUrl: IMAGE_CHOICE_GALLERY[9].imageUrl,
          },
          {
            id: 'C',
            label: IMAGE_CHOICE_GALLERY[8].label,
            labelVi: IMAGE_CHOICE_GALLERY[8].labelVi,
            imageUrl: IMAGE_CHOICE_GALLERY[8].imageUrl,
          },
          {
            id: 'D',
            label: IMAGE_CHOICE_GALLERY[6].label,
            labelVi: IMAGE_CHOICE_GALLERY[6].labelVi,
            imageUrl: IMAGE_CHOICE_GALLERY[6].imageUrl,
          },
        ],
      },
      {
        prompt: 'It takes just five minutes by taxi along Vo Van Kiet Street to reach My Khe Beach.',
        promptVi: 'Chỉ mất 5 phút đi bằng taxi dọc theo đường Võ Văn Kiệt để ra tới biển Mỹ Khê.',
        questionText: 'Phương tiện và tuyến đường nào được nhắc đến trong chỉ dẫn?',
        audioUrl: '',
        correctOptionId: 'B',
        explanation: 'Câu nghe nhắc đến việc di chuyển bằng taxi dọc đại lộ Võ Văn Kiệt — khớp với hình B.',
        options: [
          {
            id: 'A',
            label: IMAGE_CHOICE_GALLERY[3].label,
            labelVi: IMAGE_CHOICE_GALLERY[3].labelVi,
            imageUrl: IMAGE_CHOICE_GALLERY[3].imageUrl,
          },
          {
            id: 'B',
            label: IMAGE_CHOICE_GALLERY[2].label,
            labelVi: IMAGE_CHOICE_GALLERY[2].labelVi,
            imageUrl: IMAGE_CHOICE_GALLERY[2].imageUrl,
          },
          {
            id: 'C',
            label: IMAGE_CHOICE_GALLERY[4].label,
            labelVi: IMAGE_CHOICE_GALLERY[4].labelVi,
            imageUrl: IMAGE_CHOICE_GALLERY[4].imageUrl,
          },
          {
            id: 'D',
            label: IMAGE_CHOICE_GALLERY[8].label,
            labelVi: IMAGE_CHOICE_GALLERY[8].labelVi,
            imageUrl: IMAGE_CHOICE_GALLERY[8].imageUrl,
          },
        ],
      },
      {
        prompt: 'You will see the blue ocean of My Khe Beach right ahead!',
        promptVi: 'Bạn sẽ nhìn thấy biển xanh Mỹ Khê ngay phía trước!',
        questionText: 'Điểm đến cuối cùng hiện ra ở phía trước theo lời chỉ đường là hình nào?',
        audioUrl: '',
        correctOptionId: 'C',
        explanation: 'Điểm đến cuối lộ trình là biển xanh cát trắng Mỹ Khê — tương ứng hình C.',
        options: [
          {
            id: 'A',
            label: IMAGE_CHOICE_GALLERY[7].label,
            labelVi: IMAGE_CHOICE_GALLERY[7].labelVi,
            imageUrl: IMAGE_CHOICE_GALLERY[7].imageUrl,
          },
          {
            id: 'B',
            label: IMAGE_CHOICE_GALLERY[6].label,
            labelVi: IMAGE_CHOICE_GALLERY[6].labelVi,
            imageUrl: IMAGE_CHOICE_GALLERY[6].imageUrl,
          },
          {
            id: 'C',
            label: IMAGE_CHOICE_GALLERY[1].label,
            labelVi: IMAGE_CHOICE_GALLERY[1].labelVi,
            imageUrl: IMAGE_CHOICE_GALLERY[1].imageUrl,
          },
          {
            id: 'D',
            label: IMAGE_CHOICE_GALLERY[9].label,
            labelVi: IMAGE_CHOICE_GALLERY[9].labelVi,
            imageUrl: IMAGE_CHOICE_GALLERY[9].imageUrl,
          },
        ],
      },
    ];
  }

  function matchGalleryItemForSentence(sentenceText, fallbackIdx = 0) {
    const lower = String(sentenceText || '').toLowerCase();
    if (lower.includes('beach') || lower.includes('ocean') || lower.includes('sea') || lower.includes('coast')) {
      return IMAGE_CHOICE_GALLERY[1]; // mykhe_beach
    }
    if (lower.includes('taxi') || lower.includes('street') || lower.includes('avenue') || lower.includes('minutes')) {
      return IMAGE_CHOICE_GALLERY[2]; // taxi_avenue
    }
    if (lower.includes('bridge') || lower.includes('dragon') || lower.includes('arch') || lower.includes('river')) {
      return IMAGE_CHOICE_GALLERY[0]; // dragon_bridge
    }
    if (lower.includes('museum') || lower.includes('cham') || lower.includes('sculpture')) {
      return IMAGE_CHOICE_GALLERY[3]; // cham_museum
    }
    if (lower.includes('louver') || lower.includes('garden') || lower.includes('cool')) {
      return IMAGE_CHOICE_GALLERY[5]; // tropical_cafe
    }
    if (lower.includes('coffee') || lower.includes('cafe') || lower.includes('terrace')) {
      return IMAGE_CHOICE_GALLERY[4]; // garden_cafe
    }
    if (lower.includes('architecture') || lower.includes('student') || lower.includes('studio') || lower.includes('design')) {
      return IMAGE_CHOICE_GALLERY[6]; // arch_studio
    }
    return IMAGE_CHOICE_GALLERY[fallbackIdx % IMAGE_CHOICE_GALLERY.length];
  }

  function generateImageChoiceQuestionsFromTranscript(rawEn, rawVi) {
    if (!rawEn || !rawEn.trim()) return [];
    const rawSentences = rawEn
      .split(/(?<=[.!?])\s+|\n+/)
      .map((s) => s.trim())
      .filter((s) => s.length > 0);

    const rawViSentences = (rawVi || '')
      .split(/(?<=[.!?])\s+|\n+/)
      .map((s) => s.trim())
      .filter((s) => s.length > 0);

    return rawSentences.slice(0, 6).map((sentence, idx) => {
      const cleanPrompt = sentence.replace(/^[A-Za-z0-9_ ]{1,18}:\s*/, '').trim();
      const viTrans = (rawViSentences[idx] || '').replace(/^[A-Za-z0-9_À-ỹ ]{1,18}:\s*/, '').trim();
      const matchedGallery = matchGalleryItemForSentence(cleanPrompt, idx);
      const distractors = IMAGE_CHOICE_GALLERY.filter((g) => g.key !== matchedGallery.key);

      const correctSlotIdx = idx % 4;
      const letters = ['A', 'B', 'C', 'D'];
      let dPtr = (idx * 2) % distractors.length;

      const options = letters.map((letter, optIdx) => {
        if (optIdx === correctSlotIdx) {
          return {
            id: letter,
            label: matchedGallery.label,
            labelVi: matchedGallery.labelVi,
            imageUrl: matchedGallery.imageUrl,
          };
        }
        const dItem = distractors[dPtr % distractors.length];
        dPtr++;
        return {
          id: letter,
          label: dItem.label,
          labelVi: dItem.labelVi,
          imageUrl: dItem.imageUrl,
        };
      });

      const correctLetter = letters[correctSlotIdx];
      return {
        prompt: cleanPrompt,
        promptVi: viTrans,
        questionText: 'Hình ảnh nào minh họa đúng chỉ dẫn / mô tả bạn vừa nghe?',
        audioUrl: '',
        correctOptionId: correctLetter,
        explanation: viTrans
          ? `Nội dung câu nghe: "${cleanPrompt}" (${viTrans}) — khớp với hình ${correctLetter}.`
          : `Nội dung câu nghe khớp với hình ${correctLetter} (${matchedGallery.labelVi}).`,
        options,
      };
    });
  }

  function handleAutoSplitTranscriptToImageChoice() {
    const rawEn = formData.transcriptEn || '';
    if (!rawEn.trim()) {
      setFormError('Vui lòng nhập hoặc chọn chủ đề có bản Transcript tiếng Anh trước khi tách câu tự động.');
      return;
    }

    const generated = generateImageChoiceQuestionsFromTranscript(rawEn, formData.transcriptVi);
    if (generated.length === 0) {
      setFormError('Không tìm thấy câu hợp lệ trong bản Transcript.');
      return;
    }

    setFormData((prev) => ({
      ...prev,
      imageChoiceQuestions: generated,
    }));

    setActionSuccess(`✨ Đã tự động tạo ${generated.length} câu Nghe chọn hình bám sát Transcript chủ đề!`);
    setTimeout(() => setActionSuccess(null), 3500);
  }

  function handleApplyImageChoiceTemplate(templateType) {
    const preset = getImageChoicePresetTemplate(templateType);
    setFormData((prev) => ({
      ...prev,
      imageChoiceQuestions: preset,
    }));
    setActionSuccess(
      templateType === 'directions'
        ? '✨ Đã nạp bộ mẫu câu hỏi Nghe chọn hình: Chủ đề Chỉ đường (Asking for Directions)!'
        : '✨ Đã nạp bộ mẫu câu hỏi Nghe chọn hình: Chủ đề Mô tả công trình & không gian!'
    );
    setTimeout(() => setActionSuccess(null), 3500);
  }

  function handleAddImageChoiceQuestion() {
    setFormData((prev) => {
      const current = prev.imageChoiceQuestions || [];
      return {
        ...prev,
        imageChoiceQuestions: [
          ...current,
          {
            prompt: '',
            promptVi: '',
            questionText: 'Hình ảnh nào minh họa đúng chỉ dẫn / mô tả bạn vừa nghe?',
            audioUrl: '',
            correctOptionId: 'A',
            explanation: '',
            options: ['A', 'B', 'C', 'D'].map((letter, idx) => ({
              id: letter,
              label: IMAGE_CHOICE_GALLERY[idx % IMAGE_CHOICE_GALLERY.length].label,
              labelVi: IMAGE_CHOICE_GALLERY[idx % IMAGE_CHOICE_GALLERY.length].labelVi,
              imageUrl: IMAGE_CHOICE_GALLERY[idx % IMAGE_CHOICE_GALLERY.length].imageUrl,
            })),
          },
        ],
      };
    });
  }

  function handleRemoveImageChoiceQuestion(icIdx) {
    if ((formData.imageChoiceQuestions || []).length <= 1) return;
    setFormData((prev) => ({
      ...prev,
      imageChoiceQuestions: prev.imageChoiceQuestions.filter((_, idx) => idx !== icIdx),
    }));
  }

  function handleMoveImageChoiceQuestion(icIdx, direction) {
    const list = formData.imageChoiceQuestions || [];
    const targetIdx = icIdx + direction;
    if (targetIdx < 0 || targetIdx >= list.length) return;
    setFormData((prev) => {
      const next = [...(prev.imageChoiceQuestions || [])];
      const temp = next[icIdx];
      next[icIdx] = next[targetIdx];
      next[targetIdx] = temp;
      return { ...prev, imageChoiceQuestions: next };
    });
  }

  function handleUpdateImageChoiceQuestion(icIdx, field, val) {
    setFormData((prev) => {
      const next = [...(prev.imageChoiceQuestions || [])];
      next[icIdx] = { ...next[icIdx], [field]: val };
      return { ...prev, imageChoiceQuestions: next };
    });
  }

  function handleUpdateImageChoiceOption(icIdx, optIdx, field, val) {
    setFormData((prev) => {
      const next = [...(prev.imageChoiceQuestions || [])];
      const q = { ...next[icIdx] };
      const opts = [...(q.options || [])];
      opts[optIdx] = { ...opts[optIdx], [field]: val };
      q.options = opts;
      next[icIdx] = q;
      return { ...prev, imageChoiceQuestions: next };
    });
  }

  function handleApplyGalleryImageToOption(icIdx, optIdx, galleryKey) {
    const found = IMAGE_CHOICE_GALLERY.find((g) => g.key === galleryKey);
    if (!found) return;
    setFormData((prev) => {
      const next = [...(prev.imageChoiceQuestions || [])];
      const q = { ...next[icIdx] };
      const opts = [...(q.options || [])];
      opts[optIdx] = {
        ...opts[optIdx],
        label: found.label,
        labelVi: found.labelVi,
        imageUrl: found.imageUrl,
      };
      q.options = opts;
      next[icIdx] = q;
      return { ...prev, imageChoiceQuestions: next };
    });
  }

  async function handleUploadImageChoiceOptionImage(icIdx, optIdx, e) {
    const file = e.target.files?.[0];
    if (!file) return;

    if (!file.type.startsWith('image/')) {
      setFormError('Vui lòng chọn file hình ảnh hợp lệ (PNG, JPG, WEBP, GIF)');
      return;
    }
    if (file.size > 5 * 1024 * 1024) {
      setFormError('Dung lượng hình ảnh không được vượt quá 5MB');
      return;
    }

    const key = `${icIdx}_${optIdx}`;
    try {
      setImageUploadingKey(key);
      setFormError(null);
      const data = new FormData();
      data.append('file', file);
      const res = await api.upload('/admin/uploads', data);
      if (res?.data?.url) {
        handleUpdateImageChoiceOption(icIdx, optIdx, 'imageUrl', res.data.url);
        setActionSuccess(`Đã tải hình ảnh phương án ${String.fromCharCode(65 + optIdx)} (Câu #${icIdx + 1}) lên Cloudflare R2!`);
        setTimeout(() => setActionSuccess(null), 3500);
      }
    } catch (err) {
      setFormError(err.message || 'Lỗi khi tải hình ảnh lên Cloudflare R2');
    } finally {
      setImageUploadingKey(null);
    }
  }

  async function handleUploadImageChoiceQuestionAudio(icIdx, e) {
    const file = e.target.files?.[0];
    if (!file) return;

    if (!file.type.startsWith('audio/')) {
      setFormError('Vui lòng chọn file âm thanh hợp lệ (MP3, WAV, M4A, OGG)');
      return;
    }
    if (file.size > 10 * 1024 * 1024) {
      setFormError('Dung lượng audio không được vượt quá 10MB');
      return;
    }

    try {
      setQuestionAudioUploadingIdx(icIdx);
      setFormError(null);
      const data = new FormData();
      data.append('file', file);
      const res = await api.upload('/admin/uploads', data);
      if (res?.data?.url) {
        handleUpdateImageChoiceQuestion(icIdx, 'audioUrl', res.data.url);
        setActionSuccess(`Đã tải audio riêng cho Câu #${icIdx + 1} lên Cloudflare R2!`);
        setTimeout(() => setActionSuccess(null), 3500);
      }
    } catch (err) {
      setFormError(err.message || 'Lỗi khi tải audio lên Cloudflare R2');
    } finally {
      setQuestionAudioUploadingIdx(null);
    }
  }

  function handleUpdateBlankPart(fbIdx, partIdx, val) {
    setFormData((prev) => {
      const list = [...prev.fillBlankQuestions];
      const item = list[fbIdx];
      let currentAnswers = Array.isArray(item.correctAnswers) && item.correctAnswers.length > 0
        ? [...item.correctAnswers]
        : (item.answer || '').split(',').map((s) => s.trim()).filter(Boolean);

      while (currentAnswers.length <= partIdx) {
        currentAnswers.push('');
      }
      currentAnswers[partIdx] = val;

      list[fbIdx] = {
        ...item,
        answer: currentAnswers.join(', '),
        correctAnswers: currentAnswers,
      };
      return { ...prev, fillBlankQuestions: list };
    });
  }

  // --- Handlers cho bài tập Nghe và Nhắc lại (Shadowing) ---
  function handleAddShadowingSentence() {
    setFormData((prev) => {
      const currentList = prev.speaking?.sentences || [];
      const newSentence = {
        sentenceIndex: currentList.length + 1,
        text: '',
        translation: '',
        hint: '',
        maxSeconds: 15,
      };
      return {
        ...prev,
        speaking: {
          ...prev.speaking,
          sentences: [...currentList, newSentence],
        },
      };
    });
  }

  function handleRemoveShadowingSentence(index) {
    setFormData((prev) => {
      const currentList = prev.speaking?.sentences || [];
      if (currentList.length <= 1) return prev;
      const updated = currentList
        .filter((_, idx) => idx !== index)
        .map((item, idx) => ({ ...item, sentenceIndex: idx + 1 }));
      return {
        ...prev,
        speaking: {
          ...prev.speaking,
          sentences: updated,
        },
      };
    });
  }

  function handleMoveShadowingSentence(index, direction) {
    const targetIdx = index + direction;
    setFormData((prev) => {
      const currentList = [...(prev.speaking?.sentences || [])];
      if (targetIdx < 0 || targetIdx >= currentList.length) return prev;
      const temp = currentList[index];
      currentList[index] = currentList[targetIdx];
      currentList[targetIdx] = temp;
      const reindexed = currentList.map((item, idx) => ({ ...item, sentenceIndex: idx + 1 }));
      return {
        ...prev,
        speaking: {
          ...prev.speaking,
          sentences: reindexed,
        },
      };
    });
  }

  function handleUpdateShadowingSentence(index, field, value) {
    setFormData((prev) => {
      const currentList = [...(prev.speaking?.sentences || [])];
      if (!currentList[index]) return prev;
      currentList[index] = { ...currentList[index], [field]: value };
      return {
        ...prev,
        speaking: {
          ...prev.speaking,
          sentences: currentList,
        },
      };
    });
  }

  // Helper tách Transcript thành danh sách câu Shadowing chuẩn
  function splitTranscriptToSentences(rawEn, rawVi) {
    if (!rawEn || !rawEn.trim()) return [];
    const rawSentences = rawEn
      .split(/(?<=[.!?])\s+|\n+/)
      .map((s) => s.trim())
      .filter((s) => s.length > 0);

    const rawViSentences = (rawVi || '')
      .split(/(?<=[.!?])\s+|\n+/)
      .map((s) => s.trim())
      .filter((s) => s.length > 0);

    return rawSentences.map((text, idx) => ({
      sentenceIndex: idx + 1,
      text,
      translation: rawViSentences[idx] || '',
      hint: '',
      maxSeconds: Math.min(60, Math.max(8, Math.round(text.split(/\s+/).length * 1.5) + 5)),
    }));
  }

  function handleAutoSplitTranscriptToSentences() {
    const rawEn = formData.transcriptEn || formData.speaking?.targetText || '';
    if (!rawEn.trim()) {
      setFormError('Vui lòng nhập nội dung bản Transcript tiếng Anh trước khi bấm Tách câu tự động.');
      return;
    }

    const newSentences = splitTranscriptToSentences(rawEn, formData.transcriptVi);

    if (newSentences.length === 0) {
      setFormError('Không tìm thấy câu hợp lệ trong bản Transcript.');
      return;
    }

    setFormData((prev) => ({
      ...prev,
      speaking: {
        ...prev.speaking,
        sentences: newSentences,
        targetText: newSentences.map((s) => s.text).join(' '),
      },
    }));

    setActionSuccess(`Đã tự động tách thành ${newSentences.length} câu luyện nói từ Transcript!`);
    setTimeout(() => setActionSuccess(null), 3500);
  }

  // Tự động lấy Audio & Transcript trực tiếp từ Bài học được chọn (Lesson-first)
  function handleLessonChange(lId, { silent = false } = {}) {
    const foundLesson = lessons.find((l) => l.id === lId);
    if (!foundLesson) {
      setFormData((prev) => ({
        ...prev,
        lessonId: lId,
      }));
      return;
    }

    if (
      formData.type === 'speaking_roleplay' ||
      formData.type === 'listening_image_choice' ||
      formData.type === 'speaking_situational'
    ) {
      setFormData((prev) => ({
        ...prev,
        lessonId: foundLesson.id,
        topicId: foundLesson.topicId || prev.topicId,
        cefrLevel: foundLesson.cefrLevel || prev.cefrLevel,
        audioUrl: '',
        transcriptEn: '',
        transcriptVi: '',
      }));
      if (!silent) {
        setActionSuccess(`✨ Đã gắn bài luyện tập vào bài học "${foundLesson.title}" (không ghi đè audio/nội dung riêng)!`);
        setTimeout(() => setActionSuccess(null), 3500);
      }
      return;
    }

    const rawEn = foundLesson.transcriptEn || foundLesson.transcript || '';
    const rawVi = foundLesson.transcriptVi || '';
    const sentences = splitTranscriptToSentences(rawEn, rawVi);
    const fillBlankList = generateFillBlankQuestionsFromTranscript(rawEn, rawVi);
    const wordOrderList = generateWordOrderQuestionsFromTranscript(rawEn, rawVi);
    const imageChoiceList = generateImageChoiceQuestionsFromTranscript(rawEn, rawVi);

    setFormData((prev) => ({
      ...prev,
      lessonId: foundLesson.id,
      topicId: foundLesson.topicId || prev.topicId,
      cefrLevel: foundLesson.cefrLevel || prev.cefrLevel,
      audioUrl: foundLesson.audioUrl || '',
      transcriptEn: rawEn,
      transcriptVi: rawVi,
      fillBlankQuestions: (prev.type === 'listening_fill_blank' && fillBlankList.length > 0)
        ? fillBlankList
        : prev.fillBlankQuestions,
      wordOrderQuestions: (prev.type === 'listening_word_order' && wordOrderList.length > 0)
        ? wordOrderList
        : prev.wordOrderQuestions,
      imageChoiceQuestions: (prev.type === 'listening_image_choice' && imageChoiceList.length > 0)
        ? imageChoiceList
        : prev.imageChoiceQuestions,
      speaking: {
        ...prev.speaking,
        targetText: rawEn || prev.speaking?.targetText || '',
        contextVietnamese: rawVi || prev.speaking?.contextVietnamese || '',
        sentences: (prev.type === 'speaking_shadowing' && sentences.length > 0)
          ? sentences
          : (prev.speaking?.sentences || []),
      },
    }));

    if (!silent) {
      setActionSuccess(`✨ Đã lấy nội dung Audio & Transcript từ bài học "${foundLesson.title}"!`);
      setTimeout(() => setActionSuccess(null), 4000);
    }
  }

  // Khi đổi Chủ đề -> lọc danh sách Bài học thuộc Chủ đề đó và tự động chọn Bài học đầu tiên
  function handleTopicChange(tId) {
    const foundTopic = topics.find((t) => t.id === tId);
    const topicLessons = lessons
      .filter((l) => l.topicId === tId)
      .sort((a, b) => (a.order || 0) - (b.order || 0));

    if (topicLessons.length > 0) {
      handleLessonChange(topicLessons[0].id);
    } else {
      setFormData((prev) => ({
        ...prev,
        topicId: tId,
        lessonId: '',
        cefrLevel: foundTopic?.cefrLevel || prev.cefrLevel,
      }));
    }
  }

  // --- Handlers cho bài tập Nói theo câu mẫu (Guided Speaking) ---
  function handleAddGuidedSentence() {
    setFormData((prev) => {
      const currentList = prev.speaking?.sentences || [];
      const newSentence = {
        sentenceIndex: currentList.length + 1,
        text: '',
        translation: '',
        hint: '',
        keywordsText: '',
        maxSeconds: 20,
      };
      return {
        ...prev,
        speaking: {
          ...prev.speaking,
          sentences: [...currentList, newSentence],
        },
      };
    });
  }

  function handleRemoveGuidedSentence(index) {
    setFormData((prev) => {
      const currentList = prev.speaking?.sentences || [];
      if (currentList.length <= 1) return prev;
      const updated = currentList
        .filter((_, idx) => idx !== index)
        .map((item, idx) => ({ ...item, sentenceIndex: idx + 1 }));
      return {
        ...prev,
        speaking: {
          ...prev.speaking,
          sentences: updated,
        },
      };
    });
  }

  function handleMoveGuidedSentence(index, direction) {
    const targetIdx = index + direction;
    setFormData((prev) => {
      const currentList = [...(prev.speaking?.sentences || [])];
      if (targetIdx < 0 || targetIdx >= currentList.length) return prev;
      const temp = currentList[index];
      currentList[index] = currentList[targetIdx];
      currentList[targetIdx] = temp;
      const reindexed = currentList.map((item, idx) => ({ ...item, sentenceIndex: idx + 1 }));
      return {
        ...prev,
        speaking: {
          ...prev.speaking,
          sentences: reindexed,
        },
      };
    });
  }

  function handleUpdateGuidedSentence(index, field, value) {
    setFormData((prev) => {
      const currentList = [...(prev.speaking?.sentences || [])];
      if (!currentList[index]) return prev;
      currentList[index] = { ...currentList[index], [field]: value };
      return {
        ...prev,
        speaking: {
          ...prev.speaking,
          sentences: currentList,
        },
      };
    });
  }

  // --- Handlers cho bài tập Hội thoại nhập vai (Role-play Conversation) ---
  function generateRoleplayTurnsFromTranscript(rawEn, rawVi) {
    if (!rawEn || !rawEn.trim()) return [];
    const lowerEn = rawEn.toLowerCase();

    // Nếu là chủ đề Dragon Bridge / Da Nang -> sinh bộ câu hỏi Q&A chuyên ngành Cầu Rồng chuẩn
    if (lowerEn.includes('dragon bridge') || lowerEn.includes('han river')) {
      return [
        {
          turnIndex: 1,
          role: 'interviewer',
          speaker: 'Giảng viên Quốc tế (Prof. Alex)',
          question: 'What is the modern architectural symbol of Da Nang City, and what material is the dragon made of?',
          line: 'What is the modern architectural symbol of Da Nang City, and what material is the dragon made of?',
          translation: 'Biểu tượng kiến trúc hiện đại của thành phố Đà Nẵng là gì, và hình tượng con rồng được làm bằng vật liệu gì?',
          hint: 'Nhắc đến Cầu Rồng (Dragon Bridge) là biểu tượng hiện đại (modern symbol) và con rồng bằng thép màu vàng (big yellow steel dragon) bắc qua sông Hàn.',
          suggestedAnswer: 'The Dragon Bridge is a modern symbol of Da Nang City, and it has a big yellow steel dragon across the Han River.',
          keywordsText: 'Dragon Bridge, modern symbol, yellow steel dragon, Han River',
          maxSeconds: 30,
        },
        {
          turnIndex: 2,
          role: 'interviewer',
          speaker: 'Giảng viên Quốc tế (Prof. Alex)',
          question: 'What special performance happens on weekend nights, and what kind of buildings stand behind the bridge?',
          line: 'What special performance happens on weekend nights, and what kind of buildings stand behind the bridge?',
          translation: 'Màn trình diễn đặc biệt nào diễn ra vào các tối cuối tuần, và những công trình phía sau cầu có đặc điểm gì?',
          hint: 'Nêu đặc điểm rồng phun lửa và nước (breathe fire and water) vào cuối tuần, phía sau là các tòa nhà cao tầng tường kính (high-rise buildings with glass walls).',
          suggestedAnswer: 'On weekend nights, the dragon can breathe fire and water, and behind it you can see high-rise buildings with glass walls.',
          keywordsText: 'weekend nights, breathe fire and water, high-rise buildings, glass walls',
          maxSeconds: 30,
        },
        {
          turnIndex: 3,
          role: 'interviewer',
          speaker: 'Giảng viên Quốc tế (Prof. Alex)',
          question: 'How is the riverbank landscape designed for tourists, and how does the Han River Bridge work at night?',
          line: 'How is the riverbank landscape designed for tourists, and how does the Han River Bridge work at night?',
          translation: 'Cảnh quan bờ sông được thiết kế cho du khách như thế nào, và cầu Sông Hàn vận hành ra sao vào ban đêm?',
          hint: 'Kể tên công viên xanh (green parks), quán cà phê gỗ (wooden cafe), vỉa hè lát đá (stone pavement) và cầu Sông Hàn quay cho thuyền lớn qua (rotate for big boats).',
          suggestedAnswer: 'On the riverbank, there are green parks, a wooden cafe, and a stone pavement, and at night the Han River Bridge can rotate for big boats to pass.',
          keywordsText: 'green parks, wooden cafe, stone pavement, rotate, big boats',
          maxSeconds: 30,
        },
      ];
    }

    const sentences = splitTranscriptToSentences(rawEn, rawVi);
    if (sentences.length === 0) return [];

    // Ghép các câu trong transcript thành 3 lượt hỏi đáp tự động
    const chunkSize = Math.max(1, Math.ceil(sentences.length / 3));
    const turns = [];
    const promptTemplates = [
      {
        q: 'Could you introduce the main architectural context and key features described in this topic?',
        vi: 'Bạn có thể giới thiệu bối cảnh kiến trúc chính và các đặc điểm nổi bật trong chủ đề này không?',
      },
      {
        q: 'What are the notable structural materials and spatial elements mentioned next?',
        vi: 'Những vật liệu kết cấu và yếu tố không gian đáng chú ý nào được đề cập tiếp theo?',
      },
      {
        q: 'How do people interact with this architectural space or how does it function?',
        vi: 'Mọi người tương tác với không gian kiến trúc này như thế nào hoặc công trình vận hành ra sao?',
      },
    ];

    for (let i = 0; i < sentences.length && turns.length < 3; i += chunkSize) {
      const slice = sentences.slice(i, i + chunkSize);
      const ansEn = slice.map((s) => s.text).join(' ');
      const ansVi = slice.map((s) => s.translation).filter(Boolean).join(' ');
      const tpl = promptTemplates[turns.length] || promptTemplates[0];

      // Trích xuất 3-4 từ khóa kiến trúc từ câu trả lời mẫu
      const words = ansEn
        .split(/\s+/)
        .map((w) => w.replace(/^[^\w]+|[^\w]+$/g, ''))
        .filter((w) => w.length >= 4 && !FILL_BLANK_STOP_WORDS.has(w.toLowerCase()));
      const kwSet = Array.from(new Set(words)).slice(0, 4);

      turns.push({
        turnIndex: turns.length + 1,
        role: 'interviewer',
        speaker: 'Giảng viên hướng dẫn (Lecturer)',
        question: tpl.q,
        line: tpl.q,
        translation: tpl.vi,
        hint: ansVi ? `Ý chính cần trả lời: ${ansVi}` : `Trả lời dựa theo ý chính: ${ansEn}`,
        suggestedAnswer: ansEn,
        keywordsText: kwSet.join(', '),
        maxSeconds: 30,
      });
    }
    return turns;
  }

  function handleAutoGenerateRoleplayFromTopic() {
    const parent = lessons.find((l) => (l.id) === formData.lessonId)
      || exercises.find((e) => e.id === formData.lessonId)
      || lessons.find((l) => (l.topicId?.id === formData.topicId || l.topicId === formData.topicId))
      || exercises.find((e) => (e.topicId?.id === formData.topicId || e.topicId === formData.topicId) && (e.type === 'listening_general' || e.audioUrl));

    const rawEn = formData.transcriptEn || parent?.transcriptEn || parent?.transcript || '';
    const rawVi = formData.transcriptVi || parent?.transcriptVi || '';

    if (!rawEn.trim()) {
      setFormError('Chưa có nội dung Transcript từ chủ đề để tạo kịch bản nhập vai tự động.');
      return;
    }

    const generatedTurns = generateRoleplayTurnsFromTranscript(rawEn, rawVi);
    if (generatedTurns.length === 0) {
      setFormError('Không thể tạo lượt hỏi đáp từ Transcript hiện tại.');
      return;
    }

    setFormData((prev) => ({
      ...prev,
      audioUrl: prev.audioUrl || parent?.audioUrl || '',
      transcriptEn: rawEn,
      transcriptVi: rawVi,
      speaking: {
        ...prev.speaking,
        scenario: prev.speaking?.scenario || 'Dẫn đoàn sinh viên kiến trúc quốc tế tham quan và trao đổi chuyên môn tại hiện trường',
        roleplayTurns: generatedTurns,
        promptQuestion: generatedTurns[0].question,
        suggestedAnswer: generatedTurns[0].suggestedAnswer,
        targetText: generatedTurns.map((t) => t.suggestedAnswer).join(' '),
      },
    }));

    setActionSuccess(`✨ Đã tự động tạo kịch bản ${generatedTurns.length} lượt hỏi đáp Nhập vai từ bài nghe chủ đề!`);
    setTimeout(() => setActionSuccess(null), 4000);
  }

  const MAX_ROLEPLAY_TURNS = 10;

  function handleAddRoleplayTurn() {
    const existingCount = (formData.speaking?.roleplayTurns || []).length;
    if (existingCount >= MAX_ROLEPLAY_TURNS) {
      setFormError(`Kịch bản hội thoại nhập vai chỉ được tối đa ${MAX_ROLEPLAY_TURNS} lượt đối đáp.`);
      return;
    }
    setFormData((prev) => {
      const currentTurns = prev.speaking?.roleplayTurns || [];
      if (currentTurns.length >= MAX_ROLEPLAY_TURNS) return prev;
      const newTurn = {
        turnIndex: currentTurns.length + 1,
        role: 'interviewer',
        speaker: currentTurns[0]?.speaker || 'Bên A • Giảng viên / Khách tham quan',
        question: '',
        line: '',
        translation: '',
        audioUrl: '',
        englishPrefix: '',
        vietnameseRest: '',
        hint: '',
        suggestedAnswer: '',
        keywordsText: '',
        maxSeconds: 30,
      };
      return {
        ...prev,
        speaking: {
          ...prev.speaking,
          roleplayTurns: [...currentTurns, newTurn],
        },
      };
    });
  }

  async function handleRoleplayTurnAudioUpload(tIdx, e) {
    const file = e.target.files?.[0];
    if (!file) return;

    if (!file.type.startsWith('audio/')) {
      setFormError('Vui lòng chọn file âm thanh hợp lệ (MP3, WAV, M4A, OGG) cho câu thoại Bên A.');
      return;
    }
    if (file.size > 10 * 1024 * 1024) {
      setFormError('Dung lượng audio câu thoại không được vượt quá 10MB.');
      return;
    }

    try {
      setTurnAudioUploadingIdx(tIdx);
      setFormError(null);
      const data = new FormData();
      data.append('file', file);
      const res = await api.upload('/admin/uploads', data);
      if (res?.data?.url) {
        handleUpdateRoleplayTurn(tIdx, 'audioUrl', res.data.url);
        setActionSuccess(`Đã tải audio câu thoại Bên A (Lượt #${tIdx + 1}) lên thành công!`);
        setTimeout(() => setActionSuccess(null), 3500);
      }
    } catch (err) {
      setFormError(err.message || 'Lỗi khi tải audio câu thoại Bên A');
    } finally {
      setTurnAudioUploadingIdx(null);
    }
  }

  function handleAutoExtractPrefixFromAnswer(tIdx) {
    setFormData((prev) => {
      const currentTurns = [...(prev.speaking?.roleplayTurns || [])];
      const turn = currentTurns[tIdx];
      if (!turn) return prev;
      const ans = (turn.suggestedAnswer || '').trim();
      if (!ans) return prev;
      const words = ans.split(/\s+/);
      const prefix = words.slice(0, Math.min(2, words.length)).join(' ');
      const restVi = (turn.vietnameseRest || '').trim();
      const combinedHint = restVi ? `${prefix} ... [${restVi}]` : `${prefix} ...`;
      currentTurns[tIdx] = {
        ...turn,
        englishPrefix: prefix,
        hint: combinedHint,
      };
      return {
        ...prev,
        speaking: {
          ...prev.speaking,
          roleplayTurns: currentTurns,
        },
      };
    });
  }

  function handleRemoveRoleplayTurn(index) {
    setFormData((prev) => {
      const currentTurns = prev.speaking?.roleplayTurns || [];
      if (currentTurns.length <= 1) return prev;
      const updated = currentTurns
        .filter((_, idx) => idx !== index)
        .map((item, idx) => ({ ...item, turnIndex: idx + 1 }));
      return {
        ...prev,
        speaking: {
          ...prev.speaking,
          roleplayTurns: updated,
        },
      };
    });
  }

  function handleMoveRoleplayTurn(index, direction) {
    const targetIdx = index + direction;
    setFormData((prev) => {
      const currentTurns = [...(prev.speaking?.roleplayTurns || [])];
      if (targetIdx < 0 || targetIdx >= currentTurns.length) return prev;
      const temp = currentTurns[index];
      currentTurns[index] = currentTurns[targetIdx];
      currentTurns[targetIdx] = temp;
      const reindexed = currentTurns.map((item, idx) => ({ ...item, turnIndex: idx + 1 }));
      return {
        ...prev,
        speaking: {
          ...prev.speaking,
          roleplayTurns: reindexed,
        },
      };
    });
  }

  function handleUpdateRoleplayTurn(index, field, value) {
    setFormData((prev) => {
      const currentTurns = [...(prev.speaking?.roleplayTurns || [])];
      if (!currentTurns[index]) return prev;
      const updatedTurn = { ...currentTurns[index], [field]: value };
      if (field === 'question') {
        updatedTurn.line = value;
      } else if (field === 'line') {
        updatedTurn.question = value;
      }
      if (field === 'englishPrefix' || field === 'vietnameseRest') {
        const pfx = (field === 'englishPrefix' ? value : updatedTurn.englishPrefix || '').trim();
        const viRest = (field === 'vietnameseRest' ? value : updatedTurn.vietnameseRest || '').trim();
        if (pfx || viRest) {
          updatedTurn.hint = `${pfx || '...'} [${viRest}]`;
        }
      }
      currentTurns[index] = updatedTurn;
      return {
        ...prev,
        speaking: {
          ...prev.speaking,
          roleplayTurns: currentTurns,
        },
      };
    });
  }

  function handleCopyFromParentLesson() {
    const parent = lessons.find((l) => (l.id) === formData.lessonId)
      || exercises.find((e) => e.id === formData.lessonId)
      || lessons.find((l) => (l.topicId?.id === formData.topicId || l.topicId === formData.topicId))
      || exercises.find((e) => (e.topicId?.id === formData.topicId || e.topicId === formData.topicId) && (e.type === 'listening_general' || e.audioUrl));
    if (!parent) return;

    const rawEn = parent.transcriptEn || parent.transcript || '';
    const rawVi = parent.transcriptVi || '';
    const sentences = splitTranscriptToSentences(rawEn, rawVi);

    setFormData((prev) => ({
      ...prev,
      audioUrl: parent.audioUrl || prev.audioUrl,
      transcriptEn: rawEn || prev.transcriptEn,
      transcriptVi: rawVi || prev.transcriptVi,
      speaking: {
        ...prev.speaking,
        targetText: rawEn || prev.speaking?.targetText || '',
        contextVietnamese: rawVi || prev.speaking?.contextVietnamese || '',
        sentences: (prev.type === 'speaking_shadowing' && sentences.length > 0)
          ? sentences
          : (prev.speaking?.sentences || []),
      },
    }));

    setActionSuccess(`✨ Đã đồng bộ Audio, Transcript và tách ${sentences.length} câu Shadowing từ chủ đề!`);
    setTimeout(() => setActionSuccess(null), 3500);
  }

  async function handleAudioUploadInForm(e) {
    const file = e.target.files?.[0];
    if (!file) return;

    if (!file.type.startsWith('audio/')) {
      setFormError('Vui lòng chọn file âm thanh hợp lệ (MP3, WAV, M4A, OGG)');
      return;
    }
    if (file.size > 10 * 1024 * 1024) {
      setFormError('Dung lượng audio không được vượt quá 10MB');
      return;
    }

    try {
      setAudioUploading(true);
      setFormError(null);
      const data = new FormData();
      data.append('file', file);
      const res = await api.upload('/admin/uploads', data);
      if (res?.data?.url) {
        setFormData((prev) => ({ ...prev, audioUrl: res.data.url }));
        setActionSuccess('Đã tải file audio lên Cloudflare R2 thành công!');
        setTimeout(() => setActionSuccess(null), 3500);
      }
    } catch (err) {
      setFormError(err.message || 'Lỗi khi upload audio lên Cloudflare R2');
    } finally {
      setAudioUploading(false);
    }
  }

  // Chọn tối đa 2 câu trong mỗi bài luyện tập để đưa vào bài Thi vượt
  function handleToggleChallengeQuestion(listType, index) {
    const MAX_CHALLENGE_PER_EXERCISE = 2;
    setFormData((prev) => {
      if (listType === 'shadowingSentences') {
        const list = [...(prev.speaking?.sentences || [])];
        if (!list[index]) return prev;
        const currentlyOn = Boolean(list[index].includeInChallenge);
        if (!currentlyOn) {
          const selectedCount = list.filter((s) => s.includeInChallenge).length;
          if (selectedCount >= MAX_CHALLENGE_PER_EXERCISE) {
            setFormError('Mỗi bài luyện tập chỉ được chọn tối đa 2 câu cho bài Thi vượt.');
            return prev;
          }
        }
        setFormError(null);
        list[index] = { ...list[index], includeInChallenge: !currentlyOn };
        return {
          ...prev,
          speaking: { ...(prev.speaking || {}), sentences: list },
        };
      }

      const list = [...(prev[listType] || [])];
      if (!list[index]) return prev;
      const currentlyOn = Boolean(list[index].includeInChallenge);
      if (!currentlyOn) {
        const selectedCount = list.filter((q) => q.includeInChallenge).length;
        if (selectedCount >= MAX_CHALLENGE_PER_EXERCISE) {
          setFormError('Mỗi bài luyện tập chỉ được chọn tối đa 2 câu cho bài Thi vượt.');
          return prev;
        }
      }
      setFormError(null);
      list[index] = { ...list[index], includeInChallenge: !currentlyOn };
      return { ...prev, [listType]: list };
    });
  }

  // Helper chuẩn hóa & kiểm tra tính hợp lệ của questions
  function buildQuestionsPayload(type, currentFormData) {
    if (type === 'listening_general' || type === 'listening_mcq') {
      if (!Array.isArray(currentFormData.questions) || currentFormData.questions.length === 0) {
        throw new Error('Bài nghe trắc nghiệm cần có ít nhất 1 câu hỏi.');
      }

      for (let i = 0; i < currentFormData.questions.length; i++) {
        const q = currentFormData.questions[i];
        if (!q.prompt || !q.prompt.trim()) {
          throw new Error(`Câu hỏi số ${i + 1} chưa có nội dung câu hỏi.`);
        }
        const validOptions = (q.options || []).map((o) => o.trim()).filter(Boolean);
        if (validOptions.length < 2) {
          throw new Error(`Câu hỏi số ${i + 1} phải có từ 2 đến 6 phương án lựa chọn.`);
        }
        if (validOptions.length > 6) {
          throw new Error(`Câu hỏi số ${i + 1} chỉ được tối đa 6 phương án lựa chọn.`);
        }
        const selectedCorrect = (q.correctAnswer || q.correctAnswers?.[0] || '').trim();
        if (!selectedCorrect || !validOptions.includes(selectedCorrect)) {
          throw new Error(`Vui lòng chọn đáp án đúng cho câu hỏi số ${i + 1} (phải thuộc các phương án đã nhập).`);
        }
      }

      return currentFormData.questions.map((q, idx) => {
        const validOptions = (q.options || []).map((o) => o.trim()).filter(Boolean);
        const selectedCorrect = (q.correctAnswer || q.correctAnswers?.[0] || '').trim();
        return {
          qid: `q${idx + 1}`,
          prompt: q.prompt.trim(),
          promptVi: (q.promptVi || '').trim(),
          options: validOptions,
          correctAnswers: [selectedCorrect],
          explanation: q.explanation ? q.explanation.trim() : '',
          includeInChallenge: Boolean(q.includeInChallenge),
        };
      });
    }

    if (type === 'listening_fill_blank') {
      if (!Array.isArray(currentFormData.fillBlankQuestions) || currentFormData.fillBlankQuestions.length === 0) {
        throw new Error('Bài nghe điền từ cần có ít nhất 1 câu điền từ.');
      }

      for (let i = 0; i < currentFormData.fillBlankQuestions.length; i++) {
        const item = currentFormData.fillBlankQuestions[i];
        if (!item.prompt || !item.prompt.trim()) {
          throw new Error(`Câu điền từ số ${i + 1} chưa có nội dung câu văn.`);
        }
        if (!item.prompt.includes('___')) {
          throw new Error(`Câu điền từ số ${i + 1} bắt buộc phải chứa ký hiệu '___' để làm chỗ trống.`);
        }
        if (!item.answer || !item.answer.trim()) {
          throw new Error(`Vui lòng nhập đáp án chuẩn cho câu điền từ số ${i + 1}.`);
        }
      }

      const allTargetWords = [];
      currentFormData.fillBlankQuestions.forEach((it) => {
        const ans = Array.isArray(it.correctAnswers) && it.correctAnswers.length > 0
          ? it.correctAnswers
          : (it.answer || '').split(',').map((a) => a.trim()).filter(Boolean);
        ans.forEach((w) => {
          if (w && !allTargetWords.includes(w)) allTargetWords.push(w);
        });
      });
      const fallbackPool = ['modern', 'wooden', 'tower', 'boats', 'glass', 'concrete', 'buildings', 'stone'];

      return currentFormData.fillBlankQuestions.map((item, idx) => {
        const rawAnswers = Array.isArray(item.correctAnswers) && item.correctAnswers.length > 0
          ? item.correctAnswers
          : item.answer.split(',').map((a) => a.trim()).filter(Boolean);

        const wordPool = [...rawAnswers];
        const targetSize = rawAnswers.length >= 2 ? 5 : 4;
        for (const w of [...allTargetWords, ...fallbackPool]) {
          if (wordPool.length >= targetSize) break;
          if (!wordPool.some((x) => x.toLowerCase() === w.toLowerCase())) {
            wordPool.push(w);
          }
        }

        return {
          qid: `q${idx + 1}`,
          prompt: item.prompt.trim(),
          options: wordPool,
          correctAnswers: rawAnswers,
          acceptedVariants: item.variants
            ? item.variants.split(',').map((v) => v.trim()).filter(Boolean)
            : [],
          explanation: item.explanation ? item.explanation.trim() : '',
          includeInChallenge: Boolean(item.includeInChallenge),
        };
      });
    }

    if (type === 'listening_word_order') {
      const list = currentFormData.wordOrderQuestions || [];
      if (!Array.isArray(list) || list.length === 0) {
        throw new Error('Bài nghe & sắp xếp thứ tự từ cần có ít nhất 1 câu.');
      }

      for (let i = 0; i < list.length; i++) {
        const item = list[i];
        const tokens = tokenizeWordOrderSentence(item.sentence);
        if (tokens.length < 2) {
          throw new Error(`Câu số ${i + 1} phải có ít nhất 2 từ để sinh viên sắp xếp thứ tự.`);
        }
      }

      return list.map((item, idx) => {
        const cleanSentence = item.sentence.trim();
        const tokens = tokenizeWordOrderSentence(cleanSentence);
        const scrambled = [...tokens];
        for (let i = scrambled.length - 1; i > 0; i--) {
          const j = (i * 3 + idx) % (i + 1);
          const tmp = scrambled[i];
          scrambled[i] = scrambled[j];
          scrambled[j] = tmp;
        }
        if (scrambled.every((w, i) => w === tokens[i]) && scrambled.length > 1) {
          const tmp = scrambled[0];
          scrambled[0] = scrambled[1];
          scrambled[1] = tmp;
        }
        const vi = (item.translation || '').trim();
        return {
          qid: `q${idx + 1}`,
          prompt: cleanSentence,
          promptVi: vi,
          options: scrambled,
          correctAnswers: tokens,
          acceptedVariants: [tokens.join(' '), cleanSentence],
          explanation: vi ? `Dịch nghĩa: ${vi}` : '',
          includeInChallenge: Boolean(item.includeInChallenge),
        };
      });
    }

    if (type === 'listening_image_choice') {
      const list = currentFormData.imageChoiceQuestions || [];
      if (!Array.isArray(list) || list.length === 0) {
        throw new Error('Bài tập Nghe và chọn hình cần có ít nhất 1 câu hỏi.');
      }

      for (let i = 0; i < list.length; i++) {
        const item = list[i];
        if (!item.prompt || !item.prompt.trim()) {
          throw new Error(`Câu số ${i + 1}: Vui lòng nhập câu tiếng Anh phát trong audio (Prompt).`);
        }
        const opts = Array.isArray(item.options) ? item.options : [];
        if (opts.length < 2) {
          throw new Error(`Câu số ${i + 1}: Phải có từ 2 đến 4 phương án hình ảnh.`);
        }
        for (let j = 0; j < opts.length; j++) {
          if (!opts[j].imageUrl || !String(opts[j].imageUrl).trim()) {
            throw new Error(`Câu số ${i + 1} - Hình ${opts[j].id || String.fromCharCode(65 + j)}: Vui lòng tải lên hoặc chọn hình ảnh.`);
          }
        }
      }

      return list.map((item, idx) => {
        const normOpts = (item.options || []).slice(0, 4).map((opt, optIdx) => {
          const letter = String.fromCharCode(65 + optIdx);
          return {
            id: letter,
            label: String(opt.label || `Option ${letter}`).trim(),
            labelVi: String(opt.labelVi || '').trim(),
            imageUrl: String(opt.imageUrl || '').trim(),
          };
        });
        const corrId = normOpts.some((o) => o.id === String(item.correctOptionId || '').toUpperCase())
          ? String(item.correctOptionId).toUpperCase()
          : normOpts[0].id;
        const corrOpt = normOpts.find((o) => o.id === corrId) || normOpts[0];

        return {
          qid: `q${idx + 1}`,
          prompt: item.prompt.trim(),
          promptVi: (item.promptVi || '').trim(),
          questionText: (item.questionText || 'Hình ảnh nào minh họa đúng chỉ dẫn / mô tả bạn vừa nghe?').trim(),
          audioUrl: (item.audioUrl || '').trim(),
          options: normOpts,
          correctOptionId: corrOpt.id,
          correctAnswers: Array.from(new Set([corrOpt.id, corrOpt.label, corrOpt.imageUrl].filter(Boolean))),
          explanation: (item.explanation || '').trim(),
        };
      });
    }

    return [];
  }

  // Mở modal xóa bài tập
  function handleOpenDelete(ex) {
    setExerciseToDelete(ex);
    setIsDeleteModalOpen(true);
  }

  // Submit tạo bài tập
  async function handleCreateSubmit(e) {
    e.preventDefault();
    if (!formData.title.trim() || !formData.topicId) {
      setFormError('Vui lòng nhập tiêu đề bài tập và chọn chủ đề liên kết');
      return;
    }

    try {
      setFormSubmitting(true);
      setFormError(null);

      if (!formData.lessonId) {
        setFormError('Vui lòng chọn bài học nguồn cho bài luyện tập');
        setFormSubmitting(false);
        return;
      }

      const parentLesson = lessons.find((l) => l.id === formData.lessonId);
      const payload = {
        topicId: parentLesson?.topicId || formData.topicId,
        lessonId: formData.lessonId,
        title: formData.title.trim(),
        titleVi: (formData.titleVi || '').trim(),
        type: formData.type,
        instructions: formData.instructions.trim(),
        status: formData.status,
        cefrLevel: formData.cefrLevel,
        order: Number(formData.order) || 0,
      };
      const isIndependentPayload =
        formData.type === 'speaking_roleplay' ||
        formData.type === 'listening_image_choice' ||
        formData.type === 'speaking_situational';
      payload.audioUrl = isIndependentPayload
        ? (formData.audioUrl ? formData.audioUrl.trim() : '')
        : (formData.audioUrl ? formData.audioUrl.trim() : (parentLesson?.audioUrl || ''));
      payload.imageUrl = parentLesson?.imageUrl || '';
      payload.transcriptEn = isIndependentPayload
        ? (formData.transcriptEn ? formData.transcriptEn.trim() : '')
        : (formData.transcriptEn ? formData.transcriptEn.trim() : (parentLesson?.transcriptEn || ''));
      payload.transcriptVi = isIndependentPayload
        ? (formData.transcriptVi ? formData.transcriptVi.trim() : '')
        : (formData.transcriptVi ? formData.transcriptVi.trim() : (parentLesson?.transcriptVi || ''));
      payload.transcript = payload.transcriptEn;

      if (
        formData.type === 'listening_general' ||
        formData.type === 'listening_mcq' ||
        formData.type === 'listening_fill_blank' ||
        formData.type === 'listening_word_order' ||
        formData.type === 'listening_image_choice'
      ) {
        payload.questions = buildQuestionsPayload(formData.type, formData);
        if (formData.type === 'listening_image_choice') {
          const icList = formData.imageChoiceQuestions || [];
          const compiledEn = icList
            .map((q, i) => `Q${i + 1}: ${(q.audioText || q.questionText || '').trim()}`)
            .filter(Boolean)
            .join('\n');
          const compiledVi = icList
            .map((q, i) => `Câu ${i + 1}: ${(q.translation || q.questionText || '').trim()}`)
            .filter(Boolean)
            .join('\n');
          payload.audioUrl = '';
          payload.transcriptEn = compiledEn;
          payload.transcript = compiledEn;
          payload.transcriptVi = compiledVi;
        }
      } else if (formData.type === 'speaking_shadowing') {
        const validSentences = (formData.speaking?.sentences || [])
          .filter((s) => s.text && s.text.trim().length > 0)
          .map((s, idx) => ({
            sentenceIndex: idx + 1,
            text: s.text.trim(),
            translation: (s.translation || '').trim(),
            hint: (s.hint || '').trim(),
            maxSeconds: Number(s.maxSeconds) || 15,
            includeInChallenge: Boolean(s.includeInChallenge),
          }));

        if (validSentences.length === 0) {
          throw new Error('Bài luyện nói Shadowing cần có ít nhất 1 câu luyện nói.');
        }

        const generatedTargetText = validSentences.map((s) => s.text).join(' ');

        payload.speaking = {
          targetText: generatedTargetText,
          maxSeconds: Math.min(120, Math.max(5, validSentences.reduce((acc, s) => acc + (s.maxSeconds || 15), 0))),
          sentences: validSentences,
          keywords: formData.speaking?.keywordsText
            ? formData.speaking.keywordsText.split(',').map((k) => k.trim()).filter(Boolean)
            : [],
          contextVietnamese: formData.speaking?.contextVietnamese ? formData.speaking.contextVietnamese.trim() : (formData.transcriptVi || ''),
        };
      } else if (formData.type === 'speaking_guided') {
        const validSentences = (formData.speaking?.sentences || [])
          .filter((s) => s.text && s.text.trim().length > 0)
          .map((s, idx) => {
            const kw = s.keywordsText
              ? s.keywordsText.split(',').map((k) => k.trim()).filter(Boolean)
              : (Array.isArray(s.keywords) ? s.keywords : []);
            return {
              sentenceIndex: idx + 1,
              text: s.text.trim(),
              translation: (s.translation || '').trim(),
              hint: (s.hint || '').trim(),
              keywords: kw,
              maxSeconds: Number(s.maxSeconds) || 20,
            };
          });

        if (validSentences.length === 0) {
          throw new Error('Bài luyện nói theo câu mẫu cần có ít nhất 1 câu nói mẫu.');
        }

        const generatedTargetText = validSentences.map((s) => s.text).join(' ');
        const allKeywords = Array.from(new Set(validSentences.flatMap((s) => s.keywords || [])));

        payload.speaking = {
          targetText: (formData.speaking?.targetText && formData.speaking.targetText.trim()) || generatedTargetText,
          maxSeconds: Math.min(120, Math.max(5, validSentences.reduce((acc, s) => acc + (s.maxSeconds || 20), 0))),
          sentences: validSentences,
          keywords: allKeywords.length > 0
            ? allKeywords
            : (formData.speaking?.keywordsText ? formData.speaking.keywordsText.split(',').map((k) => k.trim()).filter(Boolean) : []),
          contextVietnamese: (formData.speaking?.contextVietnamese || '').trim(),
        };
      } else if (formData.type === 'speaking_roleplay') {
        if (!formData.speaking?.scenario || !formData.speaking.scenario.trim()) {
          throw new Error('Vui lòng nhập bối cảnh tình huống cho hội thoại nhập vai.');
        }

        const validTurns = (formData.speaking?.roleplayTurns || [])
          .filter((t) => (t.question && t.question.trim().length > 0) || (t.line && t.line.trim().length > 0))
          .map((t, idx) => {
            const q = (t.question || t.line || '').trim();
            const suggested = (t.suggestedAnswer || '').trim();
            const defaultPfx = suggested ? suggested.split(/\s+/).slice(0, 2).join(' ') : 'It is';
            const enPrefix = (t.englishPrefix || defaultPfx).trim();
            const viRest = (t.vietnameseRest || t.hint || '').trim();
            const computedHint = (enPrefix || viRest)
              ? `${enPrefix || '...'} [${viRest}]`
              : (t.hint || '').trim();
            const kw = t.keywordsText
              ? t.keywordsText.split(',').map((k) => k.trim()).filter(Boolean)
              : (Array.isArray(t.keywords) ? t.keywords : []);
            return {
              turnIndex: idx + 1,
              role: 'interviewer',
              speaker: (t.speaker || 'Bên A • Giảng viên / Khách tham quan').trim(),
              question: q,
              line: q,
              translation: (t.translation || '').trim(),
              audioUrl: (t.audioUrl || '').trim(),
              englishPrefix: enPrefix,
              vietnameseRest: viRest,
              hint: computedHint,
              suggestedAnswer: suggested,
              keywords: kw,
              maxSeconds: Number(t.maxSeconds) || 30,
            };
          });

        if (validTurns.length === 0) {
          throw new Error('Hội thoại nhập vai cần có ít nhất 1 lượt đối thoại từ Bên A.');
        }
        if (validTurns.length > MAX_ROLEPLAY_TURNS) {
          throw new Error(`Kịch bản hội thoại nhập vai chỉ được tối đa ${MAX_ROLEPLAY_TURNS} lượt đối đáp.`);
        }
        for (let i = 0; i < validTurns.length; i++) {
          if (!validTurns[i].audioUrl) {
            throw new Error(`Lượt đối thoại #${i + 1}: Vui lòng upload hoặc nhập đường dẫn file Audio riêng cho câu thoại của Bên A.`);
          }
        }

        const allTurnKeywords = Array.from(new Set(validTurns.flatMap((t) => t.keywords || [])));

        // Tự động tổng hợp bản Transcript kịch bản độc lập từ các lượt đối thoại A - B
        const compiledScriptEn = validTurns
          .map((t, i) => `Turn ${i + 1} - ${t.speaker}: ${t.question}${t.suggestedAnswer ? `\nTurn ${i + 1} - Bên B (Gợi ý): ${t.suggestedAnswer}` : ''}`)
          .join('\n\n');
        const compiledScriptVi = validTurns
          .map((t, i) => `Lượt ${i + 1} - Bên A: ${t.translation || t.question}${t.hint ? `\nLượt ${i + 1} - Bên B (Gợi ý): ${t.hint}` : ''}`)
          .join('\n\n');

        payload.audioUrl = '';
        payload.transcriptEn = compiledScriptEn;
        payload.transcript = compiledScriptEn;
        payload.transcriptVi = compiledScriptVi;

        payload.speaking = {
          scenario: formData.speaking.scenario.trim(),
          promptQuestion: validTurns[0].question,
          suggestedAnswer: validTurns[0].suggestedAnswer || '',
          maxSeconds: Math.min(120, Math.max(5, validTurns.reduce((acc, t) => acc + (t.maxSeconds || 30), 0))),
          roleplayTurns: validTurns,
          keywords: allTurnKeywords,
          targetText: validTurns.map((t) => t.suggestedAnswer || t.question).join(' '),
          contextVietnamese: (formData.speaking?.contextVietnamese || '').trim(),
        };
      } else if (formData.type.startsWith('speaking_')) {
        const kwList = formData.speaking?.keywordsText
          ? formData.speaking.keywordsText.split(',').map((k) => k.trim()).filter(Boolean)
          : [];
        const sentenceFrames = formData.speaking?.sentenceFramesText
          ? formData.speaking.sentenceFramesText.split('\n').map((s) => s.trim()).filter(Boolean)
          : [];
        const sitPrompt = (formData.speaking?.scenario || formData.speaking?.targetText || formData.speaking?.promptQuestion || '').trim();
        if (formData.type === 'speaking_situational') {
          payload.audioUrl = '';
          payload.transcriptEn = sitPrompt;
          payload.transcript = sitPrompt;
          payload.transcriptVi = (formData.speaking?.contextVietnamese || '').trim();
        }

        payload.speaking = {
          targetText: sitPrompt,
          maxSeconds: Math.min(120, Math.max(5, Number(formData.speaking?.maxSeconds) || 60)),
          promptQuestion: sitPrompt,
          suggestedAnswer: (formData.speaking?.suggestedAnswer || '').trim(),
          keywords: kwList,
          sentenceFrames,
          scenario: sitPrompt,
          contextVietnamese: (formData.speaking?.contextVietnamese || '').trim(),
          roleplayTurns: formData.speaking?.roleplayTurns || [],
        };
      }

      await api.post('/admin/exercises', { ...payload, category: 'practice' });
      setIsCreateModalOpen(false);
      setActionSuccess(`Đã tạo bài tập "${formData.title}" thành công!`);
      setTimeout(() => setActionSuccess(null), 4000);
      fetchData();
    } catch (err) {
      setFormError(err.message || 'Lỗi khi tạo bài tập');
    } finally {
      setFormSubmitting(false);
    }
  }

  // Submit sửa bài tập
  async function handleEditSubmit(e) {
    e.preventDefault();
    const exId = selectedExercise?.id;
    if (!exId) return;

    if (!formData.title.trim()) {
      setFormError('Vui lòng nhập tiêu đề bài tập');
      return;
    }

    try {
      setFormSubmitting(true);
      setFormError(null);

      const parentLesson = lessons.find((l) => l.id === formData.lessonId);
      const payload = {
        topicId: parentLesson?.topicId || formData.topicId || undefined,
        lessonId: formData.lessonId || null,
        title: formData.title.trim(),
        titleVi: (formData.titleVi || '').trim(),
        instructions: formData.instructions.trim(),
        status: formData.status,
        cefrLevel: formData.cefrLevel,
        order: Number(formData.order) || 0,
        category: 'practice',
      };

      if (formData.audioUrl !== undefined) {
        payload.audioUrl = formData.audioUrl.trim();
      }
      if (formData.transcriptEn !== undefined) {
        payload.transcriptEn = formData.transcriptEn.trim();
        payload.transcript = payload.transcriptEn;
      }
      if (formData.transcriptVi !== undefined) {
        payload.transcriptVi = formData.transcriptVi.trim();
      }

      if (
        formData.type === 'listening_general' ||
        formData.type === 'listening_mcq' ||
        formData.type === 'listening_fill_blank' ||
        formData.type === 'listening_word_order' ||
        formData.type === 'listening_image_choice'
      ) {
        payload.questions = buildQuestionsPayload(formData.type, formData);
        if (formData.type === 'listening_image_choice') {
          const icList = formData.imageChoiceQuestions || [];
          const compiledEn = icList
            .map((q, i) => `Q${i + 1}: ${(q.audioText || q.questionText || '').trim()}`)
            .filter(Boolean)
            .join('\n');
          const compiledVi = icList
            .map((q, i) => `Câu ${i + 1}: ${(q.translation || q.questionText || '').trim()}`)
            .filter(Boolean)
            .join('\n');
          payload.audioUrl = '';
          payload.transcriptEn = compiledEn;
          payload.transcript = compiledEn;
          payload.transcriptVi = compiledVi;
        }
      } else if (formData.type === 'speaking_shadowing') {
        const validSentences = (formData.speaking?.sentences || [])
          .filter((s) => s.text && s.text.trim().length > 0)
          .map((s, idx) => ({
            sentenceIndex: idx + 1,
            text: s.text.trim(),
            translation: (s.translation || '').trim(),
            hint: (s.hint || '').trim(),
            maxSeconds: Number(s.maxSeconds) || 15,
            includeInChallenge: Boolean(s.includeInChallenge),
          }));

        if (validSentences.length === 0) {
          throw new Error('Bài luyện nói Shadowing cần có ít nhất 1 câu luyện nói.');
        }

        const generatedTargetText = validSentences.map((s) => s.text).join(' ');

        payload.speaking = {
          targetText: generatedTargetText,
          maxSeconds: Math.min(120, Math.max(5, validSentences.reduce((acc, s) => acc + (s.maxSeconds || 15), 0))),
          sentences: validSentences,
          keywords: formData.speaking?.keywordsText
            ? formData.speaking.keywordsText.split(',').map((k) => k.trim()).filter(Boolean)
            : [],
          contextVietnamese: formData.speaking?.contextVietnamese ? formData.speaking.contextVietnamese.trim() : (formData.transcriptVi || ''),
        };
      } else if (formData.type === 'speaking_guided') {
        const validSentences = (formData.speaking?.sentences || [])
          .filter((s) => s.text && s.text.trim().length > 0)
          .map((s, idx) => {
            const kw = s.keywordsText
              ? s.keywordsText.split(',').map((k) => k.trim()).filter(Boolean)
              : (Array.isArray(s.keywords) ? s.keywords : []);
            return {
              sentenceIndex: idx + 1,
              text: s.text.trim(),
              translation: (s.translation || '').trim(),
              hint: (s.hint || '').trim(),
              keywords: kw,
              maxSeconds: Number(s.maxSeconds) || 20,
            };
          });

        if (validSentences.length === 0) {
          throw new Error('Bài luyện nói theo câu mẫu cần có ít nhất 1 câu nói mẫu.');
        }

        const generatedTargetText = validSentences.map((s) => s.text).join(' ');
        const allKeywords = Array.from(new Set(validSentences.flatMap((s) => s.keywords || [])));

        payload.speaking = {
          targetText: (formData.speaking?.targetText && formData.speaking.targetText.trim()) || generatedTargetText,
          maxSeconds: Math.min(120, Math.max(5, validSentences.reduce((acc, s) => acc + (s.maxSeconds || 20), 0))),
          sentences: validSentences,
          keywords: allKeywords.length > 0
            ? allKeywords
            : (formData.speaking?.keywordsText ? formData.speaking.keywordsText.split(',').map((k) => k.trim()).filter(Boolean) : []),
          contextVietnamese: (formData.speaking?.contextVietnamese || '').trim(),
        };
      } else if (formData.type === 'speaking_roleplay') {
        if (!formData.speaking?.scenario || !formData.speaking.scenario.trim()) {
          throw new Error('Vui lòng nhập bối cảnh tình huống cho hội thoại nhập vai.');
        }

        const validTurns = (formData.speaking?.roleplayTurns || [])
          .filter((t) => (t.question && t.question.trim().length > 0) || (t.line && t.line.trim().length > 0))
          .map((t, idx) => {
            const q = (t.question || t.line || '').trim();
            const suggested = (t.suggestedAnswer || '').trim();
            const defaultPfx = suggested ? suggested.split(/\s+/).slice(0, 2).join(' ') : 'It is';
            const enPrefix = (t.englishPrefix || defaultPfx).trim();
            const viRest = (t.vietnameseRest || t.hint || '').trim();
            const computedHint = (enPrefix || viRest)
              ? `${enPrefix || '...'} [${viRest}]`
              : (t.hint || '').trim();
            const kw = t.keywordsText
              ? t.keywordsText.split(',').map((k) => k.trim()).filter(Boolean)
              : (Array.isArray(t.keywords) ? t.keywords : []);
            return {
              turnIndex: idx + 1,
              role: 'interviewer',
              speaker: (t.speaker || 'Bên A • Giảng viên / Khách tham quan').trim(),
              question: q,
              line: q,
              translation: (t.translation || '').trim(),
              audioUrl: (t.audioUrl || '').trim(),
              englishPrefix: enPrefix,
              vietnameseRest: viRest,
              hint: computedHint,
              suggestedAnswer: suggested,
              keywords: kw,
              maxSeconds: Number(t.maxSeconds) || 30,
            };
          });

        if (validTurns.length === 0) {
          throw new Error('Hội thoại nhập vai cần có ít nhất 1 lượt đối thoại từ Bên A.');
        }
        if (validTurns.length > MAX_ROLEPLAY_TURNS) {
          throw new Error(`Kịch bản hội thoại nhập vai chỉ được tối đa ${MAX_ROLEPLAY_TURNS} lượt đối đáp.`);
        }
        for (let i = 0; i < validTurns.length; i++) {
          if (!validTurns[i].audioUrl) {
            throw new Error(`Lượt đối thoại #${i + 1}: Vui lòng upload hoặc nhập đường dẫn file Audio riêng cho câu thoại của Bên A.`);
          }
        }

        const allTurnKeywords = Array.from(new Set(validTurns.flatMap((t) => t.keywords || [])));

        // Tự động tổng hợp bản Transcript kịch bản độc lập từ các lượt đối thoại A - B
        const compiledScriptEn = validTurns
          .map((t, i) => `Turn ${i + 1} - ${t.speaker}: ${t.question}${t.suggestedAnswer ? `\nTurn ${i + 1} - Bên B (Gợi ý): ${t.suggestedAnswer}` : ''}`)
          .join('\n\n');
        const compiledScriptVi = validTurns
          .map((t, i) => `Lượt ${i + 1} - Bên A: ${t.translation || t.question}${t.hint ? `\nLượt ${i + 1} - Bên B (Gợi ý): ${t.hint}` : ''}`)
          .join('\n\n');

        payload.audioUrl = '';
        payload.transcriptEn = compiledScriptEn;
        payload.transcript = compiledScriptEn;
        payload.transcriptVi = compiledScriptVi;

        payload.speaking = {
          scenario: formData.speaking.scenario.trim(),
          promptQuestion: validTurns[0].question,
          suggestedAnswer: validTurns[0].suggestedAnswer || '',
          maxSeconds: Math.min(120, Math.max(5, validTurns.reduce((acc, t) => acc + (t.maxSeconds || 30), 0))),
          roleplayTurns: validTurns,
          keywords: allTurnKeywords,
          targetText: validTurns.map((t) => t.suggestedAnswer || t.question).join(' '),
          contextVietnamese: (formData.speaking?.contextVietnamese || '').trim(),
        };
      } else if (formData.type.startsWith('speaking_')) {
        const kwList = formData.speaking?.keywordsText
          ? formData.speaking.keywordsText.split(',').map((k) => k.trim()).filter(Boolean)
          : [];
        const sentenceFrames = formData.speaking?.sentenceFramesText
          ? formData.speaking.sentenceFramesText.split('\n').map((s) => s.trim()).filter(Boolean)
          : [];
        const sitPrompt = (formData.speaking?.scenario || formData.speaking?.targetText || formData.speaking?.promptQuestion || '').trim();
        if (formData.type === 'speaking_situational') {
          payload.audioUrl = '';
          payload.transcriptEn = sitPrompt;
          payload.transcript = sitPrompt;
          payload.transcriptVi = (formData.speaking?.contextVietnamese || '').trim();
        }

        payload.speaking = {
          targetText: sitPrompt,
          maxSeconds: Math.min(120, Math.max(5, Number(formData.speaking?.maxSeconds) || 60)),
          promptQuestion: sitPrompt,
          suggestedAnswer: (formData.speaking?.suggestedAnswer || '').trim(),
          keywords: kwList,
          sentenceFrames,
          scenario: sitPrompt,
          contextVietnamese: (formData.speaking?.contextVietnamese || '').trim(),
          roleplayTurns: formData.speaking?.roleplayTurns || [],
        };
      }

      await api.patch(`/admin/exercises/${exId}`, payload);
      setIsEditModalOpen(false);
      setActionSuccess(`Cập nhật bài tập "${formData.title}" thành công!`);
      setTimeout(() => setActionSuccess(null), 4000);
      fetchData();
    } catch (err) {
      setFormError(err.message || 'Lỗi khi cập nhật bài tập');
    } finally {
      setFormSubmitting(false);
    }
  }

  // Xác nhận xóa bài tập
  async function handleDeleteConfirm() {
    if (!exerciseToDelete) return;
    const exId = exerciseToDelete.id;

    try {
      setDeleteSubmitting(true);
      setError(null);
      await api.delete(`/admin/exercises/${exId}`);
      setIsDeleteModalOpen(false);
      setActionSuccess(`Đã xóa bài tập "${exerciseToDelete.title}" thành công!`);
      setExerciseToDelete(null);
      setTimeout(() => setActionSuccess(null), 4000);
      fetchData();
    } catch (err) {
      setError(err.message || 'Không thể xóa bài tập');
      setIsDeleteModalOpen(false);
    } finally {
      setDeleteSubmitting(false);
    }
  }

  // Công bố bài tập
  async function handlePublish(ex) {
    const exId = ex.id;
    try {
      setError(null);
      await api.post(`/admin/exercises/${exId}/publish`);
      setActionSuccess(`Đã công bố bài tập "${ex.title}"!`);
      setTimeout(() => setActionSuccess(null), 3000);
      fetchData();
    } catch (err) {
      setError(err.message || 'Không thể công bố bài tập');
    }
  }

  // Ẩn bài tập
  async function handleHide(ex) {
    const exId = ex.id;
    try {
      setError(null);
      await api.post(`/admin/exercises/${exId}/hide`);
      setActionSuccess(`Đã ẩn bài tập "${ex.title}"!`);
      setTimeout(() => setActionSuccess(null), 3000);
      fetchData();
    } catch (err) {
      setError(err.message || 'Không thể ẩn bài tập');
    }
  }

  // Lọc danh sách bài tập cho phương pháp đang chọn
  const filteredExercises = exercises.filter((ex) => {
    // Khớp loại bài tập (hoặc mặc định cho bài cũ)
    if (ex.type !== currentMethodObj.id) {
      // Tương thích ngược: nếu đang xem listening_mcq và bài cũ có type listening_mcq
      if (!(currentMethodObj.id === 'listening_mcq' && ex.type === 'listening_mcq')) {
        return false;
      }
    }

    // Lọc theo chủ đề
    if (selectedTopicFilter) {
      const exTopicId = ex.topicId?.id || ex.topicId;
      if (String(exTopicId) !== String(selectedTopicFilter)) return false;
    }

    // Lọc theo bài học nguồn
    if (selectedLessonFilter) {
      if (String(ex.lessonId || '') !== String(selectedLessonFilter)) return false;
    }

    // Lọc theo trạng thái
    if (statusFilter && ex.status !== statusFilter) return false;

    // Tìm kiếm
    if (!searchQuery) return true;
    const q = searchQuery.toLowerCase();
    return (
      (ex.title && ex.title.toLowerCase().includes(q)) ||
      (ex.instructions && ex.instructions.toLowerCase().includes(q))
    );
  });

  return (
    <div>
      {/* HEADER TRANG PHƯƠNG PHÁP & BÀI TẬP */}
      <div className="page-header" style={{ marginBottom: '20px' }}>
        <div>
          <div style={{ display: 'flex', alignItems: 'center', gap: '8px', marginBottom: '6px' }}>
            <span className="badge badge-sky" style={{ fontSize: '0.75rem', fontWeight: 700 }}>
              Architecture ESP Pedagogy
            </span>
            <span className="badge badge-emerald" style={{ fontSize: '0.75rem', fontWeight: 700 }}>
              2 Nhóm Luyện tập • 7 Phương pháp
            </span>
          </div>
          <h1 className="page-title" style={{ fontSize: '1.65rem' }}>
            <Layers size={28} color="var(--primary)" />
            <span>Phương pháp học và Bài tập</span>
          </h1>
          <p className="page-subtitle" style={{ fontSize: '0.9rem' }}>
            Quản lý và cấu hình chuyên biệt các dạng bài tập thực hành theo 2 nhóm Luyện nghe và Luyện nói cho sinh viên Kiến trúc.
          </p>
        </div>

        <div style={{ display: 'flex', alignItems: 'center', gap: '10px' }}>
          <button
            onClick={() => navigate('/ai-services')}
            className="btn"
            style={{
              background: 'linear-gradient(135deg, #4f46e5 0%, #7c3aed 100%)',
              color: 'white',
              boxShadow: '0 4px 12px rgba(99, 102, 241, 0.25)',
              display: 'flex',
              alignItems: 'center',
              gap: '6px',
              fontWeight: 700,
            }}
            title="Dùng AI sinh bản nháp bài học kiến trúc"
          >
            <Sparkles size={16} color="#fef08a" />
            <span>✨ AI Soạn bài</span>
          </button>

          <button
            onClick={() => navigate('/exercises')}
            className="btn btn-secondary"
            title="Quay lại mục quản lý bài học"
          >
            <BookOpen size={16} />
            <span>Quản lý Bài học</span>
          </button>

          <button onClick={handleOpenCreate} className="btn btn-primary">
            <Plus size={16} />
            <span>Thêm bài tập mới</span>
          </button>
        </div>
      </div>

      {/* THÔNG BÁO */}
      {actionSuccess && (
        <div className="alert alert-success" style={{ marginBottom: '16px' }}>
          <CheckCircle2 size={16} />
          <span>{actionSuccess}</span>
        </div>
      )}
      {error && (
        <div className="alert alert-error" style={{ marginBottom: '16px' }}>
          <AlertCircle size={16} />
          <span>{error}</span>
        </div>
      )}

      {/* 2 TABS NHÓM LỚN: LUYỆN NGHE & LUYỆN NÓI */}
      <div style={{ display: 'flex', gap: '16px', marginBottom: '20px' }}>
        {PRACTICE_GROUPS.map((grp) => {
          const Icon = grp.icon;
          const isActive = activeGroup === grp.id;
          const count = exercises.filter((e) =>
            grp.id === 'listening' ? e.type?.startsWith('listening_') : e.type?.startsWith('speaking_')
          ).length;

          return (
            <button
              key={grp.id}
              onClick={() => handleSelectGroup(grp.id)}
              className="card"
              style={{
                flex: 1,
                padding: '16px 20px',
                borderRadius: '16px',
                display: 'flex',
                alignItems: 'center',
                gap: '14px',
                cursor: 'pointer',
                border: `2px solid ${isActive ? grp.color : 'var(--border)'}`,
                background: isActive ? grp.bg : 'var(--bg-card)',
                boxShadow: isActive ? `0 4px 14px ${grp.color}25` : 'var(--shadow-sm)',
                transition: 'all 0.2s ease',
                textAlign: 'left',
              }}
            >
              <div
                style={{
                  width: '46px',
                  height: '46px',
                  borderRadius: '12px',
                  background: isActive ? grp.color : 'var(--bg-card-subtle)',
                  color: isActive ? '#fff' : grp.color,
                  display: 'flex',
                  alignItems: 'center',
                  justifyContent: 'center',
                  flexShrink: 0,
                  transition: 'all 0.2s ease',
                }}
              >
                <Icon size={24} />
              </div>
              <div style={{ flex: 1 }}>
                <div style={{ display: 'flex', alignItems: 'center', gap: '8px' }}>
                  <h3 style={{ margin: 0, fontSize: '1.1rem', fontWeight: 800, color: 'var(--text-main)' }}>
                    {grp.name}
                  </h3>
                  <span
                    className="badge"
                    style={{
                      background: isActive ? grp.color : 'var(--bg-card-subtle)',
                      color: isActive ? '#fff' : 'var(--text-dim)',
                      fontSize: '0.725rem',
                      fontWeight: 700,
                    }}
                  >
                    {grp.methods.length} phương pháp
                  </span>
                </div>
                <p style={{ margin: '2px 0 0', fontSize: '0.8rem', color: 'var(--text-muted)' }}>
                  {grp.subTitle} • {count} bài tập đã tạo
                </p>
              </div>
            </button>
          );
        })}
      </div>

      {/* THANH CHUYỂN ĐỔI CÁC PHƯƠNG PHÁP HỌC TRONG NHÓM */}
      <div
        className="card"
        style={{
          padding: '10px 14px',
          borderRadius: '16px',
          marginBottom: '20px',
          background: 'var(--bg-card)',
        }}
      >
        <div style={{ display: 'flex', gap: '8px', overflowX: 'auto', paddingBottom: '4px' }}>
          {currentGroupObj.methods.map((method) => {
            const isSelected = activeMethodId === method.id;
            const methodCount = exercises.filter((e) => e.type === method.id).length;

            return (
              <button
                key={method.id}
                onClick={() => setActiveMethodId(method.id)}
                className="btn btn-sm"
                style={{
                  borderRadius: 'var(--radius-full)',
                  padding: '8px 16px',
                  fontWeight: 700,
                  fontSize: '0.85rem',
                  display: 'flex',
                  alignItems: 'center',
                  gap: '8px',
                  background: isSelected ? currentGroupObj.color : 'var(--bg-card-subtle)',
                  color: isSelected ? '#fff' : 'var(--text-main)',
                  borderColor: isSelected ? currentGroupObj.color : 'transparent',
                  boxShadow: isSelected ? `0 2px 8px ${currentGroupObj.color}35` : 'none',
                  whiteSpace: 'nowrap',
                  transition: 'all 0.15s ease',
                }}
              >
                <span
                  style={{
                    background: isSelected ? 'rgba(255,255,255,0.25)' : 'var(--bg-card)',
                    width: '20px',
                    height: '20px',
                    borderRadius: '50%',
                    display: 'flex',
                    alignItems: 'center',
                    justifyContent: 'center',
                    fontSize: '0.75rem',
                  }}
                >
                  {method.number}
                </span>
                <span>{method.title}</span>
                <span
                  style={{
                    background: isSelected ? 'rgba(255,255,255,0.25)' : 'var(--bg-card)',
                    padding: '2px 6px',
                    borderRadius: '10px',
                    fontSize: '0.725rem',
                  }}
                >
                  {methodCount}
                </span>
              </button>
            );
          })}
        </div>
      </div>

      {/* CARD GIỚI THIỆU PHƯƠNG PHÁP SƯ PHẠM ĐANG CHỌN */}
      <div
        className="card"
        style={{
          padding: '22px 24px',
          borderRadius: '20px',
          marginBottom: '24px',
          borderLeft: `4px solid ${currentMethodObj.badgeColor}`,
          background: 'var(--bg-card)',
          boxShadow: 'var(--shadow-sm)',
        }}
      >
        <div style={{ display: 'flex', justifyContent: 'space-between', alignItems: 'flex-start', gap: '20px' }}>
          <div style={{ flex: 1 }}>
            <div style={{ display: 'flex', alignItems: 'center', gap: '8px', marginBottom: '6px' }}>
              <span
                className="badge"
                style={{
                  background: `${currentMethodObj.badgeColor}15`,
                  color: currentMethodObj.badgeColor,
                  fontWeight: 800,
                  fontSize: '0.75rem',
                }}
              >
                Phương pháp #{currentMethodObj.number}
              </span>
              <span style={{ fontSize: '0.85rem', color: 'var(--text-muted)', fontWeight: 600 }}>
                {currentMethodObj.titleEn}
              </span>
            </div>

            <h2 style={{ fontSize: '1.35rem', fontWeight: 800, color: 'var(--text-main)', margin: '0 0 8px' }}>
              {currentMethodObj.title}
            </h2>

            <p style={{ fontSize: '0.925rem', color: 'var(--text-muted)', margin: '0 0 14px', lineHeight: 1.5 }}>
              {currentMethodObj.description}
            </p>

            {/* Các đặc điểm cốt lõi */}
            <div
              style={{
                display: 'grid',
                gridTemplateColumns: 'repeat(auto-fit, minmax(280px, 1fr))',
                gap: '10px',
                background: 'var(--bg-card-subtle)',
                padding: '12px 16px',
                borderRadius: 'var(--radius-lg)',
                marginBottom: '14px',
              }}
            >
              {currentMethodObj.features.map((feat, idx) => (
                <div key={idx} style={{ display: 'flex', alignItems: 'flex-start', gap: '8px', fontSize: '0.85rem' }}>
                  <CheckCircle2 size={16} color={currentMethodObj.badgeColor} style={{ flexShrink: 0, marginTop: '2px' }} />
                  <span style={{ color: 'var(--text-main)', lineHeight: 1.4 }}>{feat}</span>
                </div>
              ))}
            </div>

            {/* Ví dụ mẫu */}
            <div style={{ fontSize: '0.85rem', color: 'var(--text-muted)' }}>
              <span style={{ fontWeight: 700, color: 'var(--text-main)', marginRight: '6px' }}>Ví dụ minh họa:</span>
              <code
                style={{
                  background: 'var(--bg-card-subtle)',
                  padding: '3px 8px',
                  borderRadius: '6px',
                  color: currentMethodObj.badgeColor,
                  border: '1px solid var(--border)',
                }}
              >
                "{currentMethodObj.example}"
              </code>
            </div>
          </div>

          <button
            onClick={handleOpenCreate}
            className="btn btn-primary"
            style={{ padding: '10px 18px', borderRadius: '12px', whiteSpace: 'nowrap' }}
          >
            <Plus size={16} />
            <span>Tạo bài tập cho phương pháp này</span>
          </button>
        </div>
      </div>

      {/* THANH LỌC BÀI TẬP */}
      <div className="card" style={{ marginBottom: '20px', padding: '12px 18px', borderRadius: '16px' }}>
        <div className="filter-bar" style={{ margin: 0 }}>
          <div className="filter-group">
            <div className="search-input-wrapper">
              <Search size={16} />
              <input
                type="text"
                placeholder="Tìm bài tập theo tiêu đề, câu hỏi..."
                value={searchQuery}
                onChange={(e) => setSearchQuery(e.target.value)}
                className="form-control"
              />
            </div>

            <select
              value={selectedTopicFilter}
              onChange={(e) => {
                setSelectedTopicFilter(e.target.value);
                setSelectedLessonFilter('');
              }}
              className="form-control"
              style={{ maxWidth: '210px' }}
            >
              <option value="">Tất cả chủ đề ({topics.length})</option>
              {topics.map((t) => (
                <option key={t.id} value={t.id}>
                  #{String(t.order || 1).padStart(2, '0')} {t.title}
                </option>
              ))}
            </select>

            <select
              value={selectedLessonFilter}
              onChange={(e) => setSelectedLessonFilter(e.target.value)}
              className="form-control"
              style={{ maxWidth: '260px' }}
            >
              <option value="">
                Tất cả bài học ({lessons.filter((l) => !selectedTopicFilter || l.topicId === selectedTopicFilter).length})
              </option>
              {lessons
                .filter((l) => !selectedTopicFilter || l.topicId === selectedTopicFilter)
                .map((l) => (
                  <option key={l.id} value={l.id}>
                    Bài {String(l.order || 1).padStart(2, '0')}: {l.title}
                  </option>
                ))}
            </select>

            <select
              value={statusFilter}
              onChange={(e) => setStatusFilter(e.target.value)}
              className="form-control"
              style={{ width: '150px' }}
            >
              <option value="">Tất cả trạng thái</option>
              <option value="published">Đã công bố</option>
              <option value="draft">Bản nháp</option>
              <option value="hidden">Đang ẩn</option>
            </select>
          </div>

          <button onClick={fetchData} className="btn btn-secondary btn-sm" disabled={loading} title="Làm mới">
            <RefreshCw size={14} className={loading ? 'spin' : ''} />
            <span>Làm mới</span>
          </button>
        </div>
      </div>

      {/* DANH SÁCH BÀI TẬP THEO PHƯƠNG PHÁP */}
      {loading ? (
        <div className="card" style={{ padding: '60px', textAlign: 'center', color: 'var(--text-muted)' }}>
          <RefreshCw size={28} className="spin" style={{ display: 'inline-block', marginBottom: '12px', color: 'var(--primary)' }} />
          <p style={{ fontWeight: 600 }}>Đang tải bài tập...</p>
        </div>
      ) : filteredExercises.length === 0 ? (
        <div className="card" style={{ padding: '50px', textAlign: 'center', borderRadius: '18px' }}>
          <HelpCircle size={44} style={{ marginBottom: '12px', color: 'var(--text-dim)', opacity: 0.6 }} />
          <h3 style={{ fontSize: '1.1rem', fontWeight: 700, color: 'var(--text-main)', marginBottom: '6px' }}>
            Chưa có bài tập nào cho phương pháp "{currentMethodObj.title}"
          </h3>
          <p style={{ color: 'var(--text-muted)', fontSize: '0.875rem', marginBottom: '16px' }}>
            Hãy nhấn vào nút bên dưới để tạo bài tập thực hành đầu tiên cho phương pháp này.
          </p>
          <button onClick={handleOpenCreate} className="btn btn-primary">
            <Plus size={16} />
            <span>Tạo bài tập mới</span>
          </button>
        </div>
      ) : (
        <div style={{ display: 'grid', gridTemplateColumns: 'repeat(auto-fill, minmax(360px, 1fr))', gap: '20px' }}>
          {filteredExercises.map((ex) => {
            const exId = ex.id;
            const isPublished = ex.status === 'published';
            const isAudioPlaying = playingId === exId;

            return (
              <div
                key={exId}
                className="card"
                style={{
                  borderRadius: '18px',
                  padding: '20px',
                  display: 'flex',
                  flexDirection: 'column',
                  border: '1px solid var(--border)',
                  boxShadow: 'var(--shadow-sm)',
                  background: 'var(--bg-card)',
                }}
              >
                {/* Header card bài tập */}
                <div style={{ display: 'flex', alignItems: 'flex-start', justifyContent: 'space-between', gap: '10px', marginBottom: '12px' }}>
                  <span
                    className="badge"
                    style={{
                      background: `${currentMethodObj.badgeColor}15`,
                      color: currentMethodObj.badgeColor,
                      fontWeight: 800,
                      fontSize: '0.725rem',
                    }}
                  >
                    #{String(ex.order || 0).padStart(2, '0')} • {currentMethodObj.titleEn}
                  </span>

                  <div>
                    {isPublished ? (
                      <span className="badge badge-published" style={{ fontSize: '0.725rem' }}>
                        <CheckCircle2 size={12} /> Đã công bố
                      </span>
                    ) : (
                      <span className="badge badge-draft" style={{ fontSize: '0.725rem' }}>
                        Bản nháp
                      </span>
                    )}
                  </div>
                </div>

                {/* Bài học nguồn */}
                {(() => {
                  const linkedLesson = lessons.find((l) => l.id === ex.lessonId);
                  const lessonLabel = linkedLesson
                    ? `Bài ${String(linkedLesson.order || 1).padStart(2, '0')}: ${linkedLesson.title}`
                    : ex.lessonTitle
                      ? `Bài ${String(ex.lessonOrder || 1).padStart(2, '0')}: ${ex.lessonTitle}`
                      : null;
                  return lessonLabel ? (
                    <div style={{ marginBottom: '8px' }}>
                      <span
                        className="badge"
                        style={{
                          background: '#f5f3ff',
                          color: '#6d28d9',
                          border: '1px solid #ddd6fe',
                          fontSize: '0.72rem',
                          fontWeight: 700,
                        }}
                      >
                        📘 {lessonLabel}
                      </span>
                    </div>
                  ) : null;
                })()}

                {/* Tiêu đề bài tập */}
                <h4 style={{ fontSize: '1.1rem', fontWeight: 800, color: 'var(--text-main)', margin: '0 0 4px', lineHeight: 1.35 }}>
                  {ex.title}
                </h4>
                {ex.titleVi && (
                  <p style={{ fontSize: '0.875rem', fontWeight: 600, color: 'var(--primary)', margin: '0 0 10px' }}>
                    🇻🇳 {ex.titleVi}
                  </p>
                )}

                <p style={{ fontSize: '0.85rem', color: 'var(--text-muted)', margin: '0 0 14px', lineHeight: 1.45 }}>
                  {ex.instructions || currentMethodObj.description}
                </p>

                {/* Song ngữ Transcript nếu có */}
                {(ex.transcriptEn || ex.transcriptVi) && (
                  <div
                    style={{
                      background: 'var(--bg-card-subtle)',
                      borderRadius: 'var(--radius-md)',
                      padding: '10px 12px',
                      fontSize: '0.8rem',
                      marginBottom: '14px',
                      border: '1px solid var(--border)',
                    }}
                  >
                    <div style={{ display: 'flex', alignItems: 'center', justifyContent: 'space-between', marginBottom: '4px' }}>
                      <span style={{ fontWeight: 700, color: '#0284c7' }}>🎧 Song ngữ Transcript:</span>
                      <span style={{ fontSize: '0.725rem', color: 'var(--text-dim)' }}>
                        {ex.transcriptEn ? 'Có EN' : ''} {ex.transcriptEn && ex.transcriptVi ? '•' : ''} {ex.transcriptVi ? 'Có VI' : ''}
                      </span>
                    </div>
                    {ex.transcriptEn && (
                      <div style={{ color: 'var(--text-main)', whiteSpace: 'nowrap', overflow: 'hidden', textOverflow: 'ellipsis' }}>
                        🇬🇧 {ex.transcriptEn}
                      </div>
                    )}
                    {ex.transcriptVi && (
                      <div style={{ color: 'var(--text-muted)', whiteSpace: 'nowrap', overflow: 'hidden', textOverflow: 'ellipsis', fontStyle: 'italic', marginTop: '2px' }}>
                        🇻🇳 {ex.transcriptVi}
                      </div>
                    )}
                  </div>
                )}

                {/* Nội dung câu hỏi hoặc kịch bản */}
                {ex.questions && ex.questions.length > 0 && (
                  <div
                    style={{
                      background: 'var(--bg-card-subtle)',
                      borderRadius: 'var(--radius-md)',
                      padding: '10px 12px',
                      fontSize: '0.825rem',
                      marginBottom: '14px',
                    }}
                  >
                    <div style={{ fontWeight: 700, color: 'var(--text-main)', marginBottom: '4px' }}>
                      Câu hỏi ({ex.questions.length}):
                    </div>
                    <div style={{ color: 'var(--text-muted)' }}>
                      {ex.questions[0]?.prompt || 'Chưa nhập nội dung câu hỏi'}
                    </div>
                  </div>
                )}

                {ex.speaking?.targetText && (
                  <div
                    style={{
                      background: 'var(--bg-card-subtle)',
                      borderRadius: 'var(--radius-md)',
                      padding: '10px 12px',
                      fontSize: '0.825rem',
                      marginBottom: '14px',
                    }}
                  >
                    <div style={{ fontWeight: 700, color: 'var(--text-main)', marginBottom: '4px' }}>
                      Câu mẫu / Đề bài:
                    </div>
                    <div style={{ color: currentMethodObj.badgeColor, fontWeight: 600 }}>
                      "{ex.speaking.targetText}"
                    </div>
                  </div>
                )}

                {/* Audio preview nếu có */}
                {ex.audioUrl && (
                  <div style={{ display: 'flex', alignItems: 'center', gap: '8px', marginBottom: '14px' }}>
                    <button
                      type="button"
                      onClick={() => toggleAudio(exId, ex.audioUrl)}
                      className={`btn ${isAudioPlaying ? 'btn-success' : 'btn-secondary'} btn-sm`}
                      style={{ fontSize: '0.75rem', padding: '4px 10px', borderRadius: '8px' }}
                    >
                      {isAudioPlaying ? <Pause size={12} /> : <Play size={12} />}
                      <span>{isAudioPlaying ? 'Dừng phát' : 'Nghe Audio'}</span>
                    </button>
                    <span style={{ fontSize: '0.725rem', color: 'var(--text-dim)' }}>R2 Audio Stream</span>
                  </div>
                )}

                {/* Chân card: Các nút thao tác */}
                <div
                  style={{
                    display: 'flex',
                    alignItems: 'center',
                    justifyContent: 'space-between',
                    paddingTop: '14px',
                    borderTop: '1px solid var(--border)',
                    marginTop: 'auto',
                  }}
                >
                  <button
                    onClick={() => setPreviewExercise(ex)}
                    className="btn btn-secondary btn-sm"
                    style={{ fontSize: '0.8rem', padding: '4px 10px', borderRadius: '8px' }}
                    title="Xem trước bài tập sinh viên"
                  >
                    <ExternalLink size={13} />
                    <span>Xem trước</span>
                  </button>

                  <div style={{ display: 'flex', alignItems: 'center', gap: '6px' }}>
                    <button
                      onClick={() => handleOpenEdit(ex)}
                      className="btn btn-secondary btn-sm"
                      style={{ padding: '6px 8px', borderRadius: '8px' }}
                      title="Chỉnh sửa bài tập"
                    >
                      <Edit3 size={14} />
                    </button>

                    {isPublished ? (
                      <button
                        onClick={() => handleHide(ex)}
                        className="btn btn-secondary btn-sm"
                        style={{ padding: '6px 8px', borderRadius: '8px' }}
                        title="Ẩn bài tập"
                      >
                        <EyeOff size={14} />
                      </button>
                    ) : (
                      <button
                        onClick={() => handlePublish(ex)}
                        className="btn btn-secondary btn-sm text-success"
                        style={{ padding: '6px 8px', borderRadius: '8px' }}
                        title="Công bố bài tập"
                      >
                        <CheckCircle2 size={14} />
                      </button>
                    )}

                    <button
                      onClick={() => handleOpenDelete(ex)}
                      className="btn btn-secondary btn-sm text-danger"
                      style={{ padding: '6px 8px', borderRadius: '8px', borderColor: '#fecaca', background: '#fef2f2' }}
                      title="Xóa bài tập"
                    >
                      <Trash2 size={14} />
                    </button>
                  </div>
                </div>
              </div>
            );
          })}
        </div>
      )}

      {/* HÀM RENDER FORM CHO CẢ TẠO MỚI VÀ CHỈNH SỬA BÀI TẬP */}
      {(() => {
        function renderExerciseForm(isEditing) {
          return (
            <form onSubmit={isEditing ? handleEditSubmit : handleCreateSubmit} style={{ display: 'flex', flexDirection: 'column', gap: '16px' }}>
              {formError && (
                <div className="alert alert-error">
                  <AlertCircle size={16} />
                  <span>{formError}</span>
                </div>
              )}

              {/* Chọn Chủ đề -> Bài học nguồn (bắt buộc) & Trình độ */}
              <div
                style={{
                  display: 'grid',
                  gridTemplateColumns: '1.15fr 1.35fr 0.9fr',
                  gap: '14px',
                }}
              >
                <div>
                  <label className="form-label required">1. Chủ đề (Topic)</label>
                  <select
                    value={formData.topicId}
                    onChange={(e) => handleTopicChange(e.target.value)}
                    className="form-control"
                    required
                  >
                    <option value="">-- Chọn chủ đề --</option>
                    {topics.map((t) => (
                      <option key={t.id} value={t.id}>
                        #{String(t.order || 1).padStart(2, '0')} {t.title} {t.titleVi ? `(${t.titleVi})` : ''}
                      </option>
                    ))}
                  </select>
                </div>

                <div>
                  <div style={{ display: 'flex', alignItems: 'center', justifyContent: 'space-between', marginBottom: '4px' }}>
                    <label className="form-label required" style={{ margin: 0 }}>
                      {(formData.type === 'speaking_roleplay' ||
                        formData.type === 'listening_image_choice' ||
                        formData.type === 'speaking_situational')
                        ? '2. Bài học liên kết (chỉ lấy ngữ cảnh)'
                        : '2. Bài học nguồn (Lesson)'}
                    </label>
                    {formData.lessonId &&
                      formData.type !== 'speaking_roleplay' &&
                      formData.type !== 'listening_image_choice' &&
                      formData.type !== 'speaking_situational' && (
                      <button
                        type="button"
                        onClick={() => handleLessonChange(formData.lessonId)}
                        style={{
                          background: 'transparent',
                          border: 'none',
                          color: '#7c3aed',
                          fontSize: '0.75rem',
                          fontWeight: 700,
                          cursor: 'pointer',
                          display: 'flex',
                          alignItems: 'center',
                          gap: '3px',
                          padding: 0,
                        }}
                        title="Đồng bộ lại Audio & Transcript từ bài học nguồn này"
                      >
                        <RefreshCw size={11} />
                        <span>Lấy từ bài học</span>
                      </button>
                    )}
                  </div>
                  <select
                    value={formData.lessonId}
                    onChange={(e) => handleLessonChange(e.target.value)}
                    className="form-control"
                    required
                  >
                    <option value="">
                      {(formData.type === 'speaking_roleplay' || formData.type === 'listening_image_choice')
                        ? '-- Chọn bài học để gắn ngữ cảnh (không lấy audio/transcript) --'
                        : '-- Chọn bài học để lấy nội dung --'}
                    </option>
                    {lessons
                      .filter((l) => !formData.topicId || l.topicId === formData.topicId)
                      .map((l) => (
                        <option key={l.id} value={l.id}>
                          Bài {String(l.order || 1).padStart(2, '0')}: {l.title} {l.titleVi ? `(${l.titleVi})` : ''}
                        </option>
                      ))}
                  </select>
                </div>

                <div>
                  <label className="form-label required">Trình độ CEFR</label>
                  <select
                    value={formData.cefrLevel}
                    onChange={(e) => setFormData((prev) => ({ ...prev, cefrLevel: e.target.value }))}
                    className="form-control"
                  >
                    <option value="A1">A1 (Cơ bản 1)</option>
                    <option value="A1-A2">A1–A2 (Cơ bản 1–2)</option>
                    <option value="A2">A2 (Cơ bản 2)</option>
                    <option value="B1">B1 (Trung cấp)</option>
                  </select>
                </div>
              </div>

              {/* Tiêu đề tiếng Anh & Tiêu đề tiếng Việt & Thứ tự */}
              <div style={{ display: 'grid', gridTemplateColumns: '1.2fr 1.2fr 0.6fr', gap: '14px' }}>
                <div>
                  <label className="form-label required">Tiêu đề bài tập (Tiếng Anh)</label>
                  <input
                    type="text"
                    placeholder="VD: Dragon Bridge Architecture Overview"
                    value={formData.title}
                    onChange={(e) => setFormData((prev) => ({ ...prev, title: e.target.value }))}
                    className="form-control"
                    required
                  />
                </div>

                <div>
                  <label className="form-label">Tiêu đề tiếng Việt</label>
                  <input
                    type="text"
                    placeholder="VD: Tổng quan kiến trúc Cầu Rồng"
                    value={formData.titleVi || ''}
                    onChange={(e) => setFormData((prev) => ({ ...prev, titleVi: e.target.value }))}
                    className="form-control"
                  />
                </div>

                <div>
                  <label className="form-label">Thứ tự (#)</label>
                  <input
                    type="number"
                    value={formData.order}
                    onChange={(e) => setFormData((prev) => ({ ...prev, order: e.target.value }))}
                    className="form-control"
                  />
                </div>
              </div>

              {/* Hướng dẫn sinh viên (ẩn bớt cho bài Chọn hình, Nhập vai & Tình huống để giao diện thoáng gọn) */}
              {formData.type !== 'listening_image_choice' &&
                formData.type !== 'speaking_roleplay' &&
                formData.type !== 'speaking_situational' && (
                <div>
                  <label className="form-label">Hướng dẫn sinh viên làm bài</label>
                  <textarea
                    rows={2}
                    value={formData.instructions}
                    onChange={(e) => setFormData((prev) => ({ ...prev, instructions: e.target.value }))}
                    className="form-control"
                  />
                </div>
              )}

              {/* THIẾT LẬP AUDIO VÀ SONG NGỮ TRANSCRIPT DÀNH CHO LUYỆN NGHE (trừ Chọn hình soạn audio/nội dung riêng từng câu) */}
              {formData.type.startsWith('listening_') && formData.type !== 'listening_image_choice' && (
                <div
                  style={{
                    background: '#f8fafc',
                    padding: '16px 18px',
                    borderRadius: 'var(--radius-lg)',
                    border: '1.5px solid #bae6fd',
                    display: 'flex',
                    flexDirection: 'column',
                    gap: '14px',
                  }}
                >
                  <div style={{ display: 'flex', alignItems: 'center', justifyContent: 'space-between', borderBottom: '1px solid #e2e8f0', paddingBottom: '8px' }}>
                    <div style={{ display: 'flex', alignItems: 'center', gap: '8px' }}>
                      <Headphones size={18} style={{ color: '#0284c7' }} />
                      <h4 style={{ margin: 0, fontSize: '0.95rem', fontWeight: 800, color: '#0369a1' }}>
                        Audio & Song ngữ Transcript (English + Tiếng Việt)
                      </h4>
                    </div>
                    <span className="badge badge-sky" style={{ fontSize: '0.725rem' }}>
                      2 Bản Transcript
                    </span>
                  </div>

                  {/* Audio File & URL */}
                  <div style={{ display: 'grid', gridTemplateColumns: '1.4fr 1fr', gap: '12px', alignItems: 'flex-start' }}>
                    <div>
                      <label className="form-label required" style={{ fontSize: '0.85rem' }}>
                        Đường dẫn Audio (URL hoặc /api/v1/audio/...)
                      </label>
                      <input
                        type="text"
                        placeholder="VD: /api/v1/audio/aud_dn_bridge hoặc URL Cloudflare R2"
                        value={formData.audioUrl || ''}
                        onChange={(e) => setFormData((prev) => ({ ...prev, audioUrl: e.target.value }))}
                        className="form-control"
                      />
                    </div>

                    <div>
                      <label className="form-label" style={{ fontSize: '0.85rem' }}>
                        Tải audio mới từ máy tính
                      </label>
                      <div style={{ display: 'flex', alignItems: 'center', gap: '8px' }}>
                        <label
                          className="btn btn-secondary"
                          style={{
                            cursor: 'pointer',
                            display: 'flex',
                            alignItems: 'center',
                            gap: '6px',
                            flex: 1,
                            justifyContent: 'center',
                            padding: '7px 10px',
                            fontSize: '0.825rem',
                          }}
                        >
                          <Upload size={14} />
                          <span>{audioUploading ? 'Đang tải...' : 'Upload file audio'}</span>
                          <input
                            type="file"
                            accept="audio/*"
                            onChange={handleAudioUploadInForm}
                            style={{ display: 'none' }}
                            disabled={audioUploading}
                          />
                        </label>
                        {formData.audioUrl && (
                          <button
                            type="button"
                            onClick={() => toggleAudio('form_preview', formData.audioUrl)}
                            className={`btn ${playingId === 'form_preview' ? 'btn-success' : 'btn-primary'} btn-sm`}
                            style={{ height: '36px', padding: '0 10px', display: 'flex', alignItems: 'center', gap: '4px' }}
                            title="Nghe thử audio"
                          >
                            {playingId === 'form_preview' ? <Pause size={14} /> : <Play size={14} />}
                            <span>{playingId === 'form_preview' ? 'Dừng' : 'Thử'}</span>
                          </button>
                        )}
                      </div>
                    </div>
                  </div>

                  {/* Dual Transcript Textareas */}
                  <div style={{ display: 'grid', gridTemplateColumns: '1fr 1fr', gap: '12px' }}>
                    <div>
                      <div style={{ display: 'flex', alignItems: 'center', justifyContent: 'space-between', marginBottom: '4px' }}>
                        <label className="form-label required" style={{ margin: 0, fontSize: '0.825rem', fontWeight: 700, color: '#0369a1' }}>
                          🇬🇧 Transcript Tiếng Anh (English)
                        </label>
                        <span style={{ fontSize: '0.725rem', color: 'var(--text-muted)' }}>
                          {(formData.transcriptEn || '').split(/\s+/).filter(Boolean).length} từ
                        </span>
                      </div>
                      <textarea
                        rows={4}
                        placeholder="Nội dung lời thoại bài nghe bằng tiếng Anh..."
                        value={formData.transcriptEn || ''}
                        onChange={(e) => setFormData((prev) => ({ ...prev, transcriptEn: e.target.value }))}
                        className="form-control"
                        style={{ fontSize: '0.85rem', lineHeight: 1.5 }}
                      />
                    </div>

                    <div>
                      <div style={{ display: 'flex', alignItems: 'center', justifyContent: 'space-between', marginBottom: '4px' }}>
                        <label className="form-label" style={{ margin: 0, fontSize: '0.825rem', fontWeight: 700, color: '#047857' }}>
                          🇻🇳 Bản dịch nghĩa Tiếng Việt
                        </label>
                        <span style={{ fontSize: '0.725rem', color: 'var(--text-muted)' }}>
                          Hỗ trợ sinh viên tra cứu
                        </span>
                      </div>
                      <textarea
                        rows={4}
                        placeholder="Bản dịch tiếng Việt tương ứng..."
                        value={formData.transcriptVi || ''}
                        onChange={(e) => setFormData((prev) => ({ ...prev, transcriptVi: e.target.value }))}
                        className="form-control"
                        style={{ fontSize: '0.85rem', lineHeight: 1.5 }}
                      />
                    </div>
                  </div>
                </div>
              )}

              {/* CẤU HÌNH CÂU HỎI TRẮC NGHIỆM (MCQ & MAIN IDEA) */}
              {(formData.type === 'listening_general' || formData.type === 'listening_mcq') && (
                <div
                  style={{
                    background: 'var(--bg-card-subtle)',
                    padding: '18px',
                    borderRadius: 'var(--radius-lg)',
                    border: '1px solid var(--border)',
                    display: 'flex',
                    flexDirection: 'column',
                    gap: '16px',
                  }}
                >
                  <div style={{ display: 'flex', alignItems: 'center', justifyContent: 'space-between', borderBottom: '1px solid var(--border)', paddingBottom: '10px' }}>
                    <div>
                      <h4 style={{ margin: 0, fontSize: '1rem', fontWeight: 800, color: 'var(--text-main)', display: 'flex', alignItems: 'center', gap: '8px' }}>
                        <span>{formData.type === 'listening_general' ? 'Câu hỏi nắm bắt ý chính (Main Idea)' : 'Cấu hình Câu hỏi Trắc nghiệm (MCQ)'}</span>
                        <span className="badge badge-sky" style={{ fontSize: '0.75rem' }}>
                          {formData.questions.length} câu hỏi
                        </span>
                        {formData.type === 'listening_mcq' && (
                          <span
                            className="badge"
                            style={{
                              fontSize: '0.75rem',
                              background: formData.questions.filter((x) => x.includeInChallenge).length === 2 ? '#fef3c7' : '#f1f5f9',
                              color: formData.questions.filter((x) => x.includeInChallenge).length === 2 ? '#b45309' : '#64748b',
                              border: '1px solid #fde68a',
                            }}
                          >
                            ⚡ Thi vượt: {formData.questions.filter((x) => x.includeInChallenge).length}/2
                          </span>
                        )}
                      </h4>
                      <p style={{ margin: '4px 0 0', fontSize: '0.8rem', color: 'var(--text-muted)' }}>
                        Mỗi câu hỏi có từ 2–6 phương án (A, B, C, D...). Chọn nút tròn để đánh dấu đáp án đúng.
                      </p>
                    </div>

                    <button
                      type="button"
                      onClick={handleAddMcqQuestion}
                      className="btn btn-primary btn-sm"
                      style={{ display: 'flex', alignItems: 'center', gap: '6px' }}
                    >
                      <Plus size={15} />
                      <span>Thêm câu hỏi</span>
                    </button>
                  </div>

                  {/* Danh sách từng câu hỏi MCQ */}
                  <div style={{ display: 'flex', flexDirection: 'column', gap: '16px' }}>
                    {formData.questions.map((q, qIdx) => {
                      const validOptions = (q.options || []).filter((o) => o.trim() !== '');
                      const hasCorrect = Boolean(q.correctAnswer && validOptions.includes(q.correctAnswer));

                      return (
                        <div
                          key={qIdx}
                          style={{
                            background: 'var(--bg-card)',
                            border: `1.5px solid ${hasCorrect ? 'var(--border)' : '#fed7aa'}`,
                            borderRadius: 'var(--radius-md)',
                            padding: '16px',
                            boxShadow: 'var(--shadow-xs)',
                            display: 'flex',
                            flexDirection: 'column',
                            gap: '12px',
                          }}
                        >
                          {/* Header câu hỏi */}
                          <div style={{ display: 'flex', alignItems: 'center', justifyContent: 'space-between', gap: '10px' }}>
                            <div style={{ display: 'flex', alignItems: 'center', gap: '8px', flexWrap: 'wrap' }}>
                              <span
                                style={{
                                  background: 'var(--primary-gradient)',
                                  color: '#fff',
                                  padding: '3px 10px',
                                  borderRadius: '12px',
                                  fontSize: '0.775rem',
                                  fontWeight: 800,
                                }}
                              >
                                Câu hỏi #{qIdx + 1}
                              </span>

                              {formData.type === 'listening_mcq' && (
                                <button
                                  type="button"
                                  onClick={() => handleToggleChallengeQuestion('questions', qIdx)}
                                  style={{
                                    padding: '3px 10px',
                                    borderRadius: '12px',
                                    fontSize: '0.725rem',
                                    fontWeight: 700,
                                    cursor: 'pointer',
                                    border: q.includeInChallenge ? '1px solid #f59e0b' : '1px solid #cbd5e1',
                                    background: q.includeInChallenge ? '#fef3c7' : '#fff',
                                    color: q.includeInChallenge ? '#b45309' : '#64748b',
                                  }}
                                  title="Chọn tối đa 2 câu để đưa vào bài Thi vượt"
                                >
                                  {q.includeInChallenge ? '⚡ Dùng thi vượt' : '⚡ Chọn thi vượt'}
                                </button>
                              )}

                              {hasCorrect ? (
                                <span className="badge badge-emerald" style={{ fontSize: '0.725rem' }}>
                                  <Check size={12} /> Đáp án đúng: {q.correctAnswer}
                                </span>
                              ) : (
                                <span className="badge badge-draft" style={{ background: '#fff7ed', color: '#c2410c', borderColor: '#fed7aa', fontSize: '0.725rem' }}>
                                  ⚠️ Chưa chọn đáp án đúng
                                </span>
                              )}
                            </div>

                            {/* Các nút di chuyển và xóa */}
                            <div style={{ display: 'flex', alignItems: 'center', gap: '4px' }}>
                              <button
                                type="button"
                                onClick={() => handleMoveMcqQuestion(qIdx, -1)}
                                disabled={qIdx === 0}
                                className="btn btn-secondary btn-sm"
                                style={{ padding: '4px 6px', borderRadius: '6px' }}
                                title="Di chuyển lên trên"
                              >
                                <ArrowUp size={13} />
                              </button>
                              <button
                                type="button"
                                onClick={() => handleMoveMcqQuestion(qIdx, 1)}
                                disabled={qIdx === formData.questions.length - 1}
                                className="btn btn-secondary btn-sm"
                                style={{ padding: '4px 6px', borderRadius: '6px' }}
                                title="Di chuyển xuống dưới"
                              >
                                <ArrowDown size={13} />
                              </button>
                              <button
                                type="button"
                                onClick={() => handleRemoveMcqQuestion(qIdx)}
                                disabled={formData.questions.length <= 1}
                                className="btn btn-secondary btn-sm"
                                style={{ padding: '4px 6px', borderRadius: '6px', color: '#dc2626' }}
                                title="Xóa câu hỏi này"
                              >
                                <Trash2 size={13} />
                              </button>
                            </div>
                          </div>

                          {/* Prompt câu hỏi (Tiếng Anh + Tiếng Việt) */}
                          <div style={{ display: 'grid', gridTemplateColumns: '1.4fr 1fr', gap: '10px' }}>
                            <div>
                              <label className="form-label required" style={{ fontSize: '0.85rem' }}>
                                Câu hỏi tiếng Anh #{qIdx + 1}
                              </label>
                              <input
                                type="text"
                                placeholder="VD: Where is the architecture studio located?"
                                value={q.prompt || ''}
                                onChange={(e) => handleUpdateMcqPrompt(qIdx, e.target.value)}
                                className="form-control"
                                required
                              />
                            </div>

                            <div>
                              <label className="form-label" style={{ fontSize: '0.85rem' }}>
                                Dịch câu hỏi tiếng Việt (Tùy chọn)
                              </label>
                              <input
                                type="text"
                                placeholder="VD: Xưởng thiết kế kiến trúc nằm ở đâu?"
                                value={q.promptVi || ''}
                                onChange={(e) => handleUpdateMcqPromptVi(qIdx, e.target.value)}
                                className="form-control"
                              />
                            </div>
                          </div>

                          {/* Options */}
                          <div>
                            <div style={{ display: 'flex', alignItems: 'center', justifyContent: 'space-between', marginBottom: '8px' }}>
                              <label className="form-label required" style={{ margin: 0, fontSize: '0.85rem' }}>
                                Các phương án lựa chọn (Click nút tròn để đặt đáp án đúng):
                              </label>
                              <span style={{ fontSize: '0.75rem', color: 'var(--text-dim)' }}>
                                {q.options.length}/6 phương án
                              </span>
                            </div>

                            <div style={{ display: 'grid', gridTemplateColumns: 'repeat(auto-fill, minmax(280px, 1fr))', gap: '10px' }}>
                              {q.options.map((opt, optIdx) => {
                                const isSelectedCorrect = Boolean(q.correctAnswer && q.correctAnswer === opt && opt.trim() !== '');
                                const optLetter = String.fromCharCode(65 + optIdx);

                                return (
                                  <div
                                    key={optIdx}
                                    style={{
                                      display: 'flex',
                                      alignItems: 'center',
                                      gap: '8px',
                                      padding: '8px 10px',
                                      borderRadius: '8px',
                                      border: isSelectedCorrect ? '2px solid #10b981' : '1px solid var(--border)',
                                      background: isSelectedCorrect ? '#f0fdf4' : 'var(--bg-card-subtle)',
                                      transition: 'all 0.15s ease',
                                    }}
                                  >
                                    <input
                                      type="radio"
                                      name={`mcq_correct_${isEditing ? 'edit_' : 'create_'}${qIdx}`}
                                      checked={isSelectedCorrect}
                                      onChange={() => handleSelectMcqCorrectAnswer(qIdx, opt)}
                                      style={{ width: '17px', height: '17px', cursor: 'pointer', accentColor: '#10b981' }}
                                      title="Chọn phương án này làm đáp án đúng"
                                    />

                                    <span
                                      style={{
                                        width: '22px',
                                        height: '22px',
                                        borderRadius: '50%',
                                        background: isSelectedCorrect ? '#10b981' : 'var(--border)',
                                        color: isSelectedCorrect ? '#fff' : 'var(--text-main)',
                                        display: 'flex',
                                        alignItems: 'center',
                                        justifyContent: 'center',
                                        fontSize: '0.75rem',
                                        fontWeight: 700,
                                        flexShrink: 0,
                                      }}
                                    >
                                      {optLetter}
                                    </span>

                                    <input
                                      type="text"
                                      placeholder={`Lựa chọn ${optLetter}...`}
                                      value={opt}
                                      onChange={(e) => handleUpdateMcqOption(qIdx, optIdx, e.target.value)}
                                      className="form-control"
                                      style={{ flex: 1, padding: '5px 8px', fontSize: '0.85rem', background: '#fff' }}
                                      required={optIdx < 2}
                                    />

                                    {isSelectedCorrect && (
                                      <span title="Đáp án đúng" style={{ color: '#10b981', flexShrink: 0 }}>
                                        <Check size={16} />
                                      </span>
                                    )}

                                    {q.options.length > 2 && (
                                      <button
                                        type="button"
                                        onClick={() => handleRemoveMcqOption(qIdx, optIdx)}
                                        className="btn btn-secondary btn-sm"
                                        style={{ padding: '3px', border: 'none', background: 'transparent', color: 'var(--text-dim)' }}
                                        title="Xóa lựa chọn này"
                                      >
                                        <X size={14} />
                                      </button>
                                    )}
                                  </div>
                                );
                              })}
                            </div>

                            {q.options.length < 6 && (
                              <button
                                type="button"
                                onClick={() => handleAddMcqOption(qIdx)}
                                className="btn btn-secondary btn-sm"
                                style={{ marginTop: '8px', fontSize: '0.8rem' }}
                              >
                                <Plus size={13} />
                                <span>Thêm phương án lựa chọn ({String.fromCharCode(65 + q.options.length)})</span>
                              </button>
                            )}
                          </div>

                          {/* Explanation */}
                          <div>
                            <label className="form-label" style={{ fontSize: '0.85rem' }}>
                              Giải thích chi tiết sau khi nộp bài
                            </label>
                            <input
                              type="text"
                              placeholder="VD: Trong đoạn audio, giảng viên nhắc đến tầng 2 của xưởng thiết kế."
                              value={q.explanation || ''}
                              onChange={(e) => handleUpdateMcqExplanation(qIdx, e.target.value)}
                              className="form-control"
                            />
                          </div>
                        </div>
                      );
                    })}
                  </div>

                  {/* Nút thêm câu hỏi trắc nghiệm to ở dưới */}
                  <button
                    type="button"
                    onClick={handleAddMcqQuestion}
                    className="btn btn-secondary"
                    style={{
                      padding: '12px',
                      borderRadius: 'var(--radius-md)',
                      border: '2px dashed var(--primary-border)',
                      background: 'var(--primary-light)',
                      color: 'var(--primary)',
                      fontWeight: 700,
                      display: 'flex',
                      alignItems: 'center',
                      justifyContent: 'center',
                      gap: '8px',
                    }}
                  >
                    <Plus size={16} />
                    <span>Thêm câu hỏi trắc nghiệm mới (#{formData.questions.length + 1})</span>
                  </button>
                </div>
              )}

              {/* CẤU HÌNH BÀI TẬP ĐIỀN TỪ CÒN THIẾU (FILL IN THE BLANKS) */}
              {formData.type === 'listening_fill_blank' && (
                <div
                  style={{
                    background: 'var(--bg-card-subtle)',
                    padding: '18px',
                    borderRadius: 'var(--radius-lg)',
                    border: '1px solid var(--border)',
                    display: 'flex',
                    flexDirection: 'column',
                    gap: '16px',
                  }}
                >
                  <div style={{ display: 'flex', alignItems: 'center', justifyContent: 'space-between', borderBottom: '1px solid var(--border)', paddingBottom: '10px' }}>
                    <div>
                      <h4 style={{ margin: 0, fontSize: '1rem', fontWeight: 800, color: 'var(--text-main)', display: 'flex', alignItems: 'center', gap: '8px' }}>
                        <span>Cấu hình Bài tập Điền từ còn thiếu (Fill in the Blanks)</span>
                        <span className="badge badge-emerald" style={{ fontSize: '0.75rem' }}>
                          {formData.fillBlankQuestions.length} câu điền từ
                        </span>
                        <span
                          className="badge"
                          style={{
                            fontSize: '0.75rem',
                            background: formData.fillBlankQuestions.filter((x) => x.includeInChallenge).length === 2 ? '#fef3c7' : '#f1f5f9',
                            color: formData.fillBlankQuestions.filter((x) => x.includeInChallenge).length === 2 ? '#b45309' : '#64748b',
                            border: '1px solid #fde68a',
                          }}
                        >
                          ⚡ Thi vượt: {formData.fillBlankQuestions.filter((x) => x.includeInChallenge).length}/2
                        </span>
                      </h4>
                      <p style={{ margin: '4px 0 0', fontSize: '0.8rem', color: 'var(--text-muted)' }}>
                        Nhập câu văn chứa ký hiệu '___' (3 dấu gạch dưới). Sinh viên sẽ nghe audio và điền từ vựng còn thiếu.
                      </p>
                    </div>

                    <div style={{ display: 'flex', alignItems: 'center', gap: '8px' }}>
                      <button
                        type="button"
                        onClick={handleAutoSplitTranscriptToFillBlank}
                        className="btn btn-primary btn-sm"
                        style={{
                          display: 'flex',
                          alignItems: 'center',
                          gap: '6px',
                          background: 'linear-gradient(135deg, #0d9488 0%, #0f766e 100%)',
                          borderColor: '#0d9488',
                          boxShadow: '0 2px 6px rgba(13, 148, 136, 0.25)',
                        }}
                        title="Tự động phân tích bản Transcript, tách từng câu và đục lỗ 1-2 từ khóa"
                      >
                        <Sparkles size={14} />
                        <span>✨ Tách câu & Đục lỗ tự động (1-2 từ/câu)</span>
                      </button>

                      <button
                        type="button"
                        onClick={handleAddFillBlankQuestion}
                        className="btn btn-secondary btn-sm"
                        style={{ display: 'flex', alignItems: 'center', gap: '6px' }}
                      >
                        <Plus size={15} />
                        <span>Thêm câu thủ công</span>
                      </button>
                    </div>
                  </div>

                  {/* Danh sách từng câu điền từ */}
                  <div style={{ display: 'flex', flexDirection: 'column', gap: '16px' }}>
                    {formData.fillBlankQuestions.map((item, fbIdx) => {
                      const blankCount = (item.prompt || '').split('___').length - 1;
                      const hasBlank = blankCount > 0;
                      const answersList = Array.isArray(item.correctAnswers) && item.correctAnswers.length > 0
                        ? item.correctAnswers
                        : (item.answer || '').split(',').map((s) => s.trim()).filter(Boolean);
                      const hasAnswer = answersList.length > 0 && answersList.every((a) => a.trim().length > 0);
                      const toolState = quickBlankTools[fbIdx] || {};

                      const parts = (item.prompt || '').split('___');

                      return (
                        <div
                          key={fbIdx}
                          style={{
                            background: 'var(--bg-card)',
                            border: `1.5px solid ${hasBlank && hasAnswer ? 'var(--border)' : '#fed7aa'}`,
                            borderRadius: 'var(--radius-md)',
                            padding: '16px',
                            boxShadow: 'var(--shadow-xs)',
                            display: 'flex',
                            flexDirection: 'column',
                            gap: '12px',
                          }}
                        >
                          {/* Header câu điền từ */}
                          <div style={{ display: 'flex', alignItems: 'center', justifyContent: 'space-between', gap: '10px' }}>
                            <div style={{ display: 'flex', alignItems: 'center', gap: '8px', flexWrap: 'wrap' }}>
                              <span
                                style={{
                                  background: '#0d9488',
                                  color: '#fff',
                                  padding: '3px 10px',
                                  borderRadius: '12px',
                                  fontSize: '0.775rem',
                                  fontWeight: 800,
                                }}
                              >
                                Câu điền từ #{fbIdx + 1}
                              </span>

                              <button
                                type="button"
                                onClick={() => handleToggleChallengeQuestion('fillBlankQuestions', fbIdx)}
                                style={{
                                  padding: '3px 10px',
                                  borderRadius: '12px',
                                  fontSize: '0.725rem',
                                  fontWeight: 700,
                                  cursor: 'pointer',
                                  border: item.includeInChallenge ? '1px solid #f59e0b' : '1px solid #cbd5e1',
                                  background: item.includeInChallenge ? '#fef3c7' : '#fff',
                                  color: item.includeInChallenge ? '#b45309' : '#64748b',
                                }}
                                title="Chọn tối đa 2 câu để đưa vào bài Thi vượt"
                              >
                                {item.includeInChallenge ? '⚡ Dùng thi vượt' : '⚡ Chọn thi vượt'}
                              </button>

                              {hasBlank ? (
                                <span className="badge badge-emerald" style={{ fontSize: '0.725rem' }}>
                                  <Sparkles size={12} /> {blankCount === 1 ? '1 chỗ trống' : `${blankCount} chỗ trống`}
                                </span>
                              ) : (
                                <span className="badge badge-draft" style={{ background: '#fef2f2', color: '#dc2626', borderColor: '#fecaca', fontSize: '0.725rem' }}>
                                  ⚠️ Cần thêm '___' vào câu
                                </span>
                              )}

                              {hasAnswer ? (
                                <span className="badge badge-sky" style={{ fontSize: '0.725rem' }}>
                                  Đáp án: <strong>{item.answer}</strong>
                                </span>
                              ) : (
                                <span className="badge badge-draft" style={{ background: '#fff7ed', color: '#c2410c', borderColor: '#fed7aa', fontSize: '0.725rem' }}>
                                  ⚠️ Chưa có đáp án chuẩn
                                </span>
                              )}
                            </div>

                            {/* Các nút điều khiển */}
                            <div style={{ display: 'flex', alignItems: 'center', gap: '4px' }}>
                              <button
                                type="button"
                                onClick={() => handleMoveFillBlankQuestion(fbIdx, -1)}
                                disabled={fbIdx === 0}
                                className="btn btn-secondary btn-sm"
                                style={{ padding: '4px 6px', borderRadius: '6px' }}
                                title="Di chuyển lên trên"
                              >
                                <ArrowUp size={13} />
                              </button>
                              <button
                                type="button"
                                onClick={() => handleMoveFillBlankQuestion(fbIdx, 1)}
                                disabled={fbIdx === formData.fillBlankQuestions.length - 1}
                                className="btn btn-secondary btn-sm"
                                style={{ padding: '4px 6px', borderRadius: '6px' }}
                                title="Di chuyển xuống dưới"
                              >
                                <ArrowDown size={13} />
                              </button>
                              <button
                                type="button"
                                onClick={() => handleRemoveFillBlankQuestion(fbIdx)}
                                disabled={formData.fillBlankQuestions.length <= 1}
                                className="btn btn-secondary btn-sm"
                                style={{ padding: '4px 6px', borderRadius: '6px', color: '#dc2626' }}
                                title="Xóa câu điền từ này"
                              >
                                <Trash2 size={13} />
                              </button>
                            </div>
                          </div>

                          {/* Ô nhập câu chứa chỗ trống */}
                          <div>
                            <div style={{ display: 'flex', alignItems: 'center', justifyContent: 'space-between', marginBottom: '6px', flexWrap: 'wrap', gap: '8px' }}>
                              <label className="form-label required" style={{ margin: 0, fontSize: '0.85rem' }}>
                                Câu văn chứa chỗ trống (Ký hiệu ___)
                              </label>

                              <div style={{ display: 'flex', alignItems: 'center', gap: '6px' }}>
                                <button
                                  type="button"
                                  onClick={() => handleInsertBlankPlaceholder(fbIdx)}
                                  className="btn btn-secondary btn-sm"
                                  style={{ padding: '3px 8px', fontSize: '0.775rem' }}
                                  title="Chèn ký hiệu ___ vào cuối câu"
                                >
                                  <Sparkles size={13} color="var(--primary)" />
                                  <span>Chèn chỗ trống '___'</span>
                                </button>

                                <button
                                  type="button"
                                  onClick={() => toggleQuickBlankTool(fbIdx)}
                                  className="btn btn-secondary btn-sm"
                                  style={{ padding: '3px 8px', fontSize: '0.775rem', borderColor: toolState.isOpen ? '#0d9488' : undefined }}
                                  title="Mở công cụ tự động đục lỗ từ câu hoàn chỉnh"
                                >
                                  <Wand2 size={13} color="#0d9488" />
                                  <span>{toolState.isOpen ? 'Đóng công cụ đục lỗ' : 'Công cụ đục lỗ tự động'}</span>
                                </button>
                              </div>
                            </div>

                            {/* Công cụ đục lỗ tự động (Collapsible Tool) */}
                            {toolState.isOpen && (
                              <div
                                style={{
                                  background: '#f0fdfa',
                                  border: '1px solid #99f6e4',
                                  borderRadius: 'var(--radius-md)',
                                  padding: '12px 14px',
                                  marginBottom: '10px',
                                  display: 'flex',
                                  flexDirection: 'column',
                                  gap: '8px',
                                }}
                              >
                                <div style={{ fontSize: '0.8rem', fontWeight: 700, color: '#0f766e', display: 'flex', alignItems: 'center', gap: '6px' }}>
                                  <Wand2 size={14} />
                                  <span>Tiện ích tạo chỗ trống nhanh: Dán câu hoàn chỉnh và chỉ định từ cần đục lỗ</span>
                                </div>

                                <div style={{ display: 'grid', gridTemplateColumns: '1.4fr 1fr auto', gap: '10px', alignItems: 'flex-end' }}>
                                  <div>
                                    <label style={{ fontSize: '0.75rem', color: '#0f766e', fontWeight: 600 }}>Câu hoàn chỉnh:</label>
                                    <input
                                      type="text"
                                      placeholder="VD: The building facade uses tempered glass panels."
                                      value={toolState.fullSentence || ''}
                                      onChange={(e) => {
                                        const val = e.target.value;
                                        setQuickBlankTools((prev) => ({
                                          ...prev,
                                          [fbIdx]: { ...prev[fbIdx], fullSentence: val, error: null },
                                        }));
                                      }}
                                      className="form-control"
                                      style={{ padding: '6px 8px', fontSize: '0.8rem', background: '#fff' }}
                                    />
                                  </div>

                                  <div>
                                    <label style={{ fontSize: '0.75rem', color: '#0f766e', fontWeight: 600 }}>Từ / cụm từ cần đục lỗ (cách nhau dấu phẩy):</label>
                                    <input
                                      type="text"
                                      placeholder="VD: Quang Tri, Da Nang"
                                      value={toolState.wordToBlank || ''}
                                      onChange={(e) => {
                                        const val = e.target.value;
                                        setQuickBlankTools((prev) => ({
                                          ...prev,
                                          [fbIdx]: { ...prev[fbIdx], wordToBlank: val, error: null },
                                        }));
                                      }}
                                      className="form-control"
                                      style={{ padding: '6px 8px', fontSize: '0.8rem', background: '#fff' }}
                                    />
                                  </div>

                                  <button
                                    type="button"
                                    onClick={() => handleApplyQuickBlank(fbIdx)}
                                    className="btn btn-primary btn-sm"
                                    style={{ background: '#0d9488', borderColor: '#0d9488', padding: '6px 14px', fontSize: '0.8rem' }}
                                  >
                                    <span>Áp dụng</span>
                                  </button>
                                </div>

                                {toolState.error && (
                                  <div
                                    style={{
                                      fontSize: '0.775rem',
                                      fontWeight: 600,
                                      color: '#b91c1c',
                                      background: '#fef2f2',
                                      border: '1px solid #fecaca',
                                      borderRadius: '8px',
                                      padding: '6px 10px',
                                    }}
                                  >
                                    ⚠️ {toolState.error}
                                  </div>
                                )}
                              </div>
                            )}

                            <textarea
                              rows={2}
                              placeholder="VD: The main facade of the building uses ___ glass panels."
                              value={item.prompt}
                              onChange={(e) => handleUpdateFillBlank(fbIdx, 'prompt', e.target.value)}
                              className="form-control"
                              required
                            />
                          </div>

                          {/* Mô phỏng tương tác trực quan câu điền từ */}
                          <div
                            style={{
                              padding: '10px 14px',
                              borderRadius: '8px',
                              background: '#f8fafc',
                              border: '1px solid var(--border)',
                            }}
                          >
                            <div style={{ fontSize: '0.75rem', fontWeight: 700, color: 'var(--text-dim)', marginBottom: '4px' }}>
                              MÔ PHỎNG HIỂN THỊ GIAO DIỆN SINH VIÊN:
                            </div>

                            {hasBlank ? (
                              <div style={{ fontSize: '0.9rem', color: 'var(--text-main)', lineHeight: 1.6 }}>
                                {parts.map((p, pIdx) => (
                                  <React.Fragment key={pIdx}>
                                    <span>{p}</span>
                                    {pIdx < parts.length - 1 && (
                                      <span
                                        style={{
                                          display: 'inline-flex',
                                          alignItems: 'center',
                                          padding: '2px 10px',
                                          borderRadius: '6px',
                                          border: '1.5px dashed #0d9488',
                                          background: '#f0fdfa',
                                          color: answersList[pIdx] ? '#0f766e' : '#94a3b8',
                                          fontWeight: 700,
                                          margin: '0 4px',
                                          fontSize: '0.85rem',
                                        }}
                                      >
                                        [ ({pIdx + 1}) {answersList[pIdx] || 'ô nhập sinh viên'} ]
                                      </span>
                                    )}
                                  </React.Fragment>
                                ))}
                              </div>
                            ) : (
                              <div style={{ fontSize: '0.825rem', color: '#dc2626', fontWeight: 600 }}>
                                ⚠️ Câu văn chưa có ký hiệu '___'. Nhấn nút "Chèn chỗ trống '___'" ở trên để sinh viên có ô điền từ.
                              </div>
                            )}
                          </div>

                          {/* Đáp án chuẩn & Biến thể chấp nhận */}
                          <div style={{ display: 'flex', flexDirection: 'column', gap: '10px' }}>
                            {blankCount >= 2 ? (
                              <div style={{ display: 'grid', gridTemplateColumns: '1fr 1fr', gap: '12px' }}>
                                <div>
                                  <label className="form-label required" style={{ fontSize: '0.85rem' }}>
                                    Đáp án Chỗ trống (1)
                                  </label>
                                  <input
                                    type="text"
                                    placeholder="VD: fire"
                                    value={answersList[0] || ''}
                                    onChange={(e) => handleUpdateBlankPart(fbIdx, 0, e.target.value)}
                                    className="form-control"
                                    required
                                  />
                                  <span style={{ fontSize: '0.725rem', color: 'var(--text-dim)' }}>
                                    Từ khóa chính xác cho ô điền thứ nhất.
                                  </span>
                                </div>
                                <div>
                                  <label className="form-label required" style={{ fontSize: '0.85rem' }}>
                                    Đáp án Chỗ trống (2)
                                  </label>
                                  <input
                                    type="text"
                                    placeholder="VD: water"
                                    value={answersList[1] || ''}
                                    onChange={(e) => handleUpdateBlankPart(fbIdx, 1, e.target.value)}
                                    className="form-control"
                                    required
                                  />
                                  <span style={{ fontSize: '0.725rem', color: 'var(--text-dim)' }}>
                                    Từ khóa chính xác cho ô điền thứ hai.
                                  </span>
                                </div>
                              </div>
                            ) : (
                              <div style={{ display: 'grid', gridTemplateColumns: '1fr 1.2fr', gap: '12px' }}>
                                <div>
                                  <label className="form-label required" style={{ fontSize: '0.85rem' }}>
                                    Đáp án chuẩn (Correct Answer)
                                  </label>
                                  <input
                                    type="text"
                                    placeholder="VD: tempered"
                                    value={item.answer}
                                    onChange={(e) => handleUpdateFillBlank(fbIdx, 'answer', e.target.value)}
                                    className="form-control"
                                    required
                                  />
                                  <span style={{ fontSize: '0.725rem', color: 'var(--text-dim)' }}>
                                    Từ chính xác sinh viên cần nghe và điền.
                                  </span>
                                </div>

                                <div>
                                  <label className="form-label" style={{ fontSize: '0.85rem' }}>
                                    Biến thể chấp nhận (Accepted Variants)
                                  </label>
                                  <input
                                    type="text"
                                    placeholder="VD: safety, laminated"
                                    value={item.variants}
                                    onChange={(e) => handleUpdateFillBlank(fbIdx, 'variants', e.target.value)}
                                    className="form-control"
                                  />
                                  <span style={{ fontSize: '0.725rem', color: 'var(--text-dim)' }}>
                                    Các từ đồng nghĩa/chính tả khác được tính đúng.
                                  </span>
                                </div>
                              </div>
                            )}
                          </div>

                          {/* Explanation */}
                          <div>
                            <label className="form-label" style={{ fontSize: '0.85rem' }}>
                              Giải thích sau khi hoàn thành (Explanation)
                            </label>
                            <input
                              type="text"
                              placeholder="VD: Kính cường lực (tempered glass) thường được ứng dụng cho mặt tiền công trình."
                              value={item.explanation}
                              onChange={(e) => handleUpdateFillBlank(fbIdx, 'explanation', e.target.value)}
                              className="form-control"
                            />
                          </div>
                        </div>
                      );
                    })}
                  </div>

                  {/* Nút thêm câu điền từ to ở dưới */}
                  <button
                    type="button"
                    onClick={handleAddFillBlankQuestion}
                    className="btn btn-secondary"
                    style={{
                      padding: '12px',
                      borderRadius: 'var(--radius-md)',
                      border: '2px dashed #99f6e4',
                      background: '#f0fdfa',
                      color: '#0d9488',
                      fontWeight: 700,
                      display: 'flex',
                      alignItems: 'center',
                      justifyContent: 'center',
                      gap: '8px',
                    }}
                  >
                    <Plus size={16} />
                    <span>Thêm câu điền từ mới (#{formData.fillBlankQuestions.length + 1})</span>
                  </button>
                </div>
              )}

              {/* CẤU HÌNH BÀI TẬP NGHE VÀ SẮP XẾP THỨ TỰ TỪ TRONG CÂU (LISTENING WORD ORDER) */}
              {formData.type === 'listening_word_order' && (
                <div
                  style={{
                    background: 'var(--bg-card-subtle)',
                    padding: '18px',
                    borderRadius: 'var(--radius-lg)',
                    border: '1.5px solid #a7f3d0',
                    display: 'flex',
                    flexDirection: 'column',
                    gap: '16px',
                  }}
                >
                  <div style={{ display: 'flex', alignItems: 'center', justifyContent: 'space-between', borderBottom: '1px solid var(--border)', paddingBottom: '10px', flexWrap: 'wrap', gap: '10px' }}>
                    <div>
                      <h4 style={{ margin: 0, fontSize: '1rem', fontWeight: 800, color: '#065f46', display: 'flex', alignItems: 'center', gap: '8px' }}>
                        <span>Cấu hình Bài tập Nghe & Sắp xếp thứ tự từ trong câu</span>
                        <span className="badge badge-emerald" style={{ fontSize: '0.75rem' }}>
                          {(formData.wordOrderQuestions || []).length} câu nghe
                        </span>
                        <span
                          className="badge"
                          style={{
                            fontSize: '0.75rem',
                            background: (formData.wordOrderQuestions || []).filter((x) => x.includeInChallenge).length === 2 ? '#fef3c7' : '#f1f5f9',
                            color: (formData.wordOrderQuestions || []).filter((x) => x.includeInChallenge).length === 2 ? '#b45309' : '#64748b',
                            border: '1px solid #fde68a',
                          }}
                        >
                          ⚡ Thi vượt: {(formData.wordOrderQuestions || []).filter((x) => x.includeInChallenge).length}/2
                        </span>
                      </h4>
                      <p style={{ margin: '4px 0 0', fontSize: '0.8rem', color: 'var(--text-muted)' }}>
                        Audio bài nghe được tự động cắt theo từng câu giống bài Nghe điền từ. Mỗi câu sẽ tách thành các ô từ (chỉ hiện từ, không icon/số) để sinh viên nghe và sắp xếp theo thứ tự đúng của câu.
                      </p>
                    </div>

                    <div style={{ display: 'flex', alignItems: 'center', gap: '8px' }}>
                      <button
                        type="button"
                        onClick={handleAutoSplitTranscriptToWordOrder}
                        className="btn btn-primary btn-sm"
                        style={{
                          display: 'flex',
                          alignItems: 'center',
                          gap: '6px',
                          background: 'linear-gradient(135deg, #10b981 0%, #059669 100%)',
                          borderColor: '#10b981',
                          boxShadow: '0 2px 6px rgba(16, 185, 129, 0.25)',
                        }}
                        title="Tự động tách từng câu từ bản Transcript thành các ô từ để sinh viên sắp xếp"
                      >
                        <Sparkles size={14} />
                        <span>✨ Tách câu & Tạo ô từ tự động từ Transcript</span>
                      </button>

                      <button
                        type="button"
                        onClick={handleAddWordOrderQuestion}
                        className="btn btn-secondary btn-sm"
                        style={{ display: 'flex', alignItems: 'center', gap: '6px' }}
                      >
                        <Plus size={15} />
                        <span>Thêm câu thủ công</span>
                      </button>
                    </div>
                  </div>

                  {/* Danh sách từng câu sắp xếp thứ tự từ */}
                  <div style={{ display: 'flex', flexDirection: 'column', gap: '14px' }}>
                    {(formData.wordOrderQuestions || []).map((item, woIdx) => {
                      const tokens = tokenizeWordOrderSentence(item.sentence);

                      return (
                        <div
                          key={woIdx}
                          style={{
                            background: 'var(--bg-card)',
                            border: `1.5px solid ${tokens.length >= 2 ? '#a7f3d0' : '#fed7aa'}`,
                            borderRadius: 'var(--radius-md)',
                            padding: '16px',
                            boxShadow: 'var(--shadow-xs)',
                            display: 'flex',
                            flexDirection: 'column',
                            gap: '12px',
                          }}
                        >
                          <div style={{ display: 'flex', alignItems: 'center', justifyContent: 'space-between', gap: '10px' }}>
                            <div style={{ display: 'flex', alignItems: 'center', gap: '8px', flexWrap: 'wrap' }}>
                              <span
                                style={{
                                  background: '#10b981',
                                  color: '#fff',
                                  padding: '3px 10px',
                                  borderRadius: '12px',
                                  fontSize: '0.775rem',
                                  fontWeight: 800,
                                }}
                              >
                                Câu #{woIdx + 1}
                              </span>
                              <button
                                type="button"
                                onClick={() => handleToggleChallengeQuestion('wordOrderQuestions', woIdx)}
                                style={{
                                  padding: '3px 10px',
                                  borderRadius: '12px',
                                  fontSize: '0.725rem',
                                  fontWeight: 700,
                                  cursor: 'pointer',
                                  border: item.includeInChallenge ? '1px solid #f59e0b' : '1px solid #cbd5e1',
                                  background: item.includeInChallenge ? '#fef3c7' : '#fff',
                                  color: item.includeInChallenge ? '#b45309' : '#64748b',
                                }}
                                title="Chọn tối đa 2 câu để đưa vào bài Thi vượt"
                              >
                                {item.includeInChallenge ? '⚡ Dùng thi vượt' : '⚡ Chọn thi vượt'}
                              </button>
                              <span className="badge badge-sky" style={{ fontSize: '0.725rem' }}>
                                {tokens.length} ô từ cần sắp xếp
                              </span>
                            </div>

                            <div style={{ display: 'flex', alignItems: 'center', gap: '4px' }}>
                              <button
                                type="button"
                                onClick={() => handleMoveWordOrderQuestion(woIdx, -1)}
                                disabled={woIdx === 0}
                                className="btn btn-secondary btn-sm"
                                style={{ padding: '4px 6px', borderRadius: '6px' }}
                                title="Di chuyển lên trên"
                              >
                                <ArrowUp size={13} />
                              </button>
                              <button
                                type="button"
                                onClick={() => handleMoveWordOrderQuestion(woIdx, 1)}
                                disabled={woIdx === (formData.wordOrderQuestions || []).length - 1}
                                className="btn btn-secondary btn-sm"
                                style={{ padding: '4px 6px', borderRadius: '6px' }}
                                title="Di chuyển xuống dưới"
                              >
                                <ArrowDown size={13} />
                              </button>
                              <button
                                type="button"
                                onClick={() => handleRemoveWordOrderQuestion(woIdx)}
                                disabled={(formData.wordOrderQuestions || []).length <= 1}
                                className="btn btn-secondary btn-sm"
                                style={{ padding: '4px 6px', borderRadius: '6px', color: '#dc2626' }}
                                title="Xóa câu này"
                              >
                                <Trash2 size={13} />
                              </button>
                            </div>
                          </div>

                          <div style={{ display: 'grid', gridTemplateColumns: '1.3fr 1fr', gap: '12px' }}>
                            <div>
                              <label className="form-label required" style={{ fontSize: '0.825rem' }}>
                                Câu tiếng Anh chuẩn (Target Sentence)
                              </label>
                              <input
                                type="text"
                                placeholder="VD: It breathes fire and water on weekend nights."
                                value={item.sentence || ''}
                                onChange={(e) => handleUpdateWordOrderQuestion(woIdx, 'sentence', e.target.value)}
                                className="form-control"
                                required
                              />
                            </div>

                            <div>
                              <label className="form-label" style={{ fontSize: '0.825rem' }}>
                                Dịch nghĩa tiếng Việt (Vietnamese Meaning)
                              </label>
                              <input
                                type="text"
                                placeholder="VD: Cầu phun lửa và nước vào các tối cuối tuần."
                                value={item.translation || ''}
                                onChange={(e) => handleUpdateWordOrderQuestion(woIdx, 'translation', e.target.value)}
                                className="form-control"
                              />
                            </div>
                          </div>

                          {/* Mô phỏng hiển thị các ô từ trên App Sinh viên (Chỉ hiện từ theo đúng thứ tự câu, không hiện icon/số) */}
                          <div
                            style={{
                              padding: '12px 14px',
                              borderRadius: '12px',
                              background: '#faf7ff',
                              border: '2px dashed #d7c8fa',
                            }}
                          >
                            <div style={{ fontSize: '0.73rem', fontWeight: 800, color: '#6c4fe0', marginBottom: '8px' }}>
                              MÔ PHỎNG CÁC Ô TỪ THEO THỨ TỰ CÂU TRÊN APP SINH VIÊN (CHỈ HIỆN TỪ):
                            </div>
                            <div style={{ display: 'flex', flexWrap: 'wrap', gap: '8px', alignItems: 'center' }}>
                              {tokens.map((word, tIdx) => (
                                <span
                                  key={tIdx}
                                  style={{
                                    display: 'inline-flex',
                                    alignItems: 'center',
                                    justifyContent: 'center',
                                    height: '36px',
                                    padding: '0 14px',
                                    borderRadius: '12px',
                                    background: '#fff',
                                    border: '2px solid #8b6cf6',
                                    color: '#6c4fe0',
                                    fontWeight: 800,
                                    fontSize: '0.875rem',
                                    boxShadow: '0 3px 0 #c5b2fa',
                                  }}
                                >
                                  {word}
                                </span>
                              ))}
                            </div>
                          </div>
                        </div>
                      );
                    })}
                  </div>

                  <button
                    type="button"
                    onClick={handleAddWordOrderQuestion}
                    className="btn btn-secondary"
                    style={{
                      padding: '12px',
                      borderRadius: 'var(--radius-md)',
                      border: '2px dashed #6ee7b7',
                      background: '#ecfdf5',
                      color: '#059669',
                      fontWeight: 700,
                      display: 'flex',
                      alignItems: 'center',
                      justifyContent: 'center',
                      gap: '8px',
                    }}
                  >
                    <Plus size={16} />
                    <span>Thêm câu sắp xếp từ mới (#{(formData.wordOrderQuestions || []).length + 1})</span>
                  </button>
                </div>
              )}

              {/* CẤU HÌNH BÀI TẬP LUYỆN NGHE CHỌN HÌNH ĐÚNG (LISTENING IMAGE CHOICE - CHỦ ĐỀ CHỈ ĐƯỜNG / MÔ TẢ) */}
              {formData.type === 'listening_image_choice' && (
                <div
                  style={{
                    background: 'var(--bg-card-subtle)',
                    padding: '18px',
                    borderRadius: 'var(--radius-lg)',
                    border: '1.5px solid #67e8f9',
                    display: 'flex',
                    flexDirection: 'column',
                    gap: '16px',
                  }}
                >
                  {/* Header gọn sạch: chỉ giữ tiêu đề ngắn + nút Thêm câu mới */}
                  <div
                    style={{
                      display: 'flex',
                      alignItems: 'center',
                      justifyContent: 'space-between',
                      borderBottom: '1px solid var(--border)',
                      paddingBottom: '10px',
                      gap: '10px',
                    }}
                  >
                    <h4
                      style={{
                        margin: 0,
                        fontSize: '0.95rem',
                        fontWeight: 800,
                        color: '#0e7490',
                        display: 'flex',
                        alignItems: 'center',
                        gap: '8px',
                      }}
                    >
                      <ImageIcon size={17} />
                      <span>Câu hỏi chọn hình</span>
                      <span className="badge badge-sky" style={{ fontSize: '0.73rem' }}>
                        {(formData.imageChoiceQuestions || []).length} câu
                      </span>
                    </h4>

                    <button
                      type="button"
                      onClick={handleAddImageChoiceQuestion}
                      className="btn btn-primary btn-sm"
                      style={{
                        display: 'flex',
                        alignItems: 'center',
                        gap: '5px',
                        background: '#0891b2',
                        borderColor: '#0891b2',
                      }}
                    >
                      <Plus size={14} />
                      <span>Thêm câu mới</span>
                    </button>
                  </div>

                  {/* Danh sách từng câu hỏi Nghe chọn hình */}
                  <div style={{ display: 'flex', flexDirection: 'column', gap: '16px' }}>
                    {(formData.imageChoiceQuestions || []).map((item, icIdx) => {
                      const opts = Array.isArray(item.options) ? item.options : [];
                      const corrId = String(item.correctOptionId || 'A').toUpperCase();

                      return (
                        <div
                          key={icIdx}
                          style={{
                            background: 'var(--bg-card)',
                            border: '1.5px solid #a5f3fc',
                            borderRadius: 'var(--radius-md)',
                            padding: '16px',
                            boxShadow: 'var(--shadow-xs)',
                            display: 'flex',
                            flexDirection: 'column',
                            gap: '14px',
                          }}
                        >
                          {/* Header câu hỏi */}
                          <div style={{ display: 'flex', alignItems: 'center', justifyContent: 'space-between', gap: '10px', flexWrap: 'wrap' }}>
                            <div style={{ display: 'flex', alignItems: 'center', gap: '8px', flexWrap: 'wrap' }}>
                              <span
                                style={{
                                  background: 'linear-gradient(135deg, #0891b2 0%, #0284c7 100%)',
                                  color: '#fff',
                                  padding: '3px 11px',
                                  borderRadius: '12px',
                                  fontSize: '0.775rem',
                                  fontWeight: 800,
                                }}
                              >
                                Câu nghe #{icIdx + 1}
                              </span>
                              <span className="badge badge-emerald" style={{ fontSize: '0.725rem' }}>
                                <Check size={12} /> Hình đúng: Phương án {corrId}
                              </span>
                            </div>

                            <div style={{ display: 'flex', alignItems: 'center', gap: '4px' }}>
                              <button
                                type="button"
                                onClick={() => handleMoveImageChoiceQuestion(icIdx, -1)}
                                disabled={icIdx === 0}
                                className="btn btn-secondary btn-sm"
                                style={{ padding: '4px 6px', borderRadius: '6px' }}
                                title="Di chuyển lên trên"
                              >
                                <ArrowUp size={13} />
                              </button>
                              <button
                                type="button"
                                onClick={() => handleMoveImageChoiceQuestion(icIdx, 1)}
                                disabled={icIdx === (formData.imageChoiceQuestions || []).length - 1}
                                className="btn btn-secondary btn-sm"
                                style={{ padding: '4px 6px', borderRadius: '6px' }}
                                title="Di chuyển xuống dưới"
                              >
                                <ArrowDown size={13} />
                              </button>
                              <button
                                type="button"
                                onClick={() => handleRemoveImageChoiceQuestion(icIdx)}
                                disabled={(formData.imageChoiceQuestions || []).length <= 1}
                                className="btn btn-secondary btn-sm"
                                style={{ padding: '4px 6px', borderRadius: '6px', color: '#dc2626' }}
                                title="Xóa câu này"
                              >
                                <Trash2 size={13} />
                              </button>
                            </div>
                          </div>

                          {/* Câu nghe tiếng Anh (Prompt) + Dịch nghĩa tiếng Việt */}
                          <div style={{ display: 'grid', gridTemplateColumns: '1.3fr 1fr', gap: '12px' }}>
                            <div>
                              <label className="form-label required" style={{ fontSize: '0.825rem' }}>
                                🔊 Câu chỉ đường / mô tả phát trong Audio (English Prompt)
                              </label>
                              <input
                                type="text"
                                placeholder="VD: From the Cham Museum, walk straight across the Dragon Bridge towards the east coast."
                                value={item.prompt || ''}
                                onChange={(e) => handleUpdateImageChoiceQuestion(icIdx, 'prompt', e.target.value)}
                                className="form-control"
                                required
                              />
                            </div>

                            <div>
                              <label className="form-label" style={{ fontSize: '0.825rem' }}>
                                🇻🇳 Dịch nghĩa câu nghe (Vietnamese Meaning)
                              </label>
                              <input
                                type="text"
                                placeholder="VD: Từ Bảo tàng Chăm, đi thẳng qua Cầu Rồng về phía bờ biển phía đông."
                                value={item.promptVi || ''}
                                onChange={(e) => handleUpdateImageChoiceQuestion(icIdx, 'promptVi', e.target.value)}
                                className="form-control"
                              />
                            </div>
                          </div>

                          {/* Câu hỏi hiển thị & Audio riêng cho câu (tùy chọn) */}
                          <div style={{ display: 'grid', gridTemplateColumns: '1.2fr 1fr', gap: '12px', alignItems: 'flex-end' }}>
                            <div>
                              <label className="form-label" style={{ fontSize: '0.8rem' }}>
                                Yêu cầu hiển thị cho sinh viên (Question Prompt)
                              </label>
                              <input
                                type="text"
                                placeholder="VD: Hình ảnh nào minh họa đúng chỉ dẫn / mô tả bạn vừa nghe?"
                                value={item.questionText || ''}
                                onChange={(e) => handleUpdateImageChoiceQuestion(icIdx, 'questionText', e.target.value)}
                                className="form-control"
                              />
                            </div>

                            <div>
                              <label className="form-label" style={{ fontSize: '0.8rem' }}>
                                Audio riêng cho câu này (Để trống sẽ tự cắt từ Audio bài học)
                              </label>
                              <div style={{ display: 'flex', alignItems: 'center', gap: '6px' }}>
                                <input
                                  type="text"
                                  placeholder="Tự động cắt theo câu hoặc dán link MP3/WAV..."
                                  value={item.audioUrl || ''}
                                  onChange={(e) => handleUpdateImageChoiceQuestion(icIdx, 'audioUrl', e.target.value)}
                                  className="form-control"
                                  style={{ flex: 1, fontSize: '0.8rem' }}
                                />
                                <label
                                  className="btn btn-secondary btn-sm"
                                  style={{
                                    cursor: questionAudioUploadingIdx === icIdx ? 'not-allowed' : 'pointer',
                                    display: 'flex',
                                    alignItems: 'center',
                                    gap: '4px',
                                    margin: 0,
                                    whiteSpace: 'nowrap',
                                  }}
                                  title="Tải file audio riêng cho câu hỏi này lên Cloudflare R2"
                                >
                                  {questionAudioUploadingIdx === icIdx ? (
                                    <RefreshCw size={13} className="spin" />
                                  ) : (
                                    <Upload size={13} />
                                  )}
                                  <span>{questionAudioUploadingIdx === icIdx ? 'Tải...' : 'Audio'}</span>
                                  <input
                                    type="file"
                                    accept="audio/*"
                                    style={{ display: 'none' }}
                                    onChange={(e) => handleUploadImageChoiceQuestionAudio(icIdx, e)}
                                    disabled={questionAudioUploadingIdx === icIdx}
                                  />
                                </label>
                                {item.audioUrl && (
                                  <button
                                    type="button"
                                    onClick={() => toggleAudio(`ic_q_${icIdx}`, item.audioUrl)}
                                    className="btn btn-primary btn-sm"
                                    style={{ padding: '6px 8px' }}
                                    title="Nghe thử audio câu này"
                                  >
                                    {playingId === `ic_q_${icIdx}` ? <Pause size={13} /> : <Play size={13} />}
                                  </button>
                                )}
                              </div>
                            </div>
                          </div>

                          {/* Lưới 4 phương án hình ảnh (A, B, C, D) */}
                          <div>
                            <div style={{ display: 'flex', alignItems: 'center', justifyContent: 'space-between', marginBottom: '8px' }}>
                              <label className="form-label required" style={{ margin: 0, fontSize: '0.85rem', color: '#0e7490' }}>
                                🖼️ 4 Phương án Hình ảnh (Bấm chọn "Đặt làm hình đúng" ở bức hình khớp với câu nghe):
                              </label>
                              <span style={{ fontSize: '0.75rem', color: 'var(--text-muted)' }}>
                                Hỗ trợ Upload ảnh lên R2, dán link ảnh hoặc chọn từ Thư viện mẫu
                              </span>
                            </div>

                            <div
                              style={{
                                display: 'grid',
                                gridTemplateColumns: 'repeat(2, 1fr)',
                                gap: '12px',
                              }}
                            >
                              {opts.map((opt, optIdx) => {
                                const optLetter = String.fromCharCode(65 + optIdx);
                                const isCorrectOpt = corrId === (opt.id || optLetter);
                                const uploadKey = `${icIdx}_${optIdx}`;
                                const isUploadingImg = imageUploadingKey === uploadKey;

                                return (
                                  <div
                                    key={optIdx}
                                    style={{
                                      borderRadius: '12px',
                                      border: isCorrectOpt ? '2.5px solid #10b981' : '1.5px solid var(--border)',
                                      background: isCorrectOpt ? '#f0fdf4' : 'var(--bg-card-subtle)',
                                      padding: '12px',
                                      display: 'flex',
                                      flexDirection: 'column',
                                      gap: '10px',
                                      transition: 'all 0.15s ease',
                                    }}
                                  >
                                    {/* Top bar của thẻ hình */}
                                    <div style={{ display: 'flex', alignItems: 'center', justifyContent: 'space-between', gap: '8px' }}>
                                      <div style={{ display: 'flex', alignItems: 'center', gap: '8px' }}>
                                        <span
                                          style={{
                                            width: '26px',
                                            height: '26px',
                                            borderRadius: '8px',
                                            background: isCorrectOpt ? '#10b981' : '#0284c7',
                                            color: '#fff',
                                            display: 'flex',
                                            alignItems: 'center',
                                            justifyContent: 'center',
                                            fontWeight: 800,
                                            fontSize: '0.8rem',
                                          }}
                                        >
                                          {optLetter}
                                        </span>
                                        <span style={{ fontSize: '0.825rem', fontWeight: 800, color: isCorrectOpt ? '#065f46' : 'var(--text-main)' }}>
                                          Hình {optLetter}
                                        </span>
                                      </div>

                                      <button
                                        type="button"
                                        onClick={() => handleUpdateImageChoiceQuestion(icIdx, 'correctOptionId', optLetter)}
                                        className={`btn btn-sm ${isCorrectOpt ? 'btn-success' : 'btn-secondary'}`}
                                        style={{
                                          padding: '4px 10px',
                                          fontSize: '0.75rem',
                                          fontWeight: 800,
                                          borderRadius: '99px',
                                          background: isCorrectOpt ? '#10b981' : '#fff',
                                          borderColor: isCorrectOpt ? '#10b981' : '#cbd5e1',
                                          color: isCorrectOpt ? '#fff' : '#475569',
                                          display: 'flex',
                                          alignItems: 'center',
                                          gap: '4px',
                                        }}
                                      >
                                        <Check size={13} />
                                        <span>{isCorrectOpt ? 'Đáp án hình đúng' : 'Đặt làm hình đúng'}</span>
                                      </button>
                                    </div>

                                    {/* Khung preview hình ảnh + nút tải ảnh / chọn thư viện */}
                                    <div
                                      style={{
                                        position: 'relative',
                                        width: '100%',
                                        height: '132px',
                                        borderRadius: '10px',
                                        overflow: 'hidden',
                                        background: '#e2e8f0',
                                        border: '1px solid #cbd5e1',
                                        display: 'flex',
                                        alignItems: 'center',
                                        justifyContent: 'center',
                                      }}
                                    >
                                      {opt.imageUrl ? (
                                        <img
                                          src={opt.imageUrl}
                                          alt={opt.label || `Hình ${optLetter}`}
                                          style={{
                                            width: '100%',
                                            height: '100%',
                                            objectFit: 'cover',
                                          }}
                                          onError={(e) => {
                                            e.currentTarget.style.display = 'none';
                                          }}
                                        />
                                      ) : (
                                        <div style={{ textAlign: 'center', color: '#64748b', fontSize: '0.775rem' }}>
                                          <ImageIcon size={24} style={{ marginBottom: '4px', opacity: 0.6 }} />
                                          <div>Chưa có hình ảnh</div>
                                        </div>
                                      )}

                                      <div
                                        style={{
                                          position: 'absolute',
                                          right: '8px',
                                          bottom: '8px',
                                          display: 'flex',
                                          gap: '6px',
                                        }}
                                      >
                                        <label
                                          style={{
                                            background: 'rgba(15, 23, 42, 0.82)',
                                            color: '#fff',
                                            padding: '5px 10px',
                                            borderRadius: '8px',
                                            fontSize: '0.725rem',
                                            fontWeight: 700,
                                            cursor: isUploadingImg ? 'not-allowed' : 'pointer',
                                            display: 'flex',
                                            alignItems: 'center',
                                            gap: '5px',
                                            backdropFilter: 'blur(4px)',
                                          }}
                                          title="Tải ảnh từ máy tính lên Cloudflare R2"
                                        >
                                          {isUploadingImg ? <RefreshCw size={12} className="spin" /> : <Upload size={12} />}
                                          <span>{isUploadingImg ? 'Đang tải...' : 'Tải ảnh R2'}</span>
                                          <input
                                            type="file"
                                            accept="image/*"
                                            style={{ display: 'none' }}
                                            onChange={(e) => handleUploadImageChoiceOptionImage(icIdx, optIdx, e)}
                                            disabled={isUploadingImg}
                                          />
                                        </label>
                                      </div>
                                    </div>

                                    {/* Chọn nhanh từ thư viện ảnh mẫu Đà Nẵng / Chỉ đường / Kiến trúc */}
                                    <div style={{ display: 'flex', alignItems: 'center', gap: '6px' }}>
                                      <select
                                        value=""
                                        onChange={(e) => {
                                          if (e.target.value) {
                                            handleApplyGalleryImageToOption(icIdx, optIdx, e.target.value);
                                          }
                                        }}
                                        className="form-control"
                                        style={{ fontSize: '0.76rem', padding: '5px 8px', background: '#fff' }}
                                      >
                                        <option value="">⚡ Chọn nhanh ảnh mẫu Đà Nẵng / Chỉ đường / Kiến trúc...</option>
                                        {IMAGE_CHOICE_GALLERY.map((g) => (
                                          <option key={g.key} value={g.key}>
                                            🖼️ {g.labelVi} ({g.label})
                                          </option>
                                        ))}
                                      </select>
                                    </div>

                                    {/* URL hình ảnh */}
                                    <div>
                                      <input
                                        type="text"
                                        placeholder="Đường dẫn URL hình ảnh (https://...)"
                                        value={opt.imageUrl || ''}
                                        onChange={(e) => handleUpdateImageChoiceOption(icIdx, optIdx, 'imageUrl', e.target.value)}
                                        className="form-control"
                                        style={{ fontSize: '0.775rem', padding: '5px 8px', background: '#fff' }}
                                        required
                                      />
                                    </div>

                                    {/* Nhãn mô tả hình (EN + VI) */}
                                    <div style={{ display: 'grid', gridTemplateColumns: '1fr 1fr', gap: '6px' }}>
                                      <input
                                        type="text"
                                        placeholder="Mô tả hình (EN)..."
                                        value={opt.label || ''}
                                        onChange={(e) => handleUpdateImageChoiceOption(icIdx, optIdx, 'label', e.target.value)}
                                        className="form-control"
                                        style={{ fontSize: '0.775rem', padding: '5px 8px', background: '#fff' }}
                                      />
                                      <input
                                        type="text"
                                        placeholder="Mô tả hình (VI)..."
                                        value={opt.labelVi || ''}
                                        onChange={(e) => handleUpdateImageChoiceOption(icIdx, optIdx, 'labelVi', e.target.value)}
                                        className="form-control"
                                        style={{ fontSize: '0.775rem', padding: '5px 8px', background: '#fff' }}
                                      />
                                    </div>
                                  </div>
                                );
                              })}
                            </div>
                          </div>

                          {/* Giải thích đáp án */}
                          <div>
                            <label className="form-label" style={{ fontSize: '0.825rem' }}>
                              💡 Giải thích vì sao hình {corrId} là đáp án đúng (hiển thị sau khi sinh viên chọn hình)
                            </label>
                            <input
                              type="text"
                              placeholder="VD: Lan chỉ đường đi thẳng qua Cầu Rồng về hướng bờ biển phía đông — khớp với hình A."
                              value={item.explanation || ''}
                              onChange={(e) => handleUpdateImageChoiceQuestion(icIdx, 'explanation', e.target.value)}
                              className="form-control"
                            />
                          </div>
                        </div>
                      );
                    })}
                  </div>

                  <button
                    type="button"
                    onClick={handleAddImageChoiceQuestion}
                    className="btn btn-secondary"
                    style={{
                      padding: '12px',
                      borderRadius: 'var(--radius-md)',
                      border: '2px dashed #67e8f9',
                      background: '#ecfeff',
                      color: '#0e7490',
                      fontWeight: 700,
                      display: 'flex',
                      alignItems: 'center',
                      justifyContent: 'center',
                      gap: '8px',
                    }}
                  >
                    <Plus size={16} />
                    <span>Thêm câu nghe chọn hình mới (#{(formData.imageChoiceQuestions || []).length + 1})</span>
                  </button>
                </div>
              )}

              {/* PHƯƠNG PHÁP NGHE VÀ NHẮC LẠI (SHADOWING TECHNIQUE) */}
              {formData.type === 'speaking_shadowing' && (
                <div
                  style={{
                    background: 'var(--bg-card-subtle)',
                    padding: '20px',
                    borderRadius: 'var(--radius-lg)',
                    border: '1.5px solid #ddd6fe',
                    display: 'flex',
                    flexDirection: 'column',
                    gap: '18px',
                  }}
                >
                  {/* Header Section */}
                  <div
                    style={{
                      display: 'flex',
                      alignItems: 'center',
                      justifyContent: 'space-between',
                      flexWrap: 'wrap',
                      gap: '12px',
                      paddingBottom: '14px',
                      borderBottom: '1px solid #e2e8f0',
                    }}
                  >
                    <div>
                      <div style={{ display: 'flex', alignItems: 'center', gap: '8px', flexWrap: 'wrap' }}>
                        <span
                          style={{
                            background: '#7c3aed',
                            color: '#fff',
                            padding: '4px 10px',
                            borderRadius: '8px',
                            fontSize: '0.75rem',
                            fontWeight: 800,
                            display: 'flex',
                            alignItems: 'center',
                            gap: '5px',
                          }}
                        >
                          <Mic size={14} />
                          <span>SHADOWING TECHNIQUE</span>
                        </span>
                        <span className="badge badge-sky" style={{ fontSize: '0.75rem' }}>
                          {formData.speaking?.sentences?.length || 0} câu luyện nói
                        </span>
                        <span
                          className="badge"
                          style={{
                            fontSize: '0.75rem',
                            background: (formData.speaking?.sentences || []).filter((x) => x.includeInChallenge).length === 2 ? '#fef3c7' : '#f1f5f9',
                            color: (formData.speaking?.sentences || []).filter((x) => x.includeInChallenge).length === 2 ? '#b45309' : '#64748b',
                            border: '1px solid #fde68a',
                          }}
                        >
                          ⚡ Thi vượt: {(formData.speaking?.sentences || []).filter((x) => x.includeInChallenge).length}/2
                        </span>
                        {formData.audioUrl ? (
                          <span className="badge badge-emerald" style={{ fontSize: '0.75rem' }}>
                            <Check size={12} /> Đã có Audio
                          </span>
                        ) : (
                          <span className="badge badge-draft" style={{ background: '#fef2f2', color: '#dc2626', borderColor: '#fecaca', fontSize: '0.75rem' }}>
                            ⚠️ Cần file Audio
                          </span>
                        )}
                      </div>
                      <h4 style={{ margin: '8px 0 2px', fontSize: '1.05rem', fontWeight: 800, color: 'var(--text-main)' }}>
                        Cấu hình Luyện nói: Nghe và Nhắc lại (Shadowing)
                      </h4>
                      <p style={{ margin: 0, fontSize: '0.825rem', color: 'var(--text-muted)' }}>
                        Cấu hình Audio nghe mẫu, Bản Transcript song ngữ và danh sách câu luyện nói Shadowing từng câu.
                      </p>
                    </div>

                    {formData.lessonId && (
                      <button
                        type="button"
                        onClick={handleCopyFromParentLesson}
                        className="btn btn-secondary btn-sm"
                        style={{ display: 'flex', alignItems: 'center', gap: '6px', fontSize: '0.8rem' }}
                        title="Đồng bộ Audio và Transcript từ bài học cha đã chọn"
                      >
                        <Sparkles size={14} color="#7c3aed" />
                        <span>Sao chép từ bài học cha</span>
                      </button>
                    )}
                  </div>

                  {/* PHẦN 1: AUDIO LUYỆN NGHE & TRÌNH PHÁT THỬ NGHIỆM */}
                  <div
                    style={{
                      background: 'var(--bg-card)',
                      padding: '16px',
                      borderRadius: 'var(--radius-md)',
                      border: '1px solid var(--border)',
                      boxShadow: 'var(--shadow-xs)',
                      display: 'flex',
                      flexDirection: 'column',
                      gap: '12px',
                    }}
                  >
                    <div style={{ display: 'flex', alignItems: 'center', justifyContent: 'space-between', flexWrap: 'wrap', gap: '6px' }}>
                      <label className="form-label required" style={{ margin: 0, display: 'flex', alignItems: 'center', gap: '8px' }}>
                        <Volume2 size={16} color="#7c3aed" />
                        <span>1. Audio luyện nghe mẫu (Audio Source)</span>
                      </label>
                      <span style={{ fontSize: '0.75rem', color: 'var(--text-muted)' }}>
                        Hỗ trợ link Cloudflare R2 / URL âm thanh MP3
                      </span>
                    </div>

                    <div style={{ display: 'grid', gridTemplateColumns: '1fr auto', gap: '10px', alignItems: 'center' }}>
                      <input
                        type="text"
                        placeholder="https://... hoặc bấm nút Tải MP3 để upload lên R2"
                        value={formData.audioUrl || ''}
                        onChange={(e) => setFormData((prev) => ({ ...prev, audioUrl: e.target.value }))}
                        className="form-control"
                        style={{ background: '#fff' }}
                      />

                      <div style={{ display: 'flex', alignItems: 'center', gap: '8px' }}>
                        <label
                          className="btn btn-secondary btn-sm"
                          style={{
                            margin: 0,
                            cursor: audioUploading ? 'not-allowed' : 'pointer',
                            display: 'flex',
                            alignItems: 'center',
                            gap: '6px',
                          }}
                        >
                          {audioUploading ? <RefreshCw size={14} className="spin" /> : <Upload size={14} />}
                          <span>{audioUploading ? 'Đang tải...' : 'Tải MP3'}</span>
                          <input
                            type="file"
                            accept="audio/*"
                            style={{ display: 'none' }}
                            onChange={handleAudioUploadInForm}
                            disabled={audioUploading}
                          />
                        </label>

                        {formData.audioUrl && (
                          <button
                            type="button"
                            onClick={() => toggleFormAudio(formData.audioUrl)}
                            className="btn btn-primary btn-sm"
                            style={{
                              background: formAudioPlaying ? '#dc2626' : '#7c3aed',
                              borderColor: formAudioPlaying ? '#dc2626' : '#7c3aed',
                              display: 'flex',
                              alignItems: 'center',
                              gap: '6px',
                            }}
                          >
                            {formAudioPlaying ? <Pause size={14} /> : <Play size={14} />}
                            <span>{formAudioPlaying ? 'Dừng audio' : 'Nghe thử'}</span>
                          </button>
                        )}
                      </div>
                    </div>

                    {formData.audioUrl ? (
                      <div
                        style={{
                          display: 'flex',
                          alignItems: 'center',
                          gap: '8px',
                          padding: '8px 12px',
                          borderRadius: '6px',
                          background: '#f5f3ff',
                          border: '1px solid #ddd6fe',
                          fontSize: '0.8rem',
                          color: '#6d28d9',
                        }}
                      >
                        <Headphones size={15} />
                        <span style={{ flex: 1, overflow: 'hidden', textOverflow: 'ellipsis', whiteSpace: 'nowrap' }}>
                          Nguồn audio nghe mẫu: <strong>{formData.audioUrl}</strong>
                        </span>
                      </div>
                    ) : (
                      <div style={{ fontSize: '0.8rem', color: '#c2410c' }}>
                        💡 Vui lòng nhập link MP3 hoặc bấm "Tải MP3" lên Cloudflare R2 để sinh viên có âm thanh nghe mẫu khi shadowing.
                      </div>
                    )}
                  </div>

                  {/* PHẦN 2: BẢN TRANSCRIPT ĐẦY ĐỦ (SONG NGỮ ANH - VIỆT) */}
                  <div
                    style={{
                      background: 'var(--bg-card)',
                      padding: '16px',
                      borderRadius: 'var(--radius-md)',
                      border: '1px solid var(--border)',
                      boxShadow: 'var(--shadow-xs)',
                      display: 'flex',
                      flexDirection: 'column',
                      gap: '14px',
                    }}
                  >
                    <div style={{ display: 'flex', alignItems: 'center', justifyContent: 'space-between', flexWrap: 'wrap', gap: '8px' }}>
                      <label className="form-label required" style={{ margin: 0, display: 'flex', alignItems: 'center', gap: '8px' }}>
                        <FileText size={16} color="#7c3aed" />
                        <span>2. Bản Transcript hoàn chỉnh để nói theo</span>
                      </label>

                      <button
                        type="button"
                        onClick={handleAutoSplitTranscriptToSentences}
                        className="btn btn-primary btn-sm"
                        style={{
                          background: 'linear-gradient(135deg, #7c3aed 0%, #9333ea 100%)',
                          borderColor: '#7c3aed',
                          display: 'flex',
                          alignItems: 'center',
                          gap: '6px',
                          fontSize: '0.8rem',
                          boxShadow: '0 2px 6px rgba(124, 58, 237, 0.25)',
                        }}
                        title="Tự động phân tách transcript thành các câu luyện nói độc lập bên dưới"
                      >
                        <Wand2 size={14} />
                        <span>Tách câu tự động từ Transcript</span>
                      </button>
                    </div>

                    <div style={{ display: 'grid', gridTemplateColumns: '1.2fr 1fr', gap: '14px' }}>
                      {/* Transcript Tiếng Anh */}
                      <div>
                        <div style={{ display: 'flex', alignItems: 'center', justifyContent: 'space-between', marginBottom: '6px' }}>
                          <span style={{ fontSize: '0.825rem', fontWeight: 700, color: '#334155' }}>
                            Transcript Tiếng Anh (English) *
                          </span>
                          <span style={{ fontSize: '0.725rem', color: 'var(--text-dim)' }}>
                            {(formData.transcriptEn || '').split(/\s+/).filter(Boolean).length} từ
                          </span>
                        </div>
                        <textarea
                          rows={4}
                          placeholder="Nhập toàn bộ đoạn văn tiếng Anh để sinh viên nghe và nói theo..."
                          value={formData.transcriptEn || ''}
                          onChange={(e) => setFormData((prev) => ({ ...prev, transcriptEn: e.target.value }))}
                          className="form-control"
                          style={{ fontSize: '0.875rem', lineHeight: 1.6 }}
                          required
                        />
                      </div>

                      {/* Bản dịch Tiếng Việt */}
                      <div>
                        <div style={{ display: 'flex', alignItems: 'center', justifyContent: 'space-between', marginBottom: '6px' }}>
                          <span style={{ fontSize: '0.825rem', fontWeight: 700, color: '#334155' }}>
                            Bản dịch Tiếng Việt (Vietnamese Meaning)
                          </span>
                          <span style={{ fontSize: '0.725rem', color: 'var(--text-dim)' }}>
                            Ý nghĩa kiến trúc
                          </span>
                        </div>
                        <textarea
                          rows={4}
                          placeholder="Nhập bản dịch tiếng Việt giúp sinh viên hiểu rõ ngữ cảnh kiến trúc..."
                          value={formData.transcriptVi || ''}
                          onChange={(e) => setFormData((prev) => ({ ...prev, transcriptVi: e.target.value }))}
                          className="form-control"
                          style={{ fontSize: '0.875rem', lineHeight: 1.6 }}
                        />
                      </div>
                    </div>
                  </div>

                  {/* PHẦN 3: LUYỆN NÓI THEO TỪNG CÂU TRONG TRANSCRIPT */}
                  <div
                    style={{
                      background: 'var(--bg-card)',
                      padding: '16px',
                      borderRadius: 'var(--radius-md)',
                      border: '1.5px solid #c4b5fd',
                      boxShadow: 'var(--shadow-xs)',
                      display: 'flex',
                      flexDirection: 'column',
                      gap: '14px',
                    }}
                  >
                    <div style={{ display: 'flex', alignItems: 'center', justifyContent: 'space-between', flexWrap: 'wrap', gap: '10px' }}>
                      <div>
                        <h4 style={{ margin: 0, fontSize: '0.975rem', fontWeight: 800, color: '#4c1d95', display: 'flex', alignItems: 'center', gap: '8px' }}>
                          <Mic size={16} />
                          <span>3. Danh sách câu luyện nói theo Transcript ({formData.speaking?.sentences?.length || 0} câu)</span>
                        </h4>
                        <p style={{ margin: '4px 0 0', fontSize: '0.8rem', color: 'var(--text-muted)' }}>
                          Sinh viên sẽ luyện nói lần lượt từng câu: Nghe câu mẫu → Nói theo từng câu → Nhận phản hồi so khớp từ.
                        </p>
                      </div>

                      <div style={{ display: 'flex', alignItems: 'center', gap: '8px' }}>
                        <button
                          type="button"
                          onClick={handleAutoSplitTranscriptToSentences}
                          className="btn btn-secondary btn-sm"
                          style={{ display: 'flex', alignItems: 'center', gap: '6px', fontSize: '0.8rem' }}
                        >
                          <Wand2 size={13} color="#7c3aed" />
                          <span>Tách lại từ Transcript</span>
                        </button>

                        <button
                          type="button"
                          onClick={handleAddShadowingSentence}
                          className="btn btn-primary btn-sm"
                          style={{ background: '#7c3aed', borderColor: '#7c3aed', display: 'flex', alignItems: 'center', gap: '6px', fontSize: '0.8rem' }}
                        >
                          <Plus size={14} />
                          <span>Thêm câu luyện nói</span>
                        </button>
                      </div>
                    </div>

                    {/* Danh sách từng câu Shadowing */}
                    <div style={{ display: 'flex', flexDirection: 'column', gap: '12px' }}>
                      {(formData.speaking?.sentences || []).map((sent, sIdx) => (
                        <div
                          key={sIdx}
                          style={{
                            background: '#fcfaff',
                            border: '1px solid #e9d5ff',
                            borderRadius: '8px',
                            padding: '14px',
                            display: 'flex',
                            flexDirection: 'column',
                            gap: '10px',
                          }}
                        >
                          {/* Header câu */}
                          <div style={{ display: 'flex', alignItems: 'center', justifyContent: 'space-between' }}>
                            <div style={{ display: 'flex', alignItems: 'center', gap: '8px' }}>
                              <span
                                style={{
                                  background: '#7c3aed',
                                  color: '#fff',
                                  padding: '2px 9px',
                                  borderRadius: '12px',
                                  fontSize: '0.75rem',
                                  fontWeight: 800,
                                }}
                              >
                                Câu #{sIdx + 1}
                              </span>
                              <button
                                type="button"
                                onClick={() => handleToggleChallengeQuestion('shadowingSentences', sIdx)}
                                style={{
                                  padding: '2px 9px',
                                  borderRadius: '12px',
                                  fontSize: '0.725rem',
                                  fontWeight: 700,
                                  cursor: 'pointer',
                                  border: sent.includeInChallenge ? '1px solid #f59e0b' : '1px solid #cbd5e1',
                                  background: sent.includeInChallenge ? '#fef3c7' : '#fff',
                                  color: sent.includeInChallenge ? '#b45309' : '#64748b',
                                }}
                                title="Chọn tối đa 2 câu để đưa vào bài Thi vượt"
                              >
                                {sent.includeInChallenge ? '⚡ Dùng thi vượt' : '⚡ Chọn thi vượt'}
                              </button>
                              <span style={{ fontSize: '0.775rem', color: 'var(--text-muted)' }}>
                                {sent.text ? `${sent.text.split(/\s+/).filter(Boolean).length} từ` : 'Chưa có nội dung'}
                              </span>
                            </div>

                            {/* Nút di chuyển & xóa */}
                            <div style={{ display: 'flex', alignItems: 'center', gap: '4px' }}>
                              <button
                                type="button"
                                onClick={() => handleMoveShadowingSentence(sIdx, -1)}
                                disabled={sIdx === 0}
                                className="btn btn-secondary btn-sm"
                                style={{ padding: '3px 6px', borderRadius: '6px' }}
                                title="Di chuyển lên trên"
                              >
                                <ArrowUp size={13} />
                              </button>
                              <button
                                type="button"
                                onClick={() => handleMoveShadowingSentence(sIdx, 1)}
                                disabled={sIdx === (formData.speaking?.sentences || []).length - 1}
                                className="btn btn-secondary btn-sm"
                                style={{ padding: '3px 6px', borderRadius: '6px' }}
                                title="Di chuyển xuống dưới"
                              >
                                <ArrowDown size={13} />
                              </button>
                              <button
                                type="button"
                                onClick={() => handleRemoveShadowingSentence(sIdx)}
                                disabled={(formData.speaking?.sentences || []).length <= 1}
                                className="btn btn-secondary btn-sm"
                                style={{ padding: '3px 6px', borderRadius: '6px', color: '#dc2626' }}
                                title="Xóa câu này"
                              >
                                <Trash2 size={13} />
                              </button>
                            </div>
                          </div>

                          {/* Nội dung câu tiếng Anh */}
                          <div>
                            <label className="form-label required" style={{ fontSize: '0.8rem', marginBottom: '4px' }}>
                              Câu tiếng Anh cần nói (Target Sentence)
                            </label>
                            <textarea
                              rows={2}
                              placeholder="VD: I am a first-year architecture student at Hanoi University of Civil Engineering."
                              value={sent.text || ''}
                              onChange={(e) => handleUpdateShadowingSentence(sIdx, 'text', e.target.value)}
                              className="form-control"
                              style={{ fontSize: '0.875rem', fontWeight: 600, color: '#1e1b4b' }}
                              required
                            />
                          </div>

                          {/* Bản dịch & Gợi ý & Thời lượng */}
                          <div style={{ display: 'grid', gridTemplateColumns: '1.4fr 1fr 120px', gap: '10px' }}>
                            <div>
                              <label className="form-label" style={{ fontSize: '0.8rem', marginBottom: '4px' }}>
                                Dịch nghĩa tiếng Việt
                              </label>
                              <input
                                type="text"
                                placeholder="VD: Tôi là sinh viên năm nhất ngành Kiến trúc..."
                                value={sent.translation || ''}
                                onChange={(e) => handleUpdateShadowingSentence(sIdx, 'translation', e.target.value)}
                                className="form-control"
                                style={{ fontSize: '0.825rem' }}
                              />
                            </div>

                            <div>
                              <label className="form-label" style={{ fontSize: '0.8rem', marginBottom: '4px' }}>
                                Gợi ý phát âm / Trọng âm
                              </label>
                              <input
                                type="text"
                                placeholder="VD: Nhấn trọng âm vào 'architecture'..."
                                value={sent.hint || ''}
                                onChange={(e) => handleUpdateShadowingSentence(sIdx, 'hint', e.target.value)}
                                className="form-control"
                                style={{ fontSize: '0.825rem' }}
                              />
                            </div>

                            <div>
                              <label className="form-label" style={{ fontSize: '0.8rem', marginBottom: '4px' }}>
                                Thời lượng (giây)
                              </label>
                              <input
                                type="number"
                                min="5"
                                max="60"
                                value={sent.maxSeconds || 15}
                                onChange={(e) => handleUpdateShadowingSentence(sIdx, 'maxSeconds', e.target.value)}
                                className="form-control"
                                style={{ fontSize: '0.825rem' }}
                              />
                            </div>
                          </div>
                        </div>
                      ))}

                      {/* Nút thêm câu lớn ở cuối danh sách */}
                      <button
                        type="button"
                        onClick={handleAddShadowingSentence}
                        className="btn btn-secondary"
                        style={{
                          padding: '10px',
                          borderRadius: 'var(--radius-md)',
                          border: '2px dashed #c4b5fd',
                          background: '#faf5ff',
                          color: '#7c3aed',
                          fontWeight: 700,
                          display: 'flex',
                          alignItems: 'center',
                          justifyContent: 'center',
                          gap: '8px',
                        }}
                      >
                        <Plus size={16} />
                        <span>Thêm câu luyện nói mới (#{(formData.speaking?.sentences || []).length + 1})</span>
                      </button>
                    </div>

                    {/* Mô phỏng tương tác sinh viên luyện Shadowing từng câu */}
                    <div
                      style={{
                        padding: '12px 16px',
                        borderRadius: '8px',
                        background: '#f8fafc',
                        border: '1px solid var(--border)',
                        display: 'flex',
                        flexDirection: 'column',
                        gap: '8px',
                      }}
                    >
                      <div style={{ fontSize: '0.75rem', fontWeight: 800, color: 'var(--text-dim)', letterSpacing: '0.5px' }}>
                        MÔ PHỎNG LUỒNG LUYỆN TẬP CỦA SINH VIÊN (STUDENT EXPERIENCE):
                      </div>
                      <div style={{ display: 'grid', gridTemplateColumns: 'repeat(4, 1fr)', gap: '8px', fontSize: '0.8rem' }}>
                        <div style={{ background: '#fff', padding: '8px', borderRadius: '6px', border: '1px solid var(--border)' }}>
                          <div style={{ fontWeight: 700, color: '#7c3aed' }}>Bước 1: Nghe</div>
                          <div style={{ color: 'var(--text-muted)', fontSize: '0.75rem' }}>Học viên nghe audio câu mẫu và cảm nhận ngữ điệu.</div>
                        </div>
                        <div style={{ background: '#fff', padding: '8px', borderRadius: '6px', border: '1px solid var(--border)' }}>
                          <div style={{ fontWeight: 700, color: '#0284c7' }}>Bước 2: Đối chiếu</div>
                          <div style={{ color: 'var(--text-muted)', fontSize: '0.75rem' }}>Đọc transcript và bản dịch tiếng Việt của từng câu.</div>
                        </div>
                        <div style={{ background: '#fff', padding: '8px', borderRadius: '6px', border: '1px solid var(--border)' }}>
                          <div style={{ fontWeight: 700, color: '#0d9488' }}>Bước 3: Ghi âm</div>
                          <div style={{ color: 'var(--text-muted)', fontSize: '0.75rem' }}>Nhấn micro nhắc lại (shadowing) theo từng câu.</div>
                        </div>
                        <div style={{ background: '#fff', padding: '8px', borderRadius: '6px', border: '1px solid var(--border)' }}>
                          <div style={{ fontWeight: 700, color: '#16a34a' }}>Bước 4: So khớp</div>
                          <div style={{ color: 'var(--text-muted)', fontSize: '0.75rem' }}>Hệ thống nhận diện từ khóa và mức độ khớp câu.</div>
                        </div>
                      </div>
                    </div>
                  </div>
                </div>
              )}

              {/* NÓI THEO CÂU MẪU (GUIDED SPEAKING) */}
              {formData.type === 'speaking_guided' && (
                <div
                  style={{
                    background: 'var(--bg-card)',
                    padding: '18px',
                    borderRadius: 'var(--radius-lg)',
                    border: '1.5px solid #d8b4fe',
                    boxShadow: 'var(--shadow-xs)',
                    display: 'flex',
                    flexDirection: 'column',
                    gap: '16px',
                  }}
                >
                  <div style={{ display: 'flex', alignItems: 'center', justifyContent: 'space-between', flexWrap: 'wrap', gap: '10px' }}>
                    <div>
                      <div style={{ display: 'flex', alignItems: 'center', gap: '8px' }}>
                        <h4 style={{ margin: 0, fontSize: '1rem', fontWeight: 800, color: '#6b21a8', display: 'flex', alignItems: 'center', gap: '8px' }}>
                          <BookOpen size={18} />
                          <span>Danh sách Câu nói mẫu ({formData.speaking?.sentences?.length || 0} câu)</span>
                        </h4>
                        <span className="badge" style={{ background: '#f3e8ff', color: '#7e22ce', fontSize: '0.725rem', fontWeight: 700 }}>
                          Nói theo câu mẫu
                        </span>
                      </div>
                      <p style={{ margin: '4px 0 0', fontSize: '0.825rem', color: 'var(--text-muted)' }}>
                        Thiết lập các câu nói mẫu tiếng Anh chuyên ngành Kiến trúc. Mỗi câu gồm câu mẫu chuẩn, khung cấu trúc gợi ý, từ khóa và dịch nghĩa tiếng Việt.
                      </p>
                    </div>

                    <button
                      type="button"
                      onClick={handleAddGuidedSentence}
                      className="btn btn-primary btn-sm"
                      style={{ background: '#9333ea', borderColor: '#9333ea', display: 'flex', alignItems: 'center', gap: '6px', fontSize: '0.825rem' }}
                    >
                      <Plus size={14} />
                      <span>Thêm câu nói mẫu</span>
                    </button>
                  </div>

                  {/* Danh sách từng câu nói mẫu */}
                  <div style={{ display: 'flex', flexDirection: 'column', gap: '14px' }}>
                    {(formData.speaking?.sentences || []).map((sent, sIdx) => (
                      <div
                        key={sIdx}
                        style={{
                          background: '#faf5ff',
                          border: '1px solid #e9d5ff',
                          borderRadius: '10px',
                          padding: '16px',
                          display: 'flex',
                          flexDirection: 'column',
                          gap: '12px',
                        }}
                      >
                        {/* Header của câu mẫu */}
                        <div style={{ display: 'flex', alignItems: 'center', justifyContent: 'space-between' }}>
                          <div style={{ display: 'flex', alignItems: 'center', gap: '8px' }}>
                            <span
                              style={{
                                background: '#9333ea',
                                color: '#fff',
                                padding: '3px 10px',
                                borderRadius: '12px',
                                fontSize: '0.75rem',
                                fontWeight: 800,
                              }}
                            >
                              Câu mẫu #{sIdx + 1}
                            </span>
                            <span style={{ fontSize: '0.8rem', color: '#6b21a8', fontWeight: 600 }}>
                              {sent.text ? `${sent.text.split(/\s+/).filter(Boolean).length} từ` : 'Chưa có nội dung câu mẫu'}
                            </span>
                          </div>

                          <div style={{ display: 'flex', alignItems: 'center', gap: '6px' }}>
                            <div style={{ display: 'flex', alignItems: 'center', gap: '6px', marginRight: '6px' }}>
                              <label style={{ fontSize: '0.75rem', color: 'var(--text-dim)', fontWeight: 600 }}>Thời lượng nói:</label>
                              <input
                                type="number"
                                min="5"
                                max="120"
                                value={sent.maxSeconds || 20}
                                onChange={(e) => handleUpdateGuidedSentence(sIdx, 'maxSeconds', e.target.value)}
                                className="form-control"
                                style={{ width: '65px', padding: '2px 6px', fontSize: '0.8rem', textAlign: 'center' }}
                              />
                              <span style={{ fontSize: '0.75rem', color: 'var(--text-dim)' }}>giây</span>
                            </div>

                            <button
                              type="button"
                              onClick={() => handleMoveGuidedSentence(sIdx, -1)}
                              disabled={sIdx === 0}
                              className="btn btn-secondary btn-sm"
                              style={{ padding: '3px 6px', borderRadius: '6px' }}
                              title="Di chuyển lên trên"
                            >
                              <ArrowUp size={13} />
                            </button>
                            <button
                              type="button"
                              onClick={() => handleMoveGuidedSentence(sIdx, 1)}
                              disabled={sIdx === (formData.speaking?.sentences || []).length - 1}
                              className="btn btn-secondary btn-sm"
                              style={{ padding: '3px 6px', borderRadius: '6px' }}
                              title="Di chuyển xuống dưới"
                            >
                              <ArrowDown size={13} />
                            </button>
                            <button
                              type="button"
                              onClick={() => handleRemoveGuidedSentence(sIdx)}
                              disabled={(formData.speaking?.sentences || []).length <= 1}
                              className="btn btn-secondary btn-sm"
                              style={{ padding: '3px 6px', borderRadius: '6px', color: '#dc2626' }}
                              title="Xóa câu mẫu này"
                            >
                              <Trash2 size={13} />
                            </button>
                          </div>
                        </div>

                        {/* Câu nói mẫu tiếng Anh */}
                        <div>
                          <label className="form-label required" style={{ fontSize: '0.825rem', marginBottom: '4px' }}>
                            Câu nói mẫu tiếng Anh (Model Sentence)
                          </label>
                          <textarea
                            rows={2}
                            placeholder="VD: The building orientation is designed to maximize natural ventilation and daylight."
                            value={sent.text || ''}
                            onChange={(e) => handleUpdateGuidedSentence(sIdx, 'text', e.target.value)}
                            className="form-control"
                            style={{ fontSize: '0.9rem', fontWeight: 600, color: '#3b0764' }}
                            required
                          />
                        </div>

                        {/* Cấu trúc gợi ý & Từ khóa */}
                        <div style={{ display: 'grid', gridTemplateColumns: '1.2fr 1fr', gap: '12px' }}>
                          <div>
                            <label className="form-label" style={{ fontSize: '0.8rem', marginBottom: '4px' }}>
                              Cấu trúc gợi ý (Sentence Frame / Structure Hint)
                            </label>
                            <input
                              type="text"
                              placeholder="VD: Cấu trúc: The [architectural element] is designed to [verb]..."
                              value={sent.hint || ''}
                              onChange={(e) => handleUpdateGuidedSentence(sIdx, 'hint', e.target.value)}
                              className="form-control"
                              style={{ fontSize: '0.85rem' }}
                            />
                          </div>

                          <div>
                            <label className="form-label" style={{ fontSize: '0.8rem', marginBottom: '4px' }}>
                              Từ khóa bắt buộc (Keywords, cách nhau bằng dấu phẩy)
                            </label>
                            <input
                              type="text"
                              placeholder="VD: orientation, natural ventilation, daylight"
                              value={sent.keywordsText || ''}
                              onChange={(e) => handleUpdateGuidedSentence(sIdx, 'keywordsText', e.target.value)}
                              className="form-control"
                              style={{ fontSize: '0.85rem' }}
                            />
                          </div>
                        </div>

                        {/* Dịch nghĩa tiếng Việt */}
                        <div>
                          <label className="form-label" style={{ fontSize: '0.8rem', marginBottom: '4px' }}>
                            Dịch nghĩa tiếng Việt (Vietnamese Meaning)
                          </label>
                          <input
                            type="text"
                            placeholder="VD: Hướng của tòa nhà được thiết kế để tối đa hóa thông gió tự nhiên và ánh sáng ban ngày."
                            value={sent.translation || ''}
                            onChange={(e) => handleUpdateGuidedSentence(sIdx, 'translation', e.target.value)}
                            className="form-control"
                            style={{ fontSize: '0.85rem' }}
                          />
                        </div>
                      </div>
                    ))}

                    <button
                      type="button"
                      onClick={handleAddGuidedSentence}
                      className="btn btn-secondary"
                      style={{
                        border: '1.5px dashed #c084fc',
                        background: '#faf5ff',
                        color: '#7e22ce',
                        padding: '10px',
                        fontWeight: 700,
                        display: 'flex',
                        alignItems: 'center',
                        justifyContent: 'center',
                        gap: '8px',
                      }}
                    >
                      <Plus size={16} />
                      <span>Thêm câu nói mẫu tiếp theo</span>
                    </button>
                  </div>

                  {/* Mô phỏng tương tác luyện nói theo câu mẫu */}
                  <div
                    style={{
                      padding: '14px 16px',
                      borderRadius: '8px',
                      background: '#f8fafc',
                      border: '1px solid var(--border)',
                      display: 'flex',
                      flexDirection: 'column',
                      gap: '8px',
                    }}
                  >
                    <div style={{ fontSize: '0.75rem', fontWeight: 800, color: 'var(--text-dim)', letterSpacing: '0.5px' }}>
                      MÔ PHỎNG TRẢI NGHIỆM SINH VIÊN KHI LUYỆN NÓI THEO CÂU MẪU:
                    </div>
                    <div style={{ display: 'grid', gridTemplateColumns: 'repeat(3, 1fr)', gap: '10px', fontSize: '0.8rem' }}>
                      <div style={{ background: '#fff', padding: '10px', borderRadius: '6px', border: '1px solid #e2e8f0' }}>
                        <div style={{ fontWeight: 700, color: '#9333ea', marginBottom: '2px' }}>1. Xem khung gợi ý</div>
                        <div style={{ color: 'var(--text-muted)', fontSize: '0.75rem' }}>Sinh viên nhìn cấu trúc câu gợi ý và các từ khóa trọng tâm cần có trong câu nói.</div>
                      </div>
                      <div style={{ background: '#fff', padding: '10px', borderRadius: '6px', border: '1px solid #e2e8f0' }}>
                        <div style={{ fontWeight: 700, color: '#0284c7', marginBottom: '2px' }}>2. Nghe mẫu & Tự nói</div>
                        <div style={{ color: 'var(--text-muted)', fontSize: '0.75rem' }}>Có thể nghe phát âm câu mẫu chuẩn trước khi tự bấm micro nói lại câu hoàn chỉnh.</div>
                      </div>
                      <div style={{ background: '#fff', padding: '10px', borderRadius: '6px', border: '1px solid #e2e8f0' }}>
                        <div style={{ fontWeight: 700, color: '#16a34a', marginBottom: '2px' }}>3. Nhận phản hồi AI</div>
                        <div style={{ color: 'var(--text-muted)', fontSize: '0.75rem' }}>AI phân tích độ chuẩn xác của câu nói, nhận diện đủ từ khóa và gợi ý cải thiện.</div>
                      </div>
                    </div>
                  </div>
                </div>
              )}

              {/* HỘI THOẠI NHẬP VAI (ROLE-PLAY CONVERSATION: BÊN A & BÊN B) */}
              {formData.type === 'speaking_roleplay' && (
                <div
                  style={{
                    background: 'var(--bg-card)',
                    padding: '18px',
                    borderRadius: 'var(--radius-lg)',
                    border: '1.5px solid #f0abfc',
                    boxShadow: 'var(--shadow-xs)',
                    display: 'flex',
                    flexDirection: 'column',
                    gap: '16px',
                  }}
                >
                  {/* Header gọn sạch: chỉ giữ tiêu đề ngắn + nút Thêm lượt mới */}
                  <div
                    style={{
                      display: 'flex',
                      alignItems: 'center',
                      justifyContent: 'space-between',
                      borderBottom: '1px solid var(--border)',
                      paddingBottom: '10px',
                      gap: '10px',
                    }}
                  >
                    <h4 style={{ margin: 0, fontSize: '0.95rem', fontWeight: 800, color: '#86198f', display: 'flex', alignItems: 'center', gap: '8px' }}>
                      <Mic size={17} />
                      <span>Kịch bản đối thoại</span>
                      <span className="badge" style={{ background: '#fae8ff', color: '#a21caf', fontSize: '0.73rem', fontWeight: 700 }}>
                        {formData.speaking?.roleplayTurns?.length || 0}/{MAX_ROLEPLAY_TURNS} lượt
                      </span>
                    </h4>

                    <button
                      type="button"
                      onClick={handleAddRoleplayTurn}
                      disabled={(formData.speaking?.roleplayTurns?.length || 0) >= MAX_ROLEPLAY_TURNS}
                      className="btn btn-primary btn-sm"
                      style={{
                        background: (formData.speaking?.roleplayTurns?.length || 0) >= MAX_ROLEPLAY_TURNS ? '#94a3b8' : '#c026d3',
                        borderColor: (formData.speaking?.roleplayTurns?.length || 0) >= MAX_ROLEPLAY_TURNS ? '#94a3b8' : '#c026d3',
                        display: 'flex',
                        alignItems: 'center',
                        gap: '5px',
                      }}
                    >
                      <Plus size={14} />
                      <span>
                        {(formData.speaking?.roleplayTurns?.length || 0) >= MAX_ROLEPLAY_TURNS
                          ? `Tối đa ${MAX_ROLEPLAY_TURNS} lượt`
                          : 'Thêm lượt mới'}
                      </span>
                    </button>
                  </div>

                  {/* Cấu hình bối cảnh tình huống & Tên vai Bên A */}
                  <div style={{ display: 'grid', gridTemplateColumns: '1.4fr 1fr', gap: '12px' }}>
                    <div>
                      <label className="form-label required" style={{ fontSize: '0.825rem', marginBottom: '4px' }}>
                        Bối cảnh cuộc đối thoại (Scenario)
                      </label>
                      <input
                        type="text"
                        placeholder="VD: Cuộc trò chuyện giới thiệu kiến trúc Cầu Rồng giữa Khách quốc tế (Bên A) và Sinh viên Kiến trúc (Bên B)"
                        value={formData.speaking.scenario || ''}
                        onChange={(e) => {
                          const val = e.target.value;
                          setFormData((prev) => ({
                            ...prev,
                            speaking: { ...prev.speaking, scenario: val },
                          }));
                        }}
                        className="form-control"
                        style={{ fontSize: '0.875rem' }}
                        required
                      />
                    </div>

                    <div>
                      <label className="form-label required" style={{ fontSize: '0.825rem', marginBottom: '4px' }}>
                        Tên nhân vật Bên A (Người đối thoại với Sinh viên)
                      </label>
                      <input
                        type="text"
                        placeholder="VD: Bên A • Giảng viên / Khách tham quan"
                        value={formData.speaking?.roleplayTurns?.[0]?.speaker || 'Bên A • Giảng viên / Khách tham quan'}
                        onChange={(e) => {
                          const val = e.target.value;
                          setFormData((prev) => {
                            const updatedTurns = (prev.speaking?.roleplayTurns || []).map((t) => ({ ...t, speaker: val }));
                            return {
                              ...prev,
                              speaking: { ...prev.speaking, roleplayTurns: updatedTurns },
                            };
                          });
                        }}
                        className="form-control"
                        style={{ fontSize: '0.875rem' }}
                      />
                    </div>
                  </div>

                  {/* Danh sách từng cặp đối thoại A - B */}
                  <div style={{ display: 'flex', flexDirection: 'column', gap: '16px' }}>
                    {(formData.speaking?.roleplayTurns || []).map((turn, tIdx) => {
                      const previewPrefix = (turn.englishPrefix || '').trim() ||
                        ((turn.suggestedAnswer || '').trim().split(/\s+/).slice(0, 2).join(' ')) ||
                        'It is';
                      const previewViRest = (turn.vietnameseRest || turn.hint || '').trim() ||
                        'phần gợi ý tiếng Việt cho các từ còn lại...';

                      return (
                        <div
                          key={tIdx}
                          style={{
                            background: '#fdf4ff',
                            border: '1.5px solid #f0abfc',
                            borderRadius: '12px',
                            padding: '16px',
                            display: 'flex',
                            flexDirection: 'column',
                            gap: '12px',
                          }}
                        >
                          {/* Header lượt đối thoại */}
                          <div style={{ display: 'flex', alignItems: 'center', justifyContent: 'space-between', flexWrap: 'wrap', gap: '8px' }}>
                            <div style={{ display: 'flex', alignItems: 'center', gap: '8px' }}>
                              <span
                                style={{
                                  background: '#c026d3',
                                  color: '#fff',
                                  padding: '3px 10px',
                                  borderRadius: '12px',
                                  fontSize: '0.75rem',
                                  fontWeight: 800,
                                }}
                              >
                                Cặp đối thoại #{tIdx + 1}
                              </span>
                              <span style={{ fontSize: '0.8rem', color: '#86198f', fontWeight: 700 }}>
                                Bên A hỏi / nói ➔ Bên B (Sinh viên) đáp lại
                              </span>
                            </div>

                            <div style={{ display: 'flex', alignItems: 'center', gap: '6px' }}>
                              <div style={{ display: 'flex', alignItems: 'center', gap: '6px', marginRight: '6px' }}>
                                <label style={{ fontSize: '0.75rem', color: 'var(--text-dim)', fontWeight: 600 }}>Thời lượng SV nói:</label>
                                <input
                                  type="number"
                                  min="10"
                                  max="180"
                                  value={turn.maxSeconds || 30}
                                  onChange={(e) => handleUpdateRoleplayTurn(tIdx, 'maxSeconds', e.target.value)}
                                  className="form-control"
                                  style={{ width: '65px', padding: '2px 6px', fontSize: '0.8rem', textAlign: 'center' }}
                                />
                                <span style={{ fontSize: '0.75rem', color: 'var(--text-dim)' }}>giây</span>
                              </div>

                              <button
                                type="button"
                                onClick={() => handleMoveRoleplayTurn(tIdx, -1)}
                                disabled={tIdx === 0}
                                className="btn btn-secondary btn-sm"
                                style={{ padding: '3px 6px', borderRadius: '6px' }}
                                title="Di chuyển lên trên"
                              >
                                <ArrowUp size={13} />
                              </button>
                              <button
                                type="button"
                                onClick={() => handleMoveRoleplayTurn(tIdx, 1)}
                                disabled={tIdx === (formData.speaking?.roleplayTurns || []).length - 1}
                                className="btn btn-secondary btn-sm"
                                style={{ padding: '3px 6px', borderRadius: '6px' }}
                                title="Di chuyển xuống dưới"
                              >
                                <ArrowDown size={13} />
                              </button>
                              <button
                                type="button"
                                onClick={() => handleRemoveRoleplayTurn(tIdx)}
                                disabled={(formData.speaking?.roleplayTurns || []).length <= 1}
                                className="btn btn-secondary btn-sm"
                                style={{ padding: '3px 6px', borderRadius: '6px', color: '#dc2626' }}
                                title="Xóa cặp đối thoại này"
                              >
                                <Trash2 size={13} />
                              </button>
                            </div>
                          </div>

                          {/* PHẦN BÊN A (ADMIN SOẠN CÂU THOẠI & AUDIO RIÊNG) */}
                          <div style={{ background: '#fff', padding: '14px', borderRadius: '10px', border: '1px solid #f0abfc' }}>
                            <div style={{ fontSize: '0.78rem', fontWeight: 800, color: '#c026d3', marginBottom: '10px', display: 'flex', alignItems: 'center', justifyContent: 'space-between' }}>
                              <span>🗣️ BÊN A ({turn.speaker || 'NGƯỜI ĐỐI THOẠI'}): CÂU THOẠI & AUDIO RIÊNG</span>
                              <span style={{ fontSize: '0.72rem', color: '#a21caf', fontWeight: 600 }}>Không lấy từ audio chủ đề</span>
                            </div>

                            <div style={{ display: 'flex', flexDirection: 'column', gap: '10px' }}>
                              <div style={{ display: 'grid', gridTemplateColumns: '1.2fr 1fr', gap: '10px' }}>
                                <div>
                                  <label className="form-label required" style={{ fontSize: '0.8rem', marginBottom: '4px' }}>
                                    Lời thoại tiếng Anh của Bên A
                                  </label>
                                  <textarea
                                    rows={2}
                                    placeholder="VD: What is the modern architectural symbol of Da Nang City, and what material is it made of?"
                                    value={turn.question || turn.line || ''}
                                    onChange={(e) => handleUpdateRoleplayTurn(tIdx, 'question', e.target.value)}
                                    className="form-control"
                                    style={{ fontSize: '0.85rem', fontWeight: 600, color: '#1e1b4b' }}
                                    required
                                  />
                                </div>

                                <div>
                                  <label className="form-label" style={{ fontSize: '0.8rem', marginBottom: '4px' }}>
                                    Nghĩa tiếng Việt của lời thoại Bên A
                                  </label>
                                  <textarea
                                    rows={2}
                                    placeholder="VD: Biểu tượng kiến trúc hiện đại của thành phố Đà Nẵng là gì, và nó được làm bằng vật liệu gì?"
                                    value={turn.translation || ''}
                                    onChange={(e) => handleUpdateRoleplayTurn(tIdx, 'translation', e.target.value)}
                                    className="form-control"
                                    style={{ fontSize: '0.825rem' }}
                                  />
                                </div>
                              </div>

                              {/* Audio riêng của câu thoại Bên A */}
                              <div style={{ background: '#fdf4ff', padding: '10px 12px', borderRadius: '8px', border: '1px dashed #e879f9' }}>
                                <label className="form-label required" style={{ fontSize: '0.78rem', fontWeight: 700, color: '#86198f', marginBottom: '6px' }}>
                                  🔊 File Audio riêng cho câu thoại Bên A (Lượt #{tIdx + 1}) — Upload MP3/WAV hoặc dán URL:
                                </label>
                                <div style={{ display: 'flex', alignItems: 'center', gap: '8px', flexWrap: 'wrap' }}>
                                  <input
                                    type="text"
                                    placeholder="Bắt buộc: URL audio riêng của câu thoại Bên A (VD: /api/v1/uploads/file/audio/...) hoặc bấm Upload"
                                    value={turn.audioUrl || ''}
                                    onChange={(e) => handleUpdateRoleplayTurn(tIdx, 'audioUrl', e.target.value)}
                                    className="form-control"
                                    style={{ flex: 1, minWidth: '220px', fontSize: '0.825rem', background: '#fff' }}
                                    required
                                  />

                                  <label
                                    className="btn btn-secondary btn-sm"
                                    style={{
                                      cursor: 'pointer',
                                      display: 'flex',
                                      alignItems: 'center',
                                      gap: '6px',
                                      background: '#fff',
                                      borderColor: '#d946ef',
                                      color: '#a21caf',
                                      fontWeight: 700,
                                      padding: '6px 12px',
                                    }}
                                  >
                                    <Upload size={13} />
                                    <span>{turnAudioUploadingIdx === tIdx ? 'Đang tải...' : 'Upload Audio Bên A'}</span>
                                    <input
                                      type="file"
                                      accept="audio/*"
                                      onChange={(e) => handleRoleplayTurnAudioUpload(tIdx, e)}
                                      style={{ display: 'none' }}
                                      disabled={turnAudioUploadingIdx === tIdx}
                                    />
                                  </label>

                                  {turn.audioUrl && (
                                    <button
                                      type="button"
                                      onClick={() => toggleAudio(`rp_turn_${tIdx}`, turn.audioUrl)}
                                      className={`btn ${playingId === `rp_turn_${tIdx}` ? 'btn-success' : 'btn-primary'} btn-sm`}
                                      style={{ display: 'flex', alignItems: 'center', gap: '4px', padding: '6px 10px' }}
                                    >
                                      {playingId === `rp_turn_${tIdx}` ? <Pause size={13} /> : <Play size={13} />}
                                      <span>{playingId === `rp_turn_${tIdx}` ? 'Dừng' : 'Nghe thử'}</span>
                                    </button>
                                  )}
                                </div>
                              </div>
                            </div>
                          </div>

                          {/* PHẦN BÊN B (SINH VIÊN ĐỐI ĐÁP: 1-2 TỪ TIẾNG ANH ĐẦU + CÁC TỪ CÒN LẠI BẰNG TIẾNG VIỆT) */}
                          <div style={{ background: '#f0f9ff', padding: '14px', borderRadius: '10px', border: '1.5px solid #bae6fd' }}>
                            <div style={{ fontSize: '0.78rem', fontWeight: 800, color: '#0369a1', marginBottom: '10px', display: 'flex', alignItems: 'center', justifyContent: 'space-between', flexWrap: 'wrap', gap: '6px' }}>
                              <span>🎓 BÊN B (SINH VIÊN ĐỐI ĐÁP): GỢI Ý 1–2 TỪ TIẾNG ANH ĐẦU + PHẦN CÒN LẠI TIẾNG VIỆT</span>
                              <button
                                type="button"
                                onClick={() => handleAutoExtractPrefixFromAnswer(tIdx)}
                                className="btn btn-secondary btn-sm"
                                style={{ fontSize: '0.72rem', padding: '2px 8px', background: '#fff', borderColor: '#38bdf8', color: '#0284c7', fontWeight: 700 }}
                                title="Tự động trích 2 từ tiếng Anh đầu tiên từ Câu trả lời tiếng Anh chuẩn"
                              >
                                ✨ Trích 2 từ Anh đầu từ câu chuẩn
                              </button>
                            </div>

                            <div style={{ display: 'flex', flexDirection: 'column', gap: '10px' }}>
                              {/* Hàng 1: 1-2 từ tiếng Anh đầu + Các từ còn lại bằng tiếng Việt */}
                              <div style={{ display: 'grid', gridTemplateColumns: '0.65fr 1.35fr', gap: '10px' }}>
                                <div>
                                  <label className="form-label required" style={{ fontSize: '0.8rem', marginBottom: '4px', color: '#0f766e' }}>
                                    🇬🇧 1–2 từ tiếng Anh đầu câu (English Starter)
                                  </label>
                                  <input
                                    type="text"
                                    placeholder="VD: It is / On weekend nights,"
                                    value={turn.englishPrefix || ''}
                                    onChange={(e) => handleUpdateRoleplayTurn(tIdx, 'englishPrefix', e.target.value)}
                                    className="form-control"
                                    style={{ fontSize: '0.875rem', fontWeight: 800, color: '#0f766e', background: '#ecfdf5', borderColor: '#6ee7b7' }}
                                    required
                                  />
                                </div>

                                <div>
                                  <label className="form-label required" style={{ fontSize: '0.8rem', marginBottom: '4px', color: '#0369a1' }}>
                                    🇻🇳 Gợi ý tiếng Việt cho các từ còn lại trong câu
                                  </label>
                                  <input
                                    type="text"
                                    placeholder="VD: Cầu Rồng với hình tượng con rồng bằng thép màu vàng lớn bắc qua sông Hàn."
                                    value={turn.vietnameseRest || ''}
                                    onChange={(e) => handleUpdateRoleplayTurn(tIdx, 'vietnameseRest', e.target.value)}
                                    className="form-control"
                                    style={{ fontSize: '0.85rem', fontWeight: 600, background: '#fff' }}
                                    required
                                  />
                                </div>
                              </div>

                              {/* Khung xem trước trực quan gợi ý trên App Sinh viên */}
                              <div
                                style={{
                                  background: '#fff',
                                  padding: '10px 12px',
                                  borderRadius: '8px',
                                  border: '1px solid #7dd3fc',
                                  display: 'flex',
                                  alignItems: 'center',
                                  gap: '8px',
                                  flexWrap: 'wrap',
                                }}
                              >
                                <span style={{ fontSize: '0.75rem', fontWeight: 800, color: '#0284c7' }}>
                                  📱 Hiển thị trên màn hình Sinh viên:
                                </span>
                                <span
                                  style={{
                                    background: '#10b981',
                                    color: '#fff',
                                    padding: '3px 10px',
                                    borderRadius: '999px',
                                    fontSize: '0.825rem',
                                    fontWeight: 800,
                                  }}
                                >
                                  {previewPrefix}
                                </span>
                                <span
                                  style={{
                                    background: '#fef3c7',
                                    color: '#92400e',
                                    border: '1px dashed #f59e0b',
                                    padding: '3px 10px',
                                    borderRadius: '8px',
                                    fontSize: '0.825rem',
                                    fontWeight: 700,
                                  }}
                                >
                                  ... {previewViRest}
                                </span>
                              </div>

                              {/* Hàng 2: Câu tiếng Anh hoàn chỉnh dùng để chấm điểm STT & Từ khóa */}
                              <div style={{ display: 'grid', gridTemplateColumns: '1.3fr 0.7fr', gap: '10px' }}>
                                <div>
                                  <label className="form-label required" style={{ fontSize: '0.8rem', marginBottom: '4px' }}>
                                    ✅ Câu trả lời tiếng Anh hoàn chỉnh của Bên B (Đáp án chuẩn để AI chấm phát âm)
                                  </label>
                                  <input
                                    type="text"
                                    placeholder="VD: It is the Dragon Bridge with a big yellow steel dragon across the Han River."
                                    value={turn.suggestedAnswer || ''}
                                    onChange={(e) => handleUpdateRoleplayTurn(tIdx, 'suggestedAnswer', e.target.value)}
                                    className="form-control"
                                    style={{ fontSize: '0.85rem', color: '#166534', background: '#f0fdf4', fontWeight: 600 }}
                                    required
                                  />
                                </div>

                                <div>
                                  <label className="form-label" style={{ fontSize: '0.8rem', marginBottom: '4px' }}>
                                    Từ khóa chấm điểm (Keywords, cách nhau dấu phẩy)
                                  </label>
                                  <input
                                    type="text"
                                    placeholder="VD: Dragon Bridge, yellow steel dragon, Han River"
                                    value={turn.keywordsText !== undefined ? turn.keywordsText : (Array.isArray(turn.keywords) ? turn.keywords.join(', ') : '')}
                                    onChange={(e) => handleUpdateRoleplayTurn(tIdx, 'keywordsText', e.target.value)}
                                    className="form-control"
                                    style={{ fontSize: '0.825rem', background: '#fff' }}
                                  />
                                </div>
                              </div>
                            </div>
                          </div>
                        </div>
                      );
                    })}

                    <button
                      type="button"
                      onClick={handleAddRoleplayTurn}
                      disabled={(formData.speaking?.roleplayTurns?.length || 0) >= MAX_ROLEPLAY_TURNS}
                      className="btn btn-secondary"
                      style={{
                        border: '1.5px dashed #e879f9',
                        background: '#fdf4ff',
                        color: (formData.speaking?.roleplayTurns?.length || 0) >= MAX_ROLEPLAY_TURNS ? '#94a3b8' : '#a21caf',
                        padding: '10px',
                        fontWeight: 700,
                        display: 'flex',
                        alignItems: 'center',
                        justifyContent: 'center',
                        gap: '8px',
                      }}
                    >
                      <Plus size={16} />
                      <span>
                        {(formData.speaking?.roleplayTurns?.length || 0) >= MAX_ROLEPLAY_TURNS
                          ? `Đã đạt giới hạn tối đa ${MAX_ROLEPLAY_TURNS} lượt đối thoại`
                          : `Thêm cặp đối thoại A – B tiếp theo (${formData.speaking?.roleplayTurns?.length || 0}/${MAX_ROLEPLAY_TURNS})`}
                      </span>
                    </button>
                  </div>

                  {/* Mô phỏng tương tác giao tiếp hội thoại */}
                  {/* Bản Transcript kịch bản tổng hợp tự động từ các lượt thoại */}
                  {(formData.speaking?.roleplayTurns || []).some((t) => (t.question || '').trim() || (t.suggestedAnswer || '').trim()) && (
                    <div
                      style={{
                        padding: '14px 16px',
                        borderRadius: '10px',
                        background: '#ffffff',
                        border: '1.5px solid #e9d5ff',
                        display: 'flex',
                        flexDirection: 'column',
                        gap: '10px',
                      }}
                    >
                      <div style={{ display: 'flex', alignItems: 'center', justifyContent: 'space-between', flexWrap: 'wrap', gap: '8px' }}>
                        <div style={{ fontSize: '0.8rem', fontWeight: 800, color: '#6b21a8', letterSpacing: '0.3px' }}>
                          📜 BẢN TRANSCRIPT KỊCH BẢN RIÊNG (TỰ ĐỘNG TỔNG HỢP TỪ CÁC LƯỢT THOẠI)
                        </div>
                        <span style={{ fontSize: '0.73rem', color: 'var(--text-muted)', fontWeight: 600 }}>
                          Tự động lưu làm transcript riêng của bài nhập vai
                        </span>
                      </div>
                      <div style={{ display: 'grid', gridTemplateColumns: '1fr 1fr', gap: '12px' }}>
                        <div style={{ background: '#faf5ff', padding: '10px 12px', borderRadius: '8px', border: '1px solid #f3e8ff', fontSize: '0.8rem', lineHeight: 1.55, color: '#3b0764', whiteSpace: 'pre-line' }}>
                          <div style={{ fontWeight: 800, marginBottom: '4px', fontSize: '0.73rem', color: '#7e22ce' }}>ENGLISH SCRIPT</div>
                          {(formData.speaking?.roleplayTurns || [])
                            .filter((t) => (t.question || '').trim() || (t.suggestedAnswer || '').trim())
                            .map((t, i) => `Lượt ${i + 1} · A: ${(t.question || '').trim() || '...'}\nLượt ${i + 1} · B: ${(t.suggestedAnswer || '').trim() || '...'}`)
                            .join('\n\n')}
                        </div>
                        <div style={{ background: '#f8fafc', padding: '10px 12px', borderRadius: '8px', border: '1px solid #e2e8f0', fontSize: '0.8rem', lineHeight: 1.55, color: '#334155', whiteSpace: 'pre-line' }}>
                          <div style={{ fontWeight: 800, marginBottom: '4px', fontSize: '0.73rem', color: '#475569' }}>BẢN DỊCH &amp; GỢI Ý TIẾNG VIỆT</div>
                          {(formData.speaking?.roleplayTurns || [])
                            .filter((t) => (t.question || '').trim() || (t.suggestedAnswer || '').trim())
                            .map((t, i) => `Lượt ${i + 1} · A: ${(t.translation || '').trim() || '(Chưa nhập dịch nghĩa)'}\nLượt ${i + 1} · B: ${(t.englishPrefix || '').trim() ? `${t.englishPrefix.trim()} ` : ''}[${(t.vietnameseRest || '').trim() || 'Chưa nhập gợi ý'}]`)
                            .join('\n\n')}
                        </div>
                      </div>
                    </div>
                  )}
                </div>
              )}

              {/* NÓI THEO TÌNH HUỐNG (VẬN DỤNG — GIẢNG VIÊN CHẤM RUBRIC) */}
              {formData.type === 'speaking_situational' && (
                <div
                  style={{
                    background: 'var(--bg-card-subtle)',
                    padding: '18px',
                    borderRadius: 'var(--radius-lg)',
                    border: '1.5px solid #fcd34d',
                    display: 'flex',
                    flexDirection: 'column',
                    gap: '14px',
                  }}
                >
                  <div style={{ display: 'flex', alignItems: 'center', justifyContent: 'space-between', borderBottom: '1px solid var(--border)', paddingBottom: '10px' }}>
                    <h4 style={{ margin: 0, fontSize: '0.95rem', fontWeight: 800, color: '#b45309' }}>
                      🎬 Đề bài Nói vận dụng theo tình huống
                    </h4>
                    <span className="badge" style={{ background: '#fef3c7', color: '#b45309', fontSize: '0.73rem', fontWeight: 700 }}>
                      Giảng viên chấm Rubric
                    </span>
                  </div>

                  <div style={{ display: 'grid', gridTemplateColumns: '1fr 1fr', gap: '12px' }}>
                    <div>
                      <label className="form-label required">Đề bài tình huống (Tiếng Anh)</label>
                      <textarea
                        rows={3}
                        placeholder="VD: Introduce yourself as an architecture student and share the type of building you want to design in the future."
                        value={formData.speaking.scenario || formData.speaking.targetText || ''}
                        onChange={(e) => {
                          const val = e.target.value;
                          setFormData((prev) => ({
                            ...prev,
                            speaking: { ...prev.speaking, scenario: val, targetText: val, promptQuestion: val },
                          }));
                        }}
                        className="form-control"
                        required
                      />
                    </div>
                    <div>
                      <label className="form-label">Dịch tiếng Việt (tùy chọn)</label>
                      <textarea
                        rows={3}
                        placeholder="VD: Hãy giới thiệu bản thân là sinh viên Kiến trúc và chia sẻ loại công trình bạn muốn thiết kế trong tương lai."
                        value={formData.speaking.contextVietnamese || ''}
                        onChange={(e) => {
                          const val = e.target.value;
                          setFormData((prev) => ({
                            ...prev,
                            speaking: { ...prev.speaking, contextVietnamese: val },
                          }));
                        }}
                        className="form-control"
                      />
                    </div>
                  </div>

                  <div>
                    <label className="form-label">Cấu trúc câu gợi ý (mỗi dòng 1 mẫu câu cơ bản)</label>
                    <textarea
                      rows={3}
                      placeholder={"Hi, I'm [name]. I'm a [year] student majoring in architecture.\nI really enjoy [V-ing] because...\nIn the future, I hope to design [type of space/building]."}
                      value={formData.speaking.sentenceFramesText || ''}
                      onChange={(e) => {
                        const val = e.target.value;
                        setFormData((prev) => ({
                          ...prev,
                          speaking: { ...prev.speaking, sentenceFramesText: val },
                        }));
                      }}
                      className="form-control"
                    />
                  </div>

                  <div style={{ display: 'grid', gridTemplateColumns: '1.5fr 0.7fr', gap: '12px' }}>
                    <div>
                      <label className="form-label">Từ vựng gợi ý (cách nhau dấu phẩy)</label>
                      <input
                        type="text"
                        placeholder="VD: sketching, hands-on projects, modern, eco-friendly"
                        value={formData.speaking.keywordsText || ''}
                        onChange={(e) => {
                          const val = e.target.value;
                          setFormData((prev) => ({
                            ...prev,
                            speaking: { ...prev.speaking, keywordsText: val },
                          }));
                        }}
                        className="form-control"
                      />
                    </div>

                    <div>
                      <label className="form-label">Thời lượng tối đa (giây)</label>
                      <input
                        type="number"
                        min="15"
                        max="120"
                        value={formData.speaking.maxSeconds || 60}
                        onChange={(e) => {
                          const val = e.target.value;
                          setFormData((prev) => ({
                            ...prev,
                            speaking: { ...prev.speaking, maxSeconds: val },
                          }));
                        }}
                        className="form-control"
                      />
                    </div>
                  </div>
                </div>
              )}

              {/* URL Audio & Trạng thái */}
              <div
                style={{
                  display: 'grid',
                  gridTemplateColumns: (formData.type === 'speaking_shadowing' || formData.type === 'speaking_roleplay' || formData.type === 'speaking_situational' || formData.type === 'listening_image_choice') ? '1fr' : '1.4fr 1fr',
                  gap: '14px',
                  paddingTop: '10px',
                  borderTop: '1px solid var(--border)',
                }}
              >
                {formData.type !== 'speaking_shadowing' && formData.type !== 'speaking_roleplay' && (
                  <div>
                    <label className="form-label">Đường dẫn Audio (Tùy chỉnh hoặc kế thừa từ bài học)</label>
                    <input
                      type="text"
                      placeholder="https://... hoặc tự động lấy từ bài học"
                      value={formData.audioUrl || ''}
                      onChange={(e) => setFormData((prev) => ({ ...prev, audioUrl: e.target.value }))}
                      className="form-control"
                    />
                  </div>
                )}

                <div>
                  <label className="form-label">Trạng thái phát hành</label>
                  <select
                    value={formData.status}
                    onChange={(e) => setFormData((prev) => ({ ...prev, status: e.target.value }))}
                    className="form-control"
                  >
                    <option value="draft">Bản nháp (draft)</option>
                    <option value="published">Đã công bố (published)</option>
                    <option value="hidden">Ẩn (hidden)</option>
                  </select>
                </div>
              </div>

              {/* Nút hành động */}
              <div style={{ display: 'flex', justifyContent: 'flex-end', gap: '12px', marginTop: '12px' }}>
                <button
                  type="button"
                  onClick={() => {
                    setIsCreateModalOpen(false);
                    setIsEditModalOpen(false);
                  }}
                  className="btn btn-secondary"
                  disabled={formSubmitting}
                >
                  Hủy
                </button>
                <button type="submit" className="btn btn-primary" disabled={formSubmitting}>
                  {formSubmitting ? (
                    <RefreshCw size={16} className="spin" />
                  ) : isEditing ? (
                    <Edit3 size={16} />
                  ) : (
                    <Plus size={16} />
                  )}
                  <span>{isEditing ? 'Cập nhật bài tập' : 'Lưu bài tập mới'}</span>
                </button>
              </div>
            </form>
          );
        }

        return (
          <>
            {/* MODAL TẠO BÀI TẬP THEO PHƯƠNG PHÁP */}
            {isCreateModalOpen && (
              <Modal
                isOpen={isCreateModalOpen}
                onClose={() => setIsCreateModalOpen(false)}
                title={`Tạo bài tập mới: ${currentMethodObj.title}`}
                maxWidth="840px"
              >
                {renderExerciseForm(false)}
              </Modal>
            )}

            {/* MODAL CHỈNH SỬA BÀI TẬP */}
            {isEditModalOpen && (
              <Modal
                isOpen={isEditModalOpen}
                onClose={() => setIsEditModalOpen(false)}
                title={`Chỉnh sửa bài tập: ${formData.title || currentMethodObj.title}`}
                maxWidth="840px"
              >
                {renderExerciseForm(true)}
              </Modal>
            )}
          </>
        );
      })()}

      {/* MODAL XEM TRƯỚC BÀI TẬP (INTERACTIVE PREVIEW) */}
      {previewExercise && (
        <Modal
          isOpen={Boolean(previewExercise)}
          onClose={() => setPreviewExercise(null)}
          title={`Xem trước bài tập: ${previewExercise.title}`}
          maxWidth="700px"
        >
          <div style={{ display: 'flex', flexDirection: 'column', gap: '18px' }}>
            <div
              style={{
                background: 'var(--bg-card-subtle)',
                padding: '16px',
                borderRadius: 'var(--radius-lg)',
                border: '1px solid var(--border)',
              }}
            >
              <span className="badge badge-sky" style={{ marginBottom: '8px', fontSize: '0.75rem' }}>
                {previewExercise.type}
              </span>
              <h3 style={{ margin: '0 0 6px', fontSize: '1.15rem', fontWeight: 800 }}>
                {previewExercise.title}
              </h3>
              <p style={{ margin: 0, fontSize: '0.875rem', color: 'var(--text-muted)' }}>
                {previewExercise.instructions}
              </p>
            </div>

            {/* Audio player */}
            {previewExercise.audioUrl && (
              <div
                style={{
                  display: 'flex',
                  alignItems: 'center',
                  gap: '12px',
                  padding: '12px 16px',
                  background: '#f0f9ff',
                  borderRadius: 'var(--radius-md)',
                  border: '1px solid #bae6fd',
                }}
              >
                <button
                  type="button"
                  onClick={() => toggleAudio(previewExercise.id, previewExercise.audioUrl)}
                  className="btn btn-primary btn-sm"
                  style={{ width: '36px', height: '36px', borderRadius: '50%', padding: 0 }}
                >
                  {playingId === (previewExercise.id) ? <Pause size={16} /> : <Play size={16} />}
                </button>
                <div style={{ flex: 1 }}>
                  <div style={{ fontSize: '0.85rem', fontWeight: 700, color: '#0369a1' }}>
                    Phát audio bài tập
                  </div>
                  <div style={{ fontSize: '0.75rem', color: '#0284c7' }}>
                    Hỗ trợ điều chỉnh tốc độ: 0.75x • 1.0x • 1.25x
                  </div>
                </div>
              </div>
            )}

            {/* Hiển thị danh sách câu hỏi xem trước */}
            {previewExercise.questions && previewExercise.questions.length > 0 && (
              <div style={{ display: 'flex', flexDirection: 'column', gap: '14px' }}>
                <div style={{ display: 'flex', alignItems: 'center', justifyContent: 'space-between' }}>
                  <h4 style={{ margin: 0, fontSize: '0.95rem', fontWeight: 800, color: 'var(--text-main)' }}>
                    {previewExercise.type === 'listening_fill_blank'
                      ? `Danh sách câu điền từ (${previewExercise.questions.length}):`
                      : previewExercise.type === 'listening_image_choice'
                        ? `Danh sách câu Nghe chọn hình (${previewExercise.questions.length}):`
                        : previewExercise.type === 'listening_word_order'
                          ? `Danh sách câu Nghe & sắp xếp thứ tự từ (${previewExercise.questions.length}):`
                          : `Danh sách câu hỏi trắc nghiệm (${previewExercise.questions.length}):`}
                  </h4>
                </div>

                {previewExercise.questions.map((q, idx) => {
                  if (previewExercise.type === 'listening_image_choice') {
                    const opts = Array.isArray(q.options) ? q.options : [];
                    const corrId = String(q.correctOptionId || q.correctAnswers?.[0] || 'A').toUpperCase();
                    return (
                      <div
                        key={idx}
                        style={{
                          padding: '16px',
                          borderRadius: 'var(--radius-md)',
                          border: '1.5px solid #a5f3fc',
                          background: 'var(--bg-card)',
                          display: 'flex',
                          flexDirection: 'column',
                          gap: '12px',
                        }}
                      >
                        <div style={{ display: 'flex', alignItems: 'center', justifyContent: 'space-between', gap: '8px', flexWrap: 'wrap' }}>
                          <div style={{ display: 'flex', alignItems: 'center', gap: '8px' }}>
                            <span
                              className="badge"
                              style={{ background: '#0891b2', color: '#fff', fontSize: '0.75rem', fontWeight: 800 }}
                            >
                              Câu #{idx + 1}
                            </span>
                            <span style={{ fontSize: '0.85rem', fontWeight: 700, color: '#0e7490' }}>
                              {q.questionText || 'Hình ảnh nào minh họa đúng chỉ dẫn / mô tả bạn vừa nghe?'}
                            </span>
                          </div>
                          {q.audioUrl && (
                            <button
                              type="button"
                              onClick={() => toggleAudio(`prev_ic_${idx}`, q.audioUrl)}
                              className="btn btn-primary btn-sm"
                              style={{ display: 'flex', alignItems: 'center', gap: '5px', fontSize: '0.75rem' }}
                            >
                              {playingId === `prev_ic_${idx}` ? <Pause size={13} /> : <Play size={13} />}
                              <span>Nghe câu #{idx + 1}</span>
                            </button>
                          )}
                        </div>

                        <div
                          style={{
                            padding: '10px 12px',
                            borderRadius: '8px',
                            background: '#ecfeff',
                            border: '1px solid #a5f3fc',
                            fontSize: '0.9rem',
                          }}
                        >
                          <div style={{ fontWeight: 800, color: '#0f172a' }}>🔊 "{q.prompt}"</div>
                          {q.promptVi && (
                            <div style={{ fontSize: '0.8rem', color: '#475569', marginTop: '3px' }}>
                              🇻🇳 {q.promptVi}
                            </div>
                          )}
                        </div>

                        <div style={{ display: 'grid', gridTemplateColumns: 'repeat(2, 1fr)', gap: '10px' }}>
                          {opts.map((opt, optI) => {
                            const letter = typeof opt === 'object' ? (opt.id || String.fromCharCode(65 + optI)) : String.fromCharCode(65 + optI);
                            const imgUrl = typeof opt === 'object' ? opt.imageUrl : opt;
                            const labelEn = typeof opt === 'object' ? opt.label : `Option ${letter}`;
                            const labelVi = typeof opt === 'object' ? opt.labelVi : '';
                            const isCorrect =
                              corrId === String(letter).toUpperCase() ||
                              (Array.isArray(q.correctAnswers) && q.correctAnswers.includes(labelEn));

                            return (
                              <div
                                key={optI}
                                style={{
                                  borderRadius: '10px',
                                  border: isCorrect ? '2.5px solid #10b981' : '1px solid var(--border)',
                                  background: isCorrect ? '#f0fdf4' : 'var(--bg-card-subtle)',
                                  overflow: 'hidden',
                                  display: 'flex',
                                  flexDirection: 'column',
                                }}
                              >
                                <div style={{ position: 'relative', height: '120px', background: '#e2e8f0' }}>
                                  {imgUrl && (
                                    <img
                                      src={imgUrl}
                                      alt={labelEn}
                                      style={{ width: '100%', height: '100%', objectFit: 'cover' }}
                                    />
                                  )}
                                  <span
                                    style={{
                                      position: 'absolute',
                                      top: '8px',
                                      left: '8px',
                                      width: '24px',
                                      height: '24px',
                                      borderRadius: '6px',
                                      background: isCorrect ? '#10b981' : 'rgba(15, 23, 42, 0.78)',
                                      color: '#fff',
                                      display: 'flex',
                                      alignItems: 'center',
                                      justifyContent: 'center',
                                      fontSize: '0.75rem',
                                      fontWeight: 800,
                                    }}
                                  >
                                    {letter}
                                  </span>
                                  {isCorrect && (
                                    <span
                                      style={{
                                        position: 'absolute',
                                        top: '8px',
                                        right: '8px',
                                        background: '#10b981',
                                        color: '#fff',
                                        padding: '2px 8px',
                                        borderRadius: '99px',
                                        fontSize: '0.7rem',
                                        fontWeight: 800,
                                        display: 'flex',
                                        alignItems: 'center',
                                        gap: '3px',
                                      }}
                                    >
                                      <Check size={11} /> Hình đúng
                                    </span>
                                  )}
                                </div>
                                <div style={{ padding: '8px 10px' }}>
                                  <div style={{ fontSize: '0.8rem', fontWeight: 700, color: 'var(--text-main)' }}>
                                    {labelEn}
                                  </div>
                                  {labelVi && (
                                    <div style={{ fontSize: '0.75rem', color: 'var(--text-muted)' }}>
                                      {labelVi}
                                    </div>
                                  )}
                                </div>
                              </div>
                            );
                          })}
                        </div>

                        {q.explanation && (
                          <div
                            style={{
                              fontSize: '0.8rem',
                              color: 'var(--text-muted)',
                              background: '#f8fafc',
                              padding: '8px 12px',
                              borderRadius: '8px',
                              border: '1px solid var(--border)',
                            }}
                          >
                            <strong>Giải thích:</strong> {q.explanation}
                          </div>
                        )}
                      </div>
                    );
                  }

                  if (previewExercise.type === 'listening_fill_blank') {
                    const parts = (q.prompt || '').split('___');
                    return (
                      <div
                        key={idx}
                        style={{
                          padding: '14px',
                          borderRadius: 'var(--radius-md)',
                          border: '1px solid var(--border)',
                          background: 'var(--bg-card)',
                        }}
                      >
                        <div style={{ display: 'flex', alignItems: 'center', gap: '8px', marginBottom: '8px' }}>
                          <span className="badge badge-emerald" style={{ fontSize: '0.75rem', fontWeight: 800 }}>
                            Câu #{idx + 1}
                          </span>
                        </div>

                        <div style={{ fontSize: '0.95rem', lineHeight: 1.6, marginBottom: '10px' }}>
                          <span>{parts[0]}</span>
                          <span
                            style={{
                              display: 'inline-flex',
                              alignItems: 'center',
                              padding: '2px 10px',
                              background: '#f0fdfa',
                              border: '1.5px dashed #0d9488',
                              borderRadius: '6px',
                              color: '#0d9488',
                              fontWeight: 700,
                              margin: '0 4px',
                            }}
                          >
                            [ {q.correctAnswers?.[0] || 'chỗ trống'} ]
                          </span>
                          <span>{parts.slice(1).join('___')}</span>
                        </div>

                        <div
                          style={{
                            fontSize: '0.8rem',
                            color: 'var(--text-muted)',
                            background: '#f8fafc',
                            padding: '8px 12px',
                            borderRadius: '8px',
                            border: '1px solid var(--border)',
                          }}
                        >
                          <div><strong>Đáp án chuẩn:</strong> {q.correctAnswers?.[0]}</div>
                          {q.acceptedVariants && q.acceptedVariants.length > 0 && (
                            <div><strong>Biến thể chấp nhận:</strong> {q.acceptedVariants.join(', ')}</div>
                          )}
                          {q.explanation && (
                            <div style={{ marginTop: '4px' }}><strong>Giải thích:</strong> {q.explanation}</div>
                          )}
                        </div>
                      </div>
                    );
                  }

                  // MCQ Questions preview
                  return (
                    <div
                      key={idx}
                      style={{
                        padding: '14px',
                        borderRadius: 'var(--radius-md)',
                        border: '1px solid var(--border)',
                        background: 'var(--bg-card)',
                      }}
                    >
                      <div style={{ display: 'flex', alignItems: 'center', gap: '8px', marginBottom: '8px' }}>
                        <span className="badge badge-sky" style={{ fontSize: '0.75rem', fontWeight: 800 }}>
                          Câu #{idx + 1}
                        </span>
                        <span style={{ fontSize: '0.95rem', fontWeight: 700, color: 'var(--text-main)' }}>
                          {q.prompt}
                        </span>
                      </div>

                      {q.options && q.options.length > 0 && (
                        <div style={{ display: 'flex', flexDirection: 'column', gap: '6px', marginTop: '8px' }}>
                          {q.options.map((opt, optI) => {
                            const isCorrect = q.correctAnswers?.includes(opt);
                            return (
                              <label
                                key={optI}
                                style={{
                                  display: 'flex',
                                  alignItems: 'center',
                                  gap: '10px',
                                  padding: '8px 12px',
                                  borderRadius: '8px',
                                  border: `1px solid ${isCorrect ? '#10b981' : 'var(--border)'}`,
                                  background: isCorrect ? '#f0fdf4' : 'var(--bg-card-subtle)',
                                  cursor: 'pointer',
                                }}
                              >
                                <span
                                  style={{
                                    width: '20px',
                                    height: '20px',
                                    borderRadius: '50%',
                                    background: isCorrect ? '#10b981' : 'var(--border)',
                                    color: isCorrect ? '#fff' : 'var(--text-main)',
                                    display: 'flex',
                                    alignItems: 'center',
                                    justifyContent: 'center',
                                    fontSize: '0.725rem',
                                    fontWeight: 700,
                                  }}
                                >
                                  {String.fromCharCode(65 + optI)}
                                </span>
                                <span style={{ fontSize: '0.875rem', flex: 1 }}>{opt}</span>
                                {isCorrect && (
                                  <span className="badge badge-emerald" style={{ fontSize: '0.7rem' }}>
                                    <Check size={12} /> Đáp án đúng
                                  </span>
                                )}
                              </label>
                            );
                          })}
                        </div>
                      )}

                      {q.explanation && (
                        <div
                          style={{
                            marginTop: '8px',
                            fontSize: '0.8rem',
                            color: 'var(--text-muted)',
                            background: 'var(--bg-card-subtle)',
                            padding: '6px 10px',
                            borderRadius: '6px',
                          }}
                        >
                          <strong>Giải thích:</strong> {q.explanation}
                        </div>
                      )}
                    </div>
                  );
                })}
              </div>
            )}

            {/* Nếu là bài speaking_shadowing */}
            {previewExercise.type === 'speaking_shadowing' && (
              <div style={{ display: 'flex', flexDirection: 'column', gap: '14px' }}>
                {/* Bản Transcript */}
                {(previewExercise.transcriptEn || previewExercise.transcript) && (
                  <div
                    style={{
                      background: 'var(--bg-card)',
                      padding: '14px',
                      borderRadius: 'var(--radius-md)',
                      border: '1px solid #ddd6fe',
                    }}
                  >
                    <div style={{ display: 'flex', alignItems: 'center', gap: '6px', fontSize: '0.8rem', fontWeight: 800, color: '#7c3aed', marginBottom: '6px' }}>
                      <FileText size={14} />
                      <span>BẢN TRANSCRIPT ĐỐI CHIẾU:</span>
                    </div>
                    <div style={{ fontSize: '0.9rem', lineHeight: 1.6, color: '#1e1b4b', marginBottom: '8px' }}>
                      {previewExercise.transcriptEn || previewExercise.transcript}
                    </div>
                    {previewExercise.transcriptVi && (
                      <div style={{ fontSize: '0.825rem', color: '#64748b', fontStyle: 'italic', borderTop: '1px dashed #e2e8f0', paddingTop: '6px' }}>
                        Dịch nghĩa: {previewExercise.transcriptVi}
                      </div>
                    )}
                  </div>
                )}

                {/* Danh sách câu Shadowing */}
                {Array.isArray(previewExercise.speaking?.sentences) && previewExercise.speaking.sentences.length > 0 ? (
                  <div style={{ display: 'flex', flexDirection: 'column', gap: '10px' }}>
                    <div style={{ fontSize: '0.85rem', fontWeight: 800, color: '#4c1d95', display: 'flex', alignItems: 'center', gap: '6px' }}>
                      <Mic size={15} />
                      <span>Danh sách câu luyện nói Shadowing ({previewExercise.speaking.sentences.length} câu):</span>
                    </div>
                    {previewExercise.speaking.sentences.map((sent, sIdx) => (
                      <div
                        key={sIdx}
                        style={{
                          background: '#fcfaff',
                          border: '1px solid #e9d5ff',
                          borderRadius: '8px',
                          padding: '12px 14px',
                          display: 'flex',
                          flexDirection: 'column',
                          gap: '6px',
                        }}
                      >
                        <div style={{ display: 'flex', alignItems: 'center', justifyContent: 'space-between' }}>
                          <span className="badge badge-sky" style={{ background: '#7c3aed', color: '#fff', fontSize: '0.725rem' }}>
                            Câu #{sent.sentenceIndex || sIdx + 1}
                          </span>
                          <span style={{ fontSize: '0.75rem', color: '#7c3aed' }}>
                            Tối đa: {sent.maxSeconds || 15} giây
                          </span>
                        </div>
                        <div style={{ fontSize: '0.95rem', fontWeight: 700, color: '#1e1b4b' }}>
                          "{sent.text}"
                        </div>
                        {sent.translation && (
                          <div style={{ fontSize: '0.825rem', color: '#475569' }}>
                            <strong>Nghĩa:</strong> {sent.translation}
                          </div>
                        )}
                        {sent.hint && (
                          <div style={{ fontSize: '0.8rem', color: '#7c3aed' }}>
                            <strong>Gợi ý:</strong> {sent.hint}
                          </div>
                        )}
                      </div>
                    ))}
                  </div>
                ) : (
                  previewExercise.speaking?.targetText && (
                    <div
                      style={{
                        background: '#f5f3ff',
                        padding: '16px',
                        borderRadius: 'var(--radius-lg)',
                        border: '1px solid #ddd6fe',
                      }}
                    >
                      <div style={{ fontSize: '0.8rem', fontWeight: 700, color: '#7c3aed', marginBottom: '4px' }}>
                        CÂU MẪU LUYỆN NÓI:
                      </div>
                      <div style={{ fontSize: '1.05rem', fontWeight: 700, color: '#4c1d95' }}>
                        "{previewExercise.speaking.targetText}"
                      </div>
                    </div>
                  )
                )}
              </div>
            )}

            {/* Nếu là bài Nói theo câu mẫu (Guided Speaking) */}
            {previewExercise.type === 'speaking_guided' && (
              <div style={{ display: 'flex', flexDirection: 'column', gap: '14px' }}>
                <div style={{ fontSize: '0.875rem', fontWeight: 800, color: '#6b21a8', display: 'flex', alignItems: 'center', gap: '6px' }}>
                  <BookOpen size={16} />
                  <span>
                    Danh sách câu nói mẫu ({previewExercise.speaking?.sentences?.length || 1} câu):
                  </span>
                </div>

                {Array.isArray(previewExercise.speaking?.sentences) && previewExercise.speaking.sentences.length > 0 ? (
                  <div style={{ display: 'flex', flexDirection: 'column', gap: '12px' }}>
                    {previewExercise.speaking.sentences.map((sent, sIdx) => {
                      const kws = Array.isArray(sent.keywords)
                        ? sent.keywords
                        : (sent.keywordsText ? sent.keywordsText.split(',').map((k) => k.trim()).filter(Boolean) : []);

                      return (
                        <div
                          key={sIdx}
                          style={{
                            background: '#faf5ff',
                            border: '1px solid #e9d5ff',
                            borderRadius: '10px',
                            padding: '14px 16px',
                            display: 'flex',
                            flexDirection: 'column',
                            gap: '8px',
                          }}
                        >
                          <div style={{ display: 'flex', alignItems: 'center', justifyContent: 'space-between' }}>
                            <span className="badge" style={{ background: '#9333ea', color: '#fff', fontSize: '0.725rem', fontWeight: 800 }}>
                              Câu mẫu #{sent.sentenceIndex || sIdx + 1}
                            </span>
                            <span style={{ fontSize: '0.75rem', color: '#7e22ce', fontWeight: 600 }}>
                              Tối đa: {sent.maxSeconds || 20} giây
                            </span>
                          </div>

                          <div style={{ fontSize: '1rem', fontWeight: 700, color: '#3b0764' }}>
                            "{sent.text}"
                          </div>

                          {sent.translation && (
                            <div style={{ fontSize: '0.85rem', color: '#475569' }}>
                              <strong>Dịch nghĩa:</strong> {sent.translation}
                            </div>
                          )}

                          {sent.hint && (
                            <div style={{ fontSize: '0.825rem', color: '#7e22ce', background: '#f3e8ff', padding: '6px 10px', borderRadius: '6px' }}>
                              <strong>Cấu trúc gợi ý:</strong> {sent.hint}
                            </div>
                          )}

                          {kws.length > 0 && (
                            <div style={{ display: 'flex', alignItems: 'center', flexWrap: 'wrap', gap: '6px', marginTop: '2px' }}>
                              <span style={{ fontSize: '0.75rem', fontWeight: 700, color: 'var(--text-dim)' }}>Từ khóa:</span>
                              {kws.map((k, kIdx) => (
                                <span key={kIdx} className="badge badge-sky" style={{ fontSize: '0.7rem' }}>
                                  {k}
                                </span>
                              ))}
                            </div>
                          )}
                        </div>
                      );
                    })}
                  </div>
                ) : (
                  previewExercise.speaking?.targetText && (
                    <div
                      style={{
                        background: '#faf5ff',
                        padding: '16px',
                        borderRadius: 'var(--radius-lg)',
                        border: '1px solid #e9d5ff',
                      }}
                    >
                      <div style={{ fontSize: '0.8rem', fontWeight: 700, color: '#9333ea', marginBottom: '4px' }}>
                        CÂU MẪU LUYỆN NÓI:
                      </div>
                      <div style={{ fontSize: '1.05rem', fontWeight: 700, color: '#3b0764' }}>
                        "{previewExercise.speaking.targetText}"
                      </div>
                    </div>
                  )
                )}
              </div>
            )}

            {/* Nếu là bài Hội thoại nhập vai (Role-play Conversation) */}
            {previewExercise.type === 'speaking_roleplay' && (
              <div style={{ display: 'flex', flexDirection: 'column', gap: '14px' }}>
                {previewExercise.speaking?.scenario && (
                  <div
                    style={{
                      background: '#fdf4ff',
                      border: '1px solid #f5d0fe',
                      borderRadius: '8px',
                      padding: '12px 14px',
                    }}
                  >
                    <div style={{ fontSize: '0.75rem', fontWeight: 800, color: '#a21caf', marginBottom: '4px' }}>
                      BỐI CẢNH TÌNH HUỐNG HỘI THOẠI:
                    </div>
                    <div style={{ fontSize: '0.925rem', fontWeight: 700, color: '#701a75' }}>
                      {previewExercise.speaking.scenario}
                    </div>
                  </div>
                )}

                <div
                  style={{
                    background: '#f0fdf4',
                    border: '1px solid #bbf7d0',
                    borderRadius: '8px',
                    padding: '8px 12px',
                    fontSize: '0.8rem',
                    color: '#166534',
                    display: 'flex',
                    alignItems: 'center',
                    gap: '6px',
                  }}
                >
                  <CheckCircle2 size={15} color="#16a34a" />
                  <span>Quy ước: <strong>Admin / Người hỏi</strong> đặt câu hỏi ➔ <strong>Sinh viên</strong> trả lời theo gợi ý.</span>
                </div>

                <div style={{ display: 'flex', flexDirection: 'column', gap: '14px' }}>
                  {(previewExercise.speaking?.roleplayTurns || []).map((turn, tIdx) => (
                    <div
                      key={tIdx}
                      style={{
                        border: '1px solid var(--border)',
                        borderRadius: '10px',
                        overflow: 'hidden',
                      }}
                    >
                      {/* Header Lượt hỏi */}
                      <div
                        style={{
                          background: '#fdf4ff',
                          padding: '10px 14px',
                          borderBottom: '1px solid #f5d0fe',
                          display: 'flex',
                          alignItems: 'center',
                          justifyContent: 'space-between',
                        }}
                      >
                        <span className="badge" style={{ background: '#c026d3', color: '#fff', fontSize: '0.725rem', fontWeight: 800 }}>
                          Lượt #{turn.turnIndex || tIdx + 1}
                        </span>
                        <span style={{ fontSize: '0.75rem', color: '#a21caf', fontWeight: 600 }}>
                          Thời lượng trả lời: {turn.maxSeconds || 30} giây
                        </span>
                      </div>

                      <div style={{ padding: '14px', display: 'flex', flexDirection: 'column', gap: '10px' }}>
                        {/* Bong bóng Người hỏi */}
                        <div
                          style={{
                            background: '#faf5ff',
                            border: '1px solid #e9d5ff',
                            borderRadius: '8px',
                            padding: '12px',
                          }}
                        >
                          <div style={{ fontSize: '0.75rem', fontWeight: 800, color: '#86198f', marginBottom: '4px' }}>
                            👔 {turn.speaker || 'Giảng viên hướng dẫn'}:
                          </div>
                          <div style={{ fontSize: '0.95rem', fontWeight: 700, color: '#1e1b4b' }}>
                            "{turn.question || turn.line}"
                          </div>
                          {turn.translation && (
                            <div style={{ fontSize: '0.825rem', color: '#64748b', marginTop: '4px' }}>
                              Dịch: {turn.translation}
                            </div>
                          )}
                        </div>

                        {/* Bong bóng Hướng dẫn cho Sinh viên */}
                        <div
                          style={{
                            background: '#f8fafc',
                            border: '1.5px dashed #cbd5e1',
                            borderRadius: '8px',
                            padding: '12px',
                          }}
                        >
                          <div style={{ fontSize: '0.75rem', fontWeight: 800, color: '#0369a1', marginBottom: '4px' }}>
                            🎓 Gợi ý cho Sinh viên trả lời:
                          </div>
                          {turn.hint && (
                            <div style={{ fontSize: '0.85rem', color: '#334155', marginBottom: '6px' }}>
                              💡 <strong>Gợi ý:</strong> {turn.hint}
                            </div>
                          )}
                          {turn.suggestedAnswer && (
                            <div
                              style={{
                                fontSize: '0.825rem',
                                color: '#166534',
                                background: '#f0fdf4',
                                padding: '8px 10px',
                                borderRadius: '6px',
                                border: '1px solid #bbf7d0',
                              }}
                            >
                              <strong>Đáp án mẫu tham khảo:</strong> {turn.suggestedAnswer}
                            </div>
                          )}
                        </div>
                      </div>
                    </div>
                  ))}
                </div>
              </div>
            )}

            {/* Các dạng bài speaking khác (Ví dụ: situational speaking) */}
            {previewExercise.type !== 'speaking_shadowing' && previewExercise.type !== 'speaking_guided' && previewExercise.type !== 'speaking_roleplay' && previewExercise.speaking?.targetText && (
              <div
                style={{
                  background: '#fef3c7',
                  padding: '16px',
                  borderRadius: 'var(--radius-lg)',
                  border: '1px solid #fde68a',
                }}
              >
                <div style={{ fontSize: '0.8rem', fontWeight: 700, color: '#b45309', marginBottom: '4px' }}>
                  ĐỀ BÀI LUYỆN NÓI:
                </div>
                <div style={{ fontSize: '1rem', fontWeight: 700, color: '#78350f' }}>
                  "{previewExercise.speaking.targetText}"
                </div>
                {previewExercise.speaking?.keywords && previewExercise.speaking.keywords.length > 0 && (
                  <div style={{ display: 'flex', alignItems: 'center', flexWrap: 'wrap', gap: '6px', marginTop: '10px' }}>
                    <span style={{ fontSize: '0.75rem', fontWeight: 700, color: '#92400e' }}>Từ khóa:</span>
                    {previewExercise.speaking.keywords.map((k, kIdx) => (
                      <span key={kIdx} className="badge badge-amber" style={{ fontSize: '0.7rem' }}>
                        {k}
                      </span>
                    ))}
                  </div>
                )}
              </div>
            )}

            <div style={{ display: 'flex', justifyContent: 'flex-end', marginTop: '10px' }}>
              <button type="button" onClick={() => setPreviewExercise(null)} className="btn btn-primary">
                Đóng xem trước
              </button>
            </div>
          </div>
        </Modal>
      )}

      {/* MODAL XÁC NHẬN XÓA BÀI TẬP */}
      {isDeleteModalOpen && exerciseToDelete && (
        <Modal
          isOpen={isDeleteModalOpen}
          onClose={() => {
            setIsDeleteModalOpen(false);
            setExerciseToDelete(null);
          }}
          title="Xác nhận xóa bài tập"
          maxWidth="480px"
        >
          <div style={{ display: 'flex', flexDirection: 'column', gap: '16px' }}>
            <div
              style={{
                display: 'flex',
                alignItems: 'center',
                gap: '12px',
                padding: '16px',
                background: '#fef2f2',
                borderRadius: 'var(--radius-lg)',
                border: '1px solid #fecaca',
              }}
            >
              <AlertTriangle size={24} color="#dc2626" style={{ flexShrink: 0 }} />
              <div>
                <h4 style={{ margin: 0, fontSize: '1rem', fontWeight: 700, color: '#991b1b' }}>
                  Bạn có chắc muốn xóa bài tập này?
                </h4>
                <p style={{ margin: '4px 0 0', fontSize: '0.85rem', color: '#b91c1c' }}>
                  Hành động này không thể hoàn tác sau khi thực hiện.
                </p>
              </div>
            </div>

            <div style={{ padding: '12px', background: 'var(--bg-card-subtle)', borderRadius: '8px' }}>
              <div style={{ fontSize: '0.8rem', color: 'var(--text-dim)' }}>Tên bài tập:</div>
              <div style={{ fontSize: '1rem', fontWeight: 700, color: 'var(--text-main)', marginTop: '2px' }}>
                {exerciseToDelete.title}
              </div>
            </div>

            <div style={{ display: 'flex', justifyContent: 'flex-end', gap: '12px', marginTop: '8px' }}>
              <button
                type="button"
                onClick={() => {
                  setIsDeleteModalOpen(false);
                  setExerciseToDelete(null);
                }}
                className="btn btn-secondary"
                disabled={deleteSubmitting}
              >
                Hủy bỏ
              </button>
              <button
                type="button"
                onClick={handleDeleteConfirm}
                className="btn btn-danger"
                disabled={deleteSubmitting}
                style={{ background: '#dc2626', borderColor: '#dc2626', color: '#fff' }}
              >
                {deleteSubmitting ? <RefreshCw size={15} className="spin" /> : <Trash2 size={15} />}
                <span>Xác nhận xóa</span>
              </button>
            </div>
          </div>
        </Modal>
      )}
    </div>
  );
}
