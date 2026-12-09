import 'package:flutter/material.dart';

class PrototypeTopic {
  final String id;
  final String title;
  final String titleVi;
  final String cefrLevel;
  final int order;
  final String category;
  final String description;
  final Color themeColor;
  final IconData icon;
  final double progressPercent;
  final int totalLessons;
  final int completedLessons;

  const PrototypeTopic({
    required this.id,
    required this.title,
    required this.titleVi,
    required this.cefrLevel,
    required this.order,
    required this.category,
    required this.description,
    required this.themeColor,
    required this.icon,
    required this.progressPercent,
    required this.totalLessons,
    required this.completedLessons,
  });
}

class PrototypeLesson {
  final String id;
  final String topicId;
  final String title;
  final String titleVi;
  final String type;
  final String cefrLevel;
  final int order;
  final String instructions;
  final String transcriptEn;
  final String transcriptVi;
  final String? audioUrl;
  final bool isCompleted;
  final int? bestScore;
  final List<PrototypeQuestion> questions;
  final PrototypeSpeakingDetails? speakingDetails;

  const PrototypeLesson({
    required this.id,
    required this.topicId,
    required this.title,
    required this.titleVi,
    required this.type,
    required this.cefrLevel,
    required this.order,
    required this.instructions,
    required this.transcriptEn,
    required this.transcriptVi,
    this.audioUrl,
    this.isCompleted = false,
    this.bestScore,
    this.questions = const [],
    this.speakingDetails,
  });
}

class PrototypeQuestion {
  final String qid;
  final String prompt;
  final List<String> options;
  final List<String> correctAnswers;
  final List<String> acceptedVariants;
  final String explanation;

  const PrototypeQuestion({
    required this.qid,
    required this.prompt,
    this.options = const [],
    required this.correctAnswers,
    this.acceptedVariants = const [],
    this.explanation = '',
  });
}

class PrototypeSpeakingDetails {
  final String referenceText;
  final String? promptQuestion;
  final String? suggestedAnswer;
  final List<String> keywords;
  final String scenario;
  final List<Map<String, String>> roleplayTurns;

  const PrototypeSpeakingDetails({
    required this.referenceText,
    this.promptQuestion,
    this.suggestedAnswer,
    this.keywords = const [],
    this.scenario = '',
    this.roleplayTurns = const [],
  });
}

/// Dữ liệu fallback chỉ giữ duy nhất Chủ đề Cầu Rồng (Dragon Bridge),
/// toàn bộ các chủ đề mẫu cũ đã được loại bỏ hoàn toàn.
class PrototypeData {
  static const String dragonBridgeTopicId = 'a84e88ab-7d39-4ddd-9f6f-105e03991302';
  static const String dragonBridgeAudioUrl =
      '/api/v1/uploads/file/audio/57e38722-70aa-47e7-97df-3c3a80d891e3.mp3';

  static const String dragonBridgeTranscriptEn =
      'Welcome to Da Nang, the city of famous bridges in Vietnam. '
      'The Dragon Bridge is 666 meters long and looks like a steel dragon. '
      'It breathes fire and water on weekend nights. '
      'The Han River Bridge is the first swing bridge in Vietnam. '
      'It turns 90 degrees at night to help big ships pass. '
      'The Thuan Phuoc Bridge is the longest suspension bridge in the country. '
      'These bridges are beautiful and famous symbols of Da Nang.';

  static const String dragonBridgeTranscriptVi =
      'Chào mừng đến với Đà Nẵng, thành phố của những cây cầu nổi tiếng tại Việt Nam. '
      'Cầu Rồng dài 666 mét và trông giống như một con rồng thép. '
      'Cầu phun lửa và nước vào các tối cuối tuần. '
      'Cầu Sông Hàn là cây cầu quay đầu tiên ở Việt Nam. '
      'Cầu xoay 90 độ vào ban đêm để giúp tàu lớn đi qua. '
      'Cầu Thuận Phước là cây cầu treo dài nhất cả nước. '
      'Những cây cầu này là các biểu tượng xinh đẹp và nổi tiếng của Đà Nẵng.';

  static final List<PrototypeTopic> topics = [
    const PrototypeTopic(
      id: dragonBridgeTopicId,
      title: 'Dragon Bridge',
      titleVi: 'Cầu Rồng',
      cefrLevel: 'A1',
      order: 1,
      category: 'Giao tiếp cơ bản',
      description: 'Mô tả 1 trong số cây cầu nổi tiếng ở Đà Nẵng.',
      themeColor: Color(0xFF8B6CF6),
      icon: Icons.architecture_rounded,
      progressPercent: 0.0,
      totalLessons: 6,
      completedLessons: 0,
    ),
  ];

  static final List<PrototypeLesson> topic01Lessons = [
    const PrototypeLesson(
      id: '9538f1f7-cd99-452e-8c46-cfc5629a4b63',
      topicId: dragonBridgeTopicId,
      title: 'Nghe hiểu tổng quát - Cầu Rồng',
      titleVi: 'Giới thiệu về Cầu Rồng',
      type: 'listening_general',
      cefrLevel: 'A1',
      order: 1,
      audioUrl: dragonBridgeAudioUrl,
      instructions:
          'Sinh viên nghe toàn bộ audio để nắm nội dung chính trước khi làm bài tập chi tiết.',
      transcriptEn: dragonBridgeTranscriptEn,
      transcriptVi: dragonBridgeTranscriptVi,
      questions: [
        PrototypeQuestion(
          qid: 'q1',
          prompt: 'What is the main topic of this audio?',
          options: [
            'Famous bridges in Da Nang',
            'Booking a hotel room',
            'Drawing a studio floor plan',
            'Buying building materials',
          ],
          correctAnswers: ['Famous bridges in Da Nang'],
          explanation:
              'Bài nghe giới thiệu Cầu Rồng, Cầu Sông Hàn và Cầu Thuận Phước tại Đà Nẵng.',
        ),
        PrototypeQuestion(
          qid: 'q2',
          prompt: 'What does the Dragon Bridge do on weekend nights?',
          options: [
            'It breathes fire and water',
            'It closes for renovations',
            'It turns 90 degrees for trains',
            'It lowers its steel cables',
          ],
          correctAnswers: ['It breathes fire and water'],
          explanation:
              'Căn cứ câu thoại: "It breathes fire and water on weekend nights."',
        ),
      ],
    ),
    const PrototypeLesson(
      id: 'd8888888-8888-4888-8888-888888888101',
      topicId: dragonBridgeTopicId,
      title: 'Nghe và trả lời trắc nghiệm - Cầu Rồng',
      titleVi: 'Nghe chi tiết thông số & đặc điểm kiến trúc Cầu Rồng',
      type: 'listening_mcq',
      cefrLevel: 'A1',
      order: 2,
      audioUrl: dragonBridgeAudioUrl,
      instructions:
          'Lắng nghe đoạn giới thiệu về Cầu Rồng tại Đà Nẵng và chọn đáp án đúng nhất.',
      transcriptEn: dragonBridgeTranscriptEn,
      transcriptVi: dragonBridgeTranscriptVi,
      questions: [
        PrototypeQuestion(
          qid: 'q1',
          prompt: 'How long is the Dragon Bridge in Da Nang?',
          options: [
            '666 meters long',
            '300 meters long',
            '90 meters long',
            '1,000 meters long',
          ],
          correctAnswers: ['666 meters long'],
          explanation:
              'Trong bài nghe nêu rõ: "The Dragon Bridge is 666 meters long".',
        ),
      ],
    ),
    const PrototypeLesson(
      id: 'c0fcbc11-9701-4041-924d-96506db728c5',
      topicId: dragonBridgeTopicId,
      title: 'Nghe và điền từ - Cầu Rồng & Sông Hàn',
      titleVi: 'Nghe và điền từ còn thiếu vào câu',
      type: 'listening_fill_blank',
      cefrLevel: 'A1',
      order: 3,
      audioUrl: dragonBridgeAudioUrl,
      instructions: 'Nghe từng câu và kéo viên từ vào chỗ trống tương ứng.',
      transcriptEn: dragonBridgeTranscriptEn,
      transcriptVi: dragonBridgeTranscriptVi,
      questions: [
        PrototypeQuestion(
          qid: 'q1',
          prompt: 'The Dragon Bridge is 666 ___ long and looks like a steel ___.',
          options: ['meters', 'dragon', 'tower', 'wooden'],
          correctAnswers: ['meters', 'dragon'],
          explanation:
              'Dịch nghĩa: Cầu Rồng dài 666 mét và trông giống như một con rồng thép.',
        ),
      ],
    ),
    const PrototypeLesson(
      id: 'da28d541-2cb2-42ca-8375-f56cf2934988',
      topicId: dragonBridgeTopicId,
      title: 'Nghe và nhắc lại — Shadowing Cầu Rồng',
      titleVi: 'Luyện phát âm & ngữ điệu các biểu tượng cầu Đà Nẵng',
      type: 'speaking_shadowing',
      cefrLevel: 'A1',
      order: 6,
      audioUrl: dragonBridgeAudioUrl,
      instructions:
          'Sinh viên nghe từng câu mẫu và nhại lại (shadowing) theo chuẩn phát âm.',
      transcriptEn: dragonBridgeTranscriptEn,
      transcriptVi: dragonBridgeTranscriptVi,
      speakingDetails: PrototypeSpeakingDetails(
        referenceText: dragonBridgeTranscriptEn,
        keywords: ['Dragon Bridge', 'steel dragon', 'swing bridge', 'suspension bridge'],
        scenario: 'Giới thiệu biểu tượng kiến trúc Cầu Rồng tại Đà Nẵng.',
      ),
    ),
    const PrototypeLesson(
      id: '60373ebd-89cf-4b16-ac97-bb47d782aea8',
      topicId: dragonBridgeTopicId,
      title: 'Dragon Bridge - Roleplay Dialogue (A & B)',
      titleVi: 'Đối thoại nhập vai Cầu Rồng & Sông Hàn',
      type: 'speaking_roleplay',
      cefrLevel: 'A1',
      order: 7,
      instructions:
          'Lắng nghe câu thoại của Bên A và đóng vai Bên B trả lời giới thiệu Cầu Rồng.',
      transcriptEn: dragonBridgeTranscriptEn,
      transcriptVi: dragonBridgeTranscriptVi,
      speakingDetails: PrototypeSpeakingDetails(
        referenceText:
            'It is the Dragon Bridge with a big yellow steel dragon across the Han River.',
        scenario:
            'Đối thoại thực tế giới thiệu về Cầu Rồng và không gian ven sông Hàn tại Đà Nẵng.',
        roleplayTurns: [
          {
            'role': 'A',
            'speakerName': 'Bên A • Giảng viên Quốc tế',
            'text':
                'What is the modern architectural symbol of Da Nang City, and what material is it made of?',
            'vietnamese':
                'Biểu tượng kiến trúc hiện đại của thành phố Đà Nẵng là gì, và nó được làm bằng vật liệu gì?',
          },
          {
            'role': 'B',
            'speakerName': 'Bên B • Sinh viên',
            'text':
                'It is the Dragon Bridge with a big yellow steel dragon across the Han River.',
            'vietnamese':
                'Đó là Cầu Rồng với hình tượng con rồng bằng thép màu vàng lớn bắc qua sông Hàn.',
          },
        ],
      ),
    ),
  ];

  static final List<Map<String, String>> dailyVocabulary = [
    {
      'term': 'Steel Dragon',
      'ipa': '/stiːl ˈdræɡ.ən/',
      'type': 'Noun Phrase',
      'meaning': 'Con rồng bằng thép',
      'example': 'The Dragon Bridge looks like a giant steel dragon.',
    },
    {
      'term': 'Swing Bridge',
      'ipa': '/swɪŋ brɪdʒ/',
      'type': 'Noun',
      'meaning': 'Cầu quay',
      'example': 'The Han River Bridge is the first swing bridge in Vietnam.',
    },
    {
      'term': 'Suspension Bridge',
      'ipa': '/səˈspen.ʃən brɪdʒ/',
      'type': 'Noun',
      'meaning': 'Cầu treo dây võng',
      'example': 'The Thuan Phuoc Bridge is a famous suspension bridge.',
    },
  ];
}
