class PathwayStageSummary {
  final String id;
  final String stageKey;
  final int stageOrder;
  final String title;
  final String titleVi;
  final String listeningStatus;
  final int listeningBestPercent;
  final int listeningWrongCount;
  final String speakingStatus;
  final String? speakingBestTier;
  final String? speakingBestTierLabel;
  final int speakingMissedCount;

  const PathwayStageSummary({
    required this.id,
    required this.stageKey,
    required this.stageOrder,
    required this.title,
    required this.titleVi,
    required this.listeningStatus,
    required this.listeningBestPercent,
    required this.listeningWrongCount,
    required this.speakingStatus,
    this.speakingBestTier,
    this.speakingBestTierLabel,
    required this.speakingMissedCount,
  });

  bool get isListeningPassed => listeningStatus == 'passed';
  bool get isSpeakingPassed => speakingStatus == 'passed';
  bool get isCompleted => isListeningPassed && isSpeakingPassed;
  bool get hasErrors => listeningWrongCount > 0 || speakingMissedCount > 0;

  factory PathwayStageSummary.fromJson(Map<String, dynamic> json) {
    return PathwayStageSummary(
      id: (json['id'] ?? '').toString(),
      stageKey: (json['stageKey'] ?? 'familiarize').toString(),
      stageOrder: (json['stageOrder'] as num?)?.toInt() ?? 1,
      title: (json['title'] ?? '').toString(),
      titleVi: (json['titleVi'] ?? '').toString(),
      listeningStatus: (json['listeningStatus'] ?? 'not_started').toString(),
      listeningBestPercent: (json['listeningBestPercent'] as num?)?.toInt() ?? 0,
      listeningWrongCount: (json['listeningWrongCount'] as num?)?.toInt() ?? 0,
      speakingStatus: (json['speakingStatus'] ?? 'not_started').toString(),
      speakingBestTier: json['speakingBestTier']?.toString(),
      speakingBestTierLabel: json['speakingBestTierLabel']?.toString(),
      speakingMissedCount: (json['speakingMissedCount'] as num?)?.toInt() ?? 0,
    );
  }
}

class PathwayLessonSummary {
  final String id;
  final String topicId;
  final int lessonOrder;
  final String title;
  final String titleVi;
  final String description;
  final String cefrLevel;
  final String difficultyLabel;
  final int estimatedMinutes;
  final bool isUnlocked;
  final bool isPassed;
  final bool tempUnlocked;
  final bool needsReview;
  final int failedAttempts;
  final int listeningBestPercent;
  final bool listeningPassed;
  final String? speakingBestTier;
  final String? speakingBestTierLabel;
  final bool speakingPassed;
  final bool challengePassed;
  final bool canChallenge;
  final int stars;
  final List<PathwayStageSummary> stages;

  const PathwayLessonSummary({
    required this.id,
    required this.topicId,
    required this.lessonOrder,
    required this.title,
    required this.titleVi,
    required this.description,
    required this.cefrLevel,
    required this.difficultyLabel,
    required this.estimatedMinutes,
    required this.isUnlocked,
    required this.isPassed,
    required this.tempUnlocked,
    required this.needsReview,
    required this.failedAttempts,
    required this.listeningBestPercent,
    required this.listeningPassed,
    this.speakingBestTier,
    this.speakingBestTierLabel,
    required this.speakingPassed,
    required this.challengePassed,
    required this.canChallenge,
    required this.stars,
    required this.stages,
  });

  factory PathwayLessonSummary.fromJson(Map<String, dynamic> json) {
    final rawStages = json['stages'] as List<dynamic>? ?? const [];
    return PathwayLessonSummary(
      id: (json['id'] ?? '').toString(),
      topicId: (json['topicId'] ?? '').toString(),
      lessonOrder: (json['lessonOrder'] as num?)?.toInt() ?? 1,
      title: (json['title'] ?? '').toString(),
      titleVi: (json['titleVi'] ?? '').toString(),
      description: (json['description'] ?? '').toString(),
      cefrLevel: (json['cefrLevel'] ?? 'A1').toString(),
      difficultyLabel: (json['difficultyLabel'] ?? 'Dễ').toString(),
      estimatedMinutes: (json['estimatedMinutes'] as num?)?.toInt() ?? 10,
      isUnlocked: json['isUnlocked'] == true,
      isPassed: json['isPassed'] == true,
      tempUnlocked: json['tempUnlocked'] == true,
      needsReview: json['needsReview'] == true,
      failedAttempts: (json['failedAttempts'] as num?)?.toInt() ?? 0,
      listeningBestPercent: (json['listeningBestPercent'] as num?)?.toInt() ?? 0,
      listeningPassed: json['listeningPassed'] == true,
      speakingBestTier: json['speakingBestTier']?.toString(),
      speakingBestTierLabel: json['speakingBestTierLabel']?.toString(),
      speakingPassed: json['speakingPassed'] == true,
      challengePassed: json['challengePassed'] == true,
      canChallenge: json['canChallenge'] == true,
      stars: (json['stars'] as num?)?.toInt() ?? 0,
      stages: rawStages
          .map((e) => PathwayStageSummary.fromJson(Map<String, dynamic>.from(e as Map)))
          .toList(),
    );
  }
}

class PathwayTopicData {
  final String topicId;
  final String title;
  final String titleVi;
  final String description;
  final String cefrLevel;
  final int totalLessons;
  final int completedLessons;
  final int reviewCount;
  final List<PathwayLessonSummary> lessons;

  const PathwayTopicData({
    required this.topicId,
    required this.title,
    required this.titleVi,
    required this.description,
    required this.cefrLevel,
    required this.totalLessons,
    required this.completedLessons,
    required this.reviewCount,
    required this.lessons,
  });

  factory PathwayTopicData.fromJson(Map<String, dynamic> json) {
    final topic = Map<String, dynamic>.from(json['topic'] as Map? ?? {});
    final summary = Map<String, dynamic>.from(json['summary'] as Map? ?? {});
    final rawLessons = json['lessons'] as List<dynamic>? ?? const [];
    return PathwayTopicData(
      topicId: (topic['id'] ?? '').toString(),
      title: (topic['title'] ?? '').toString(),
      titleVi: (topic['titleVi'] ?? topic['title_vi'] ?? '').toString(),
      description: (topic['description'] ?? '').toString(),
      cefrLevel: (topic['cefrLevel'] ?? topic['cefr_level'] ?? 'A1').toString(),
      totalLessons: (summary['totalLessons'] as num?)?.toInt() ?? 0,
      completedLessons: (summary['completedLessons'] as num?)?.toInt() ?? 0,
      reviewCount: (summary['reviewCount'] as num?)?.toInt() ?? 0,
      lessons: rawLessons
          .map((e) => PathwayLessonSummary.fromJson(Map<String, dynamic>.from(e as Map)))
          .toList(),
    );
  }
}

class PathwayVocabItem {
  final String word;
  final String vi;
  final String phonetic;

  const PathwayVocabItem({
    required this.word,
    required this.vi,
    required this.phonetic,
  });

  factory PathwayVocabItem.fromJson(Map<String, dynamic> json) {
    return PathwayVocabItem(
      word: (json['word'] ?? '').toString(),
      vi: (json['vi'] ?? '').toString(),
      phonetic: (json['phonetic'] ?? '').toString(),
    );
  }
}

class PathwayListeningQuestion {
  final String id;
  final String questionType;
  final String sectionLabel;
  final String? audioUrl;
  final String prompt;
  final String promptVi;
  final List<String> options;
  final List<String> wordBank;
  final List<String> scrambledWords;
  final int blankCount;
  final int? correctIndex;
  final String explanation;
  final String errorRule;
  final String? stage;

  const PathwayListeningQuestion({
    required this.id,
    this.questionType = 'listening_mcq',
    this.sectionLabel = 'Nghe trắc nghiệm',
    this.audioUrl,
    required this.prompt,
    required this.promptVi,
    required this.options,
    this.wordBank = const [],
    this.scrambledWords = const [],
    this.blankCount = 1,
    this.correctIndex,
    this.explanation = '',
    this.errorRule = '',
    this.stage,
  });

  factory PathwayListeningQuestion.fromJson(Map<String, dynamic> json) {
    final rawOpts = json['options'] as List<dynamic>? ?? const [];
    final rawWordBank = json['wordBank'] as List<dynamic>? ?? const [];
    final rawScrambled = json['scrambledWords'] as List<dynamic>? ?? const [];
    return PathwayListeningQuestion(
      id: (json['id'] ?? '').toString(),
      questionType: (json['questionType'] ?? 'listening_mcq').toString(),
      sectionLabel: (json['sectionLabel'] ?? 'Nghe trắc nghiệm').toString(),
      audioUrl: json['audioUrl']?.toString(),
      prompt: (json['prompt'] ?? '').toString(),
      promptVi: (json['promptVi'] ?? '').toString(),
      options: rawOpts.map((e) => e.toString()).toList(),
      wordBank: rawWordBank.map((e) => e.toString()).toList(),
      scrambledWords: rawScrambled.map((e) => e.toString()).toList(),
      blankCount: (json['blankCount'] as num?)?.toInt() ?? 1,
      correctIndex: (json['correctIndex'] as num?)?.toInt(),
      explanation: (json['explanation'] ?? '').toString(),
      errorRule: (json['errorRule'] ?? '').toString(),
      stage: json['stage']?.toString(),
    );
  }
}

class PathwaySpeakingSentence {
  final String id;
  final String questionType;
  final String sectionLabel;
  final String? audioUrl;
  final String text;
  final String textVi;
  final String? stage;
  final List<String> previousMissedWords;
  final String? previousTierLabel;

  const PathwaySpeakingSentence({
    required this.id,
    this.questionType = 'speaking_shadowing',
    this.sectionLabel = 'Nói Shadowing',
    this.audioUrl,
    required this.text,
    required this.textVi,
    this.stage,
    this.previousMissedWords = const [],
    this.previousTierLabel,
  });

  factory PathwaySpeakingSentence.fromJson(Map<String, dynamic> json) {
    final missed = json['previousMissedWords'] as List<dynamic>? ?? const [];
    return PathwaySpeakingSentence(
      id: (json['id'] ?? '').toString(),
      questionType: (json['questionType'] ?? 'speaking_shadowing').toString(),
      sectionLabel: (json['sectionLabel'] ?? 'Nói Shadowing').toString(),
      audioUrl: json['audioUrl']?.toString(),
      text: (json['text'] ?? '').toString(),
      textVi: (json['textVi'] ?? '').toString(),
      stage: json['stage']?.toString(),
      previousMissedWords: missed.map((e) => e.toString()).toList(),
      previousTierLabel: json['previousTierLabel']?.toString(),
    );
  }
}

class PathwayAssignedExercise {
  final String id;
  final String type;
  final String title;
  final String labelVi;
  final String emoji;
  final String mode;

  const PathwayAssignedExercise({
    required this.id,
    required this.type,
    required this.title,
    required this.labelVi,
    required this.emoji,
    required this.mode,
  });

  factory PathwayAssignedExercise.fromJson(Map<String, dynamic> json) {
    return PathwayAssignedExercise(
      id: (json['id'] ?? '').toString(),
      type: (json['type'] ?? '').toString(),
      title: (json['title'] ?? '').toString(),
      labelVi: (json['labelVi'] ?? '').toString(),
      emoji: (json['emoji'] ?? '🎧').toString(),
      mode: (json['mode'] ?? 'standard').toString(),
    );
  }
}

class PathwayStageDetail {
  final String id;
  final String stageKey;
  final int stageOrder;
  final String title;
  final String titleVi;
  final String description;
  final String? audioUrl;
  final List<PathwayAssignedExercise>? _listeningExercises;
  final List<PathwayAssignedExercise>? _speakingExercises;
  final List<PathwayListeningQuestion> listeningQuestions;
  final List<PathwaySpeakingSentence> speakingSentences;
  final String listeningStatus;
  final int listeningBestPercent;
  final int listeningWrongCount;
  final String speakingStatus;
  final String? speakingBestTier;
  final String? speakingBestTierLabel;
  final int speakingMissedCount;
  final bool hasRemediation;

  List<PathwayAssignedExercise> get listeningExercises =>
      _listeningExercises ?? const [];
  List<PathwayAssignedExercise> get speakingExercises =>
      _speakingExercises ?? const [];

  const PathwayStageDetail({
    required this.id,
    required this.stageKey,
    required this.stageOrder,
    required this.title,
    required this.titleVi,
    required this.description,
    this.audioUrl,
    List<PathwayAssignedExercise>? listeningExercises,
    List<PathwayAssignedExercise>? speakingExercises,
    required this.listeningQuestions,
    required this.speakingSentences,
    required this.listeningStatus,
    required this.listeningBestPercent,
    required this.listeningWrongCount,
    required this.speakingStatus,
    this.speakingBestTier,
    this.speakingBestTierLabel,
    required this.speakingMissedCount,
    required this.hasRemediation,
  })  : _listeningExercises = listeningExercises,
        _speakingExercises = speakingExercises;

  bool get isListeningPassed => listeningStatus == 'passed';
  bool get isSpeakingPassed => speakingStatus == 'passed';

  factory PathwayStageDetail.fromJson(Map<String, dynamic> json) {
    final lProg = Map<String, dynamic>.from(json['listeningProgress'] as Map? ?? {});
    final sProg = Map<String, dynamic>.from(json['speakingProgress'] as Map? ?? {});
    final rawLEx = json['listeningExercises'] as List<dynamic>? ?? const [];
    final rawSEx = json['speakingExercises'] as List<dynamic>? ?? const [];
    final rawLQ = json['listeningQuestions'] as List<dynamic>? ?? const [];
    final rawSS = json['speakingSentences'] as List<dynamic>? ?? const [];
    return PathwayStageDetail(
      id: (json['id'] ?? '').toString(),
      stageKey: (json['stageKey'] ?? 'familiarize').toString(),
      stageOrder: (json['stageOrder'] as num?)?.toInt() ?? 1,
      title: (json['title'] ?? '').toString(),
      titleVi: (json['titleVi'] ?? '').toString(),
      description: (json['description'] ?? '').toString(),
      audioUrl: json['audioUrl']?.toString(),
      listeningExercises: rawLEx
          .map((e) => PathwayAssignedExercise.fromJson(Map<String, dynamic>.from(e as Map)))
          .toList(),
      speakingExercises: rawSEx
          .map((e) => PathwayAssignedExercise.fromJson(Map<String, dynamic>.from(e as Map)))
          .toList(),
      listeningQuestions: rawLQ
          .map((e) => PathwayListeningQuestion.fromJson(Map<String, dynamic>.from(e as Map)))
          .toList(),
      speakingSentences: rawSS
          .map((e) => PathwaySpeakingSentence.fromJson(Map<String, dynamic>.from(e as Map)))
          .toList(),
      listeningStatus: (lProg['status'] ?? 'not_started').toString(),
      listeningBestPercent: (lProg['bestPercent'] as num?)?.toInt() ?? 0,
      listeningWrongCount: (lProg['wrongCount'] as num?)?.toInt() ?? 0,
      speakingStatus: (sProg['status'] ?? 'not_started').toString(),
      speakingBestTier: sProg['bestTier']?.toString(),
      speakingBestTierLabel: sProg['bestTierLabel']?.toString(),
      speakingMissedCount: (sProg['missedCount'] as num?)?.toInt() ?? 0,
      hasRemediation: json['hasRemediation'] == true,
    );
  }
}

class PathwayLessonDetailData {
  final String id;
  final String topicId;
  final String topicTitle;
  final String topicTitleVi;
  final int lessonOrder;
  final String title;
  final String titleVi;
  final String description;
  final String cefrLevel;
  final String difficultyLabel;
  final int estimatedMinutes;
  final List<PathwayVocabItem> vocab;
  final bool isPassed;
  final bool tempUnlocked;
  final bool needsReview;
  final int failedAttempts;
  final bool canChallenge;
  final int stars;
  final List<PathwayStageDetail> stages;

  const PathwayLessonDetailData({
    required this.id,
    required this.topicId,
    required this.topicTitle,
    required this.topicTitleVi,
    required this.lessonOrder,
    required this.title,
    required this.titleVi,
    required this.description,
    required this.cefrLevel,
    required this.difficultyLabel,
    required this.estimatedMinutes,
    required this.vocab,
    required this.isPassed,
    required this.tempUnlocked,
    required this.needsReview,
    required this.failedAttempts,
    required this.canChallenge,
    required this.stars,
    required this.stages,
  });

  factory PathwayLessonDetailData.fromJson(Map<String, dynamic> json) {
    final lesson = Map<String, dynamic>.from(json['lesson'] as Map? ?? {});
    final rawVocab = lesson['vocab'] as List<dynamic>? ?? const [];
    final rawStages = json['stages'] as List<dynamic>? ?? const [];
    return PathwayLessonDetailData(
      id: (lesson['id'] ?? '').toString(),
      topicId: (lesson['topicId'] ?? '').toString(),
      topicTitle: (lesson['topicTitle'] ?? '').toString(),
      topicTitleVi: (lesson['topicTitleVi'] ?? '').toString(),
      lessonOrder: (lesson['lessonOrder'] as num?)?.toInt() ?? 1,
      title: (lesson['title'] ?? '').toString(),
      titleVi: (lesson['titleVi'] ?? '').toString(),
      description: (lesson['description'] ?? '').toString(),
      cefrLevel: (lesson['cefrLevel'] ?? 'A1').toString(),
      difficultyLabel: (lesson['difficultyLabel'] ?? 'Dễ').toString(),
      estimatedMinutes: (lesson['estimatedMinutes'] as num?)?.toInt() ?? 10,
      vocab: rawVocab
          .map((e) => PathwayVocabItem.fromJson(Map<String, dynamic>.from(e as Map)))
          .toList(),
      isPassed: lesson['isPassed'] == true,
      tempUnlocked: lesson['tempUnlocked'] == true,
      needsReview: lesson['needsReview'] == true,
      failedAttempts: (lesson['failedAttempts'] as num?)?.toInt() ?? 0,
      canChallenge: lesson['canChallenge'] == true,
      stars: (lesson['stars'] as num?)?.toInt() ?? 0,
      stages: rawStages
          .map((e) => PathwayStageDetail.fromJson(Map<String, dynamic>.from(e as Map)))
          .toList(),
    );
  }
}

class ChallengeExamData {
  final String? attemptId;
  final bool resumable;
  final int attemptsUsed24h;
  final int maxAttempts24h;
  final String lessonId;
  final String lessonTitle;
  final String lessonTitleVi;
  final int lessonOrder;
  final List<PathwayListeningQuestion> listeningQuestions;
  final List<PathwaySpeakingSentence> speakingQuestions;
  final Map<String, dynamic> savedAnswers;

  const ChallengeExamData({
    this.attemptId,
    this.resumable = false,
    this.attemptsUsed24h = 1,
    this.maxAttempts24h = 1,
    required this.lessonId,
    required this.lessonTitle,
    required this.lessonTitleVi,
    required this.lessonOrder,
    required this.listeningQuestions,
    required this.speakingQuestions,
    this.savedAnswers = const {},
  });

  factory ChallengeExamData.fromJson(Map<String, dynamic> json) {
    final lesson = Map<String, dynamic>.from(json['lesson'] as Map? ?? {});
    final rawL = json['listeningQuestions'] as List<dynamic>? ?? const [];
    final rawS = json['speakingQuestions'] as List<dynamic>? ?? const [];
    final savedMap = <String, dynamic>{};
    if (json['answers'] is List) {
      for (final a in json['answers']) {
        if (a is Map<String, dynamic> && a['qid'] != null) {
          savedMap[a['qid'].toString()] = a['answer'];
        }
      }
    }
    return ChallengeExamData(
      attemptId: json['attemptId']?.toString(),
      resumable: json['resumable'] == true,
      attemptsUsed24h: (json['attemptsUsed24h'] as num?)?.toInt() ?? 1,
      maxAttempts24h: (json['maxAttempts24h'] as num?)?.toInt() ?? 1,
      lessonId: (lesson['id'] ?? '').toString(),
      lessonTitle: (lesson['title'] ?? '').toString(),
      lessonTitleVi: (lesson['titleVi'] ?? '').toString(),
      lessonOrder: (lesson['lessonOrder'] as num?)?.toInt() ?? 1,
      listeningQuestions: rawL
          .map((e) => PathwayListeningQuestion.fromJson(Map<String, dynamic>.from(e as Map)))
          .toList(),
      speakingQuestions: rawS
          .map((e) => PathwaySpeakingSentence.fromJson(Map<String, dynamic>.from(e as Map)))
          .toList(),
      savedAnswers: savedMap,
    );
  }
}

class RemediationData {
  final String stageId;
  final String stageTitle;
  final String lessonTitle;
  final String? audioUrl;
  final bool hasErrors;
  final int estimatedMinutes;
  final List<PathwayListeningQuestion> listeningItems;
  final List<PathwaySpeakingSentence> speakingItems;

  const RemediationData({
    required this.stageId,
    required this.stageTitle,
    required this.lessonTitle,
    this.audioUrl,
    required this.hasErrors,
    required this.estimatedMinutes,
    required this.listeningItems,
    required this.speakingItems,
  });

  factory RemediationData.fromJson(Map<String, dynamic> json) {
    final rawL = json['listeningItems'] as List<dynamic>? ?? const [];
    final rawS = json['speakingItems'] as List<dynamic>? ?? const [];
    return RemediationData(
      stageId: (json['stageId'] ?? '').toString(),
      stageTitle: (json['stageTitle'] ?? '').toString(),
      lessonTitle: (json['lessonTitle'] ?? '').toString(),
      audioUrl: json['audioUrl']?.toString(),
      hasErrors: json['hasErrors'] == true,
      estimatedMinutes: (json['estimatedMinutes'] as num?)?.toInt() ?? 3,
      listeningItems: rawL
          .map((e) => PathwayListeningQuestion.fromJson(Map<String, dynamic>.from(e as Map)))
          .toList(),
      speakingItems: rawS
          .map((e) => PathwaySpeakingSentence.fromJson(Map<String, dynamic>.from(e as Map)))
          .toList(),
    );
  }
}

class ReviewLessonItem {
  final String lessonId;
  final String topicId;
  final String topicTitleVi;
  final int lessonOrder;
  final String title;
  final String titleVi;
  final String cefrLevel;
  final String difficultyLabel;
  final int failedAttempts;
  final int listeningBestPercent;
  final String? speakingBestTierLabel;

  const ReviewLessonItem({
    required this.lessonId,
    required this.topicId,
    required this.topicTitleVi,
    required this.lessonOrder,
    required this.title,
    required this.titleVi,
    required this.cefrLevel,
    required this.difficultyLabel,
    required this.failedAttempts,
    required this.listeningBestPercent,
    this.speakingBestTierLabel,
  });

  factory ReviewLessonItem.fromJson(Map<String, dynamic> json) {
    return ReviewLessonItem(
      lessonId: (json['lessonId'] ?? '').toString(),
      topicId: (json['topicId'] ?? '').toString(),
      topicTitleVi: (json['topicTitleVi'] ?? json['topicTitle'] ?? '').toString(),
      lessonOrder: (json['lessonOrder'] as num?)?.toInt() ?? 1,
      title: (json['title'] ?? '').toString(),
      titleVi: (json['titleVi'] ?? '').toString(),
      cefrLevel: (json['cefrLevel'] ?? 'A1').toString(),
      difficultyLabel: (json['difficultyLabel'] ?? 'Dễ').toString(),
      failedAttempts: (json['failedAttempts'] as num?)?.toInt() ?? 0,
      listeningBestPercent: (json['listeningBestPercent'] as num?)?.toInt() ?? 0,
      speakingBestTierLabel: json['speakingBestTierLabel']?.toString(),
    );
  }
}
