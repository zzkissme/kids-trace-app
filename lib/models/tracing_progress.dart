/// 아이별·글자별 따라쓰기 진도.
///
/// 저장 경로를 그대로 Firebase Firestore 로 옮길 수 있도록 필드 이름을 맞춰 두었다.
/// (문서: `children/{childId}/progress/{letterId}`)
class TracingProgress {
  const TracingProgress({
    required this.childId,
    required this.letterId,
    this.completedStrokes = 0,
    this.strokeCount = 0,
    this.starsEarned = 0,
    this.attempts = 0,
    this.lastPracticedAt,
  });

  final String childId;

  /// 글자 id (예: c_giyeok, n_1)
  final String letterId;

  /// 이번 연습에서 마지막으로 완성한 획 수 (획순 안내용)
  final int completedStrokes;

  /// 글자의 전체 획 수
  final int strokeCount;

  /// 이 글자에서 받은 별 (0~3)
  final int starsEarned;

  /// 연습한 횟수
  final int attempts;

  final DateTime? lastPracticedAt;

  bool get isCompleted => starsEarned > 0;

  TracingProgress copyWith({
    int? completedStrokes,
    int? strokeCount,
    int? starsEarned,
    int? attempts,
    DateTime? lastPracticedAt,
  }) {
    return TracingProgress(
      childId: childId,
      letterId: letterId,
      completedStrokes: completedStrokes ?? this.completedStrokes,
      strokeCount: strokeCount ?? this.strokeCount,
      starsEarned: starsEarned ?? this.starsEarned,
      attempts: attempts ?? this.attempts,
      lastPracticedAt: lastPracticedAt ?? this.lastPracticedAt,
    );
  }

  Map<String, dynamic> toJson() => <String, dynamic>{
        'childId': childId,
        'letterId': letterId,
        'completedStrokes': completedStrokes,
        'strokeCount': strokeCount,
        'starsEarned': starsEarned,
        'attempts': attempts,
        'lastPracticedAt': lastPracticedAt?.toIso8601String(),
      };

  factory TracingProgress.fromJson(Map<String, dynamic> json) {
    return TracingProgress(
      childId: json['childId'] as String? ?? '',
      letterId: json['letterId'] as String? ?? '',
      completedStrokes: (json['completedStrokes'] as num?)?.toInt() ?? 0,
      strokeCount: (json['strokeCount'] as num?)?.toInt() ?? 0,
      starsEarned: (json['starsEarned'] as num?)?.toInt() ?? 0,
      attempts: (json['attempts'] as num?)?.toInt() ?? 0,
      lastPracticedAt: DateTime.tryParse(json['lastPracticedAt'] as String? ?? ''),
    );
  }
}
