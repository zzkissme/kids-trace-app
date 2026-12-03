import 'dart:ui' show VoidCallback;

/// 축하 팝업에 넘기는 내용.
///
/// 글자를 다 썼을 때는 [detail] 을 비워 두면 `가 · 가  3획 완성!` 처럼
/// 획수로 문장을 만든다. 퀴즈처럼 획이 없는 활동은 [detail] 을 직접 넣는다.
class CelebrationRequest {
  const CelebrationRequest({
    required this.symbol,
    required this.name,
    this.strokeCount = 1,
    this.detail,
    this.nextLabel = '다음 글자',
    this.stars = 3,
    this.onNext,
    this.onRetry,
  });

  /// 팝업 위쪽에 크게 보여 줄 글자·그림 기호
  final String symbol;

  /// 읽는 이름
  final String name;

  /// 완성한 획 수 (글자 활동)
  final int strokeCount;

  /// 획수 대신 보여 줄 설명 (퀴즈 정답 등)
  final String? detail;

  /// 오른쪽 버튼 이름 (다음 글자 / 다음 문제)
  final String nextLabel;

  /// 채워 줄 별 개수 (0~3)
  final int stars;

  /// 버튼을 눌렀을 때 할 일. 화면이 정해 준다.
  final VoidCallback? onNext;
  final VoidCallback? onRetry;

  String get detailText => detail ?? '$symbol · $name  $strokeCount획 완성!';
}
