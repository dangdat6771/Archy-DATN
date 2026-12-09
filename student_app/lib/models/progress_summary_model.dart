class RecentAttemptItem {
  final String? _attemptId;
  final String? _exerciseId;
  final String? _exerciseTitle;
  final String? _topicId;
  final String? _topicTitle;
  final String? _skill;
  final String? _type;
  final int? _percent;
  final int? _correct;
  final int? _total;
  final String? _transcript;
  final String? audioUrl;
  final DateTime? submittedAt;

  String get attemptId => _attemptId ?? '';
  String get exerciseId => _exerciseId ?? '';
  String get exerciseTitle => _exerciseTitle ?? 'Bài luyện tập';
  String get topicId => _topicId ?? '';
  String get topicTitle => _topicTitle ?? 'Chủ đề';
  String get skill => _skill ?? (type.startsWith('speaking') ? 'speaking' : 'listening');
  String get type => _type ?? 'listening_mcq';
  int get percent => _percent ?? 0;
  int get correct => _correct ?? 0;
  int get total => _total ?? 0;
  String get transcript => _transcript ?? '';

  RecentAttemptItem({
    required String attemptId,
    required String exerciseId,
    required String exerciseTitle,
    required String topicId,
    required String topicTitle,
    String skill = 'listening',
    required String type,
    required int percent,
    int correct = 0,
    int total = 0,
    String transcript = '',
    this.audioUrl,
    this.submittedAt,
  })  : _attemptId = attemptId,
        _exerciseId = exerciseId,
        _exerciseTitle = exerciseTitle,
        _topicId = topicId,
        _topicTitle = topicTitle,
        _skill = skill,
        _type = type,
        _percent = percent,
        _correct = correct,
        _total = total,
        _transcript = transcript;

  static int _parseInt(dynamic val, [int fallback = 0]) {
    if (val is int) return val;
    if (val is num) return val.toInt();
    if (val != null) return int.tryParse(val.toString()) ?? fallback;
    return fallback;
  }

  factory RecentAttemptItem.fromJson(Map<String, dynamic> json) {
    DateTime? parsedDate;
    if (json['submittedAt'] != null) {
      parsedDate = DateTime.tryParse(json['submittedAt'].toString());
    }

    final resMap =
        json['result'] is Map<String, dynamic> ? json['result'] : const {};
    final resolvedPercent = json['percent'] != null
        ? _parseInt(json['percent'])
        : _parseInt(resMap['percent']);
    final resolvedCorrect = json['correct'] != null
        ? _parseInt(json['correct'])
        : _parseInt(resMap['correct']);
    final resolvedTotal = json['total'] != null
        ? _parseInt(json['total'])
        : _parseInt(resMap['total']);
    final resolvedType = json['type']?.toString() ?? 'listening_mcq';
    final resolvedSkill = json['skill']?.toString() ??
        (resolvedType.startsWith('speaking') ? 'speaking' : 'listening');

    return RecentAttemptItem(
      attemptId:
          json['attemptId']?.toString() ?? json['id']?.toString() ?? '',
      exerciseId: json['exerciseId']?.toString() ?? '',
      exerciseTitle: json['exerciseTitle']?.toString() ?? 'Bài luyện tập',
      topicId: json['topicId']?.toString() ?? '',
      topicTitle: json['topicTitle']?.toString() ?? 'Chủ đề',
      skill: resolvedSkill,
      type: resolvedType,
      percent: resolvedPercent,
      correct: resolvedCorrect,
      total: resolvedTotal,
      transcript: json['transcript']?.toString() ?? '',
      audioUrl: json['audioUrl']?.toString() ?? resMap['audioUrl']?.toString(),
      submittedAt: parsedDate,
    );
  }
}

class TopicProgressItem {
  final String? _topicId;
  final String? _title;
  final String? _titleVi;
  final int? _order;
  final String? _cefrLevel;
  final int? _completedExercises;
  final int? _totalPublishedExercises;
  final int? _attemptsCount;
  final int? _averagePercent;

  String get topicId => _topicId ?? '';
  String get title => _title ?? '';
  String get titleVi => _titleVi ?? '';
  int get order => _order ?? 1;
  String get cefrLevel => _cefrLevel ?? 'A1';
  int get completedExercises => _completedExercises ?? 0;
  int get totalPublishedExercises => _totalPublishedExercises ?? 0;
  int get attemptsCount => _attemptsCount ?? 0;
  int get averagePercent => _averagePercent ?? 0;

  TopicProgressItem({
    required String topicId,
    required String title,
    String titleVi = '',
    int order = 1,
    String cefrLevel = 'A1',
    required int completedExercises,
    required int totalPublishedExercises,
    int attemptsCount = 0,
    required int averagePercent,
  })  : _topicId = topicId,
        _title = title,
        _titleVi = titleVi,
        _order = order,
        _cefrLevel = cefrLevel,
        _completedExercises = completedExercises,
        _totalPublishedExercises = totalPublishedExercises,
        _attemptsCount = attemptsCount,
        _averagePercent = averagePercent;

  factory TopicProgressItem.fromJson(Map<String, dynamic> json) {
    final totalEx = json['totalPublishedExercises'] != null
        ? RecentAttemptItem._parseInt(json['totalPublishedExercises'])
        : RecentAttemptItem._parseInt(json['totalExercises']);
    return TopicProgressItem(
      topicId: json['topicId']?.toString() ?? '',
      title: json['title']?.toString() ?? '',
      titleVi: json['titleVi']?.toString() ?? '',
      order: RecentAttemptItem._parseInt(json['order'], 1),
      cefrLevel: json['cefrLevel']?.toString() ?? 'A1',
      completedExercises:
          RecentAttemptItem._parseInt(json['completedExercises']),
      totalPublishedExercises: totalEx,
      attemptsCount: RecentAttemptItem._parseInt(json['attemptsCount']),
      averagePercent: RecentAttemptItem._parseInt(json['averagePercent']),
    );
  }

  double get completionRatio {
    final total = totalPublishedExercises;
    if (total <= 0) return 0.0;
    return (completedExercises / total).clamp(0.0, 1.0);
  }
}

class DayActivityItem {
  final String? _dayLabel;
  final String? _fullDate;
  final bool? _isDone;
  final bool? _isToday;
  final int? _completedCount;

  String get dayLabel => _dayLabel ?? '';
  String get fullDate => _fullDate ?? '';
  bool get isDone => _isDone ?? false;
  bool get isToday => _isToday ?? false;
  int get completedCount => _completedCount ?? 0;

  DayActivityItem({
    required String dayLabel,
    required String fullDate,
    required bool isDone,
    required bool isToday,
    required int completedCount,
  })  : _dayLabel = dayLabel,
        _fullDate = fullDate,
        _isDone = isDone,
        _isToday = isToday,
        _completedCount = completedCount;

  factory DayActivityItem.fromJson(Map<String, dynamic> json) {
    return DayActivityItem(
      dayLabel: json['dayLabel']?.toString() ?? '',
      fullDate: json['fullDate']?.toString() ?? '',
      isDone: json['isDone'] == true,
      isToday: json['isToday'] == true,
      completedCount: RecentAttemptItem._parseInt(json['completedCount']),
    );
  }
}

class MethodProgressItem {
  final String? _type;
  final int? _attempts;
  final int? _completedExercises;
  final int? _averagePercent;

  String get type => _type ?? '';
  int get attempts => _attempts ?? 0;
  int get completedExercises => _completedExercises ?? 0;
  int get averagePercent => _averagePercent ?? 0;

  MethodProgressItem({
    required String type,
    required int attempts,
    required int completedExercises,
    required int averagePercent,
  })  : _type = type,
        _attempts = attempts,
        _completedExercises = completedExercises,
        _averagePercent = averagePercent;

  factory MethodProgressItem.fromJson(Map<String, dynamic> json) {
    return MethodProgressItem(
      type: json['type']?.toString() ?? '',
      attempts: RecentAttemptItem._parseInt(json['attempts']),
      completedExercises:
          RecentAttemptItem._parseInt(json['completedExercises']),
      averagePercent: RecentAttemptItem._parseInt(json['averagePercent']),
    );
  }
}

class ProgressSummaryModel {
  final int? _totalCompleted;
  final int? _totalAttempts;
  final int? _totalPublishedExercises;
  final int? _averagePercent;
  final int? _listeningAveragePercent;
  final int? _listeningAttemptsCount;
  final int? _listeningCompletedExercises;
  final int? _listeningTotalExercises;
  final int? _listeningMethodCount;
  final int? _speakingAveragePercent;
  final int? _speakingAttemptsCount;
  final int? _speakingCompletedExercises;
  final int? _speakingTotalExercises;
  final int? _speakingMethodCount;
  final int? _weeklyCompleted;
  final List<DayActivityItem>? _weeklyActivity;
  final List<MethodProgressItem>? _byMethod;
  final List<RecentAttemptItem>? _recent;
  final List<TopicProgressItem>? _byTopic;

  int get totalCompleted => _totalCompleted ?? 0;
  int get totalAttempts => _totalAttempts ?? recent.length;
  int get totalPublishedExercises => _totalPublishedExercises ?? 0;
  int get averagePercent => _averagePercent ?? 0;
  int get listeningAveragePercent => _listeningAveragePercent ?? 0;
  int get listeningAttemptsCount => _listeningAttemptsCount ?? 0;
  int get listeningCompletedExercises => _listeningCompletedExercises ?? 0;
  int get listeningTotalExercises => _listeningTotalExercises ?? 0;
  int get listeningMethodCount => _listeningMethodCount ?? 0;
  int get speakingAveragePercent => _speakingAveragePercent ?? 0;
  int get speakingAttemptsCount => _speakingAttemptsCount ?? 0;
  int get speakingCompletedExercises => _speakingCompletedExercises ?? 0;
  int get speakingTotalExercises => _speakingTotalExercises ?? 0;
  int get speakingMethodCount => _speakingMethodCount ?? 0;
  int get weeklyCompleted => _weeklyCompleted ?? 0;
  List<DayActivityItem> get weeklyActivity => _weeklyActivity ?? const [];
  List<MethodProgressItem> get byMethod => _byMethod ?? const [];
  List<RecentAttemptItem> get recent => _recent ?? const [];
  List<TopicProgressItem> get byTopic => _byTopic ?? const [];

  ProgressSummaryModel({
    required int totalCompleted,
    int totalAttempts = 0,
    int totalPublishedExercises = 0,
    int averagePercent = 0,
    int listeningAveragePercent = 0,
    int listeningAttemptsCount = 0,
    int listeningCompletedExercises = 0,
    int listeningTotalExercises = 0,
    int listeningMethodCount = 0,
    int speakingAveragePercent = 0,
    int speakingAttemptsCount = 0,
    int speakingCompletedExercises = 0,
    int speakingTotalExercises = 0,
    int speakingMethodCount = 0,
    int weeklyCompleted = 0,
    List<DayActivityItem> weeklyActivity = const [],
    List<MethodProgressItem> byMethod = const [],
    required List<RecentAttemptItem> recent,
    required List<TopicProgressItem> byTopic,
  })  : _totalCompleted = totalCompleted,
        _totalAttempts = totalAttempts,
        _totalPublishedExercises = totalPublishedExercises,
        _averagePercent = averagePercent,
        _listeningAveragePercent = listeningAveragePercent,
        _listeningAttemptsCount = listeningAttemptsCount,
        _listeningCompletedExercises = listeningCompletedExercises,
        _listeningTotalExercises = listeningTotalExercises,
        _listeningMethodCount = listeningMethodCount,
        _speakingAveragePercent = speakingAveragePercent,
        _speakingAttemptsCount = speakingAttemptsCount,
        _speakingCompletedExercises = speakingCompletedExercises,
        _speakingTotalExercises = speakingTotalExercises,
        _speakingMethodCount = speakingMethodCount,
        _weeklyCompleted = weeklyCompleted,
        _weeklyActivity = weeklyActivity,
        _byMethod = byMethod,
        _recent = recent,
        _byTopic = byTopic;

  factory ProgressSummaryModel.fromJson(Map<String, dynamic> json) {
    final overallMap =
        json['overall'] is Map<String, dynamic> ? json['overall'] : const {};
    final bySkillMap =
        json['bySkill'] is Map<String, dynamic> ? json['bySkill'] : const {};
    final listenMap = bySkillMap['listening'] is Map<String, dynamic>
        ? bySkillMap['listening']
        : const {};
    final speakMap = bySkillMap['speaking'] is Map<String, dynamic>
        ? bySkillMap['speaking']
        : const {};

    final rawRecent = (json['recent'] as List<dynamic>?) ??
        (json['recentAttempts'] as List<dynamic>?) ??
        const [];
    final recentList = rawRecent
        .whereType<Map<String, dynamic>>()
        .map(RecentAttemptItem.fromJson)
        .toList();

    final byTopicList = (json['byTopic'] as List<dynamic>?)
            ?.whereType<Map<String, dynamic>>()
            .map(TopicProgressItem.fromJson)
            .toList() ??
        [];

    final weeklyList = (json['weeklyActivity'] as List<dynamic>?)
            ?.whereType<Map<String, dynamic>>()
            .map(DayActivityItem.fromJson)
            .toList() ??
        [];

    final byMethodList = (json['byMethod'] as List<dynamic>?)
            ?.whereType<Map<String, dynamic>>()
            .map(MethodProgressItem.fromJson)
            .toList() ??
        [];

    final totalCompleted = json['totalCompleted'] != null
        ? RecentAttemptItem._parseInt(json['totalCompleted'])
        : RecentAttemptItem._parseInt(overallMap['completedExercises']);
    final totalAttempts = json['totalAttempts'] != null
        ? RecentAttemptItem._parseInt(json['totalAttempts'])
        : (overallMap['totalAttempts'] != null
            ? RecentAttemptItem._parseInt(overallMap['totalAttempts'])
            : recentList.length);
    final totalPublished = json['totalPublishedExercises'] != null
        ? RecentAttemptItem._parseInt(json['totalPublishedExercises'])
        : RecentAttemptItem._parseInt(overallMap['totalPublishedExercises']);
    final avgPct = json['averagePercent'] != null
        ? RecentAttemptItem._parseInt(json['averagePercent'])
        : RecentAttemptItem._parseInt(overallMap['averagePercent']);

    return ProgressSummaryModel(
      totalCompleted: totalCompleted,
      totalAttempts: totalAttempts,
      totalPublishedExercises: totalPublished,
      averagePercent: avgPct,
      listeningAveragePercent:
          RecentAttemptItem._parseInt(listenMap['averagePercent']),
      listeningAttemptsCount:
          RecentAttemptItem._parseInt(listenMap['attempts']),
      listeningCompletedExercises:
          RecentAttemptItem._parseInt(listenMap['completedExercises']),
      listeningTotalExercises:
          RecentAttemptItem._parseInt(listenMap['totalExercises']),
      listeningMethodCount:
          RecentAttemptItem._parseInt(listenMap['methodCount']),
      speakingAveragePercent:
          RecentAttemptItem._parseInt(speakMap['averagePercent']),
      speakingAttemptsCount:
          RecentAttemptItem._parseInt(speakMap['attempts']),
      speakingCompletedExercises:
          RecentAttemptItem._parseInt(speakMap['completedExercises']),
      speakingTotalExercises:
          RecentAttemptItem._parseInt(speakMap['totalExercises']),
      speakingMethodCount:
          RecentAttemptItem._parseInt(speakMap['methodCount']),
      weeklyCompleted: RecentAttemptItem._parseInt(json['weeklyCompleted']),
      weeklyActivity: weeklyList,
      byMethod: byMethodList,
      recent: recentList,
      byTopic: byTopicList,
    );
  }

  int get overallAveragePercent {
    final avg = averagePercent;
    if (avg > 0) return avg;
    final list = recent;
    if (list.isEmpty) return 0;
    final sum = list.fold<int>(0, (acc, item) => acc + (item.percent));
    return (sum / list.length).round();
  }
}
