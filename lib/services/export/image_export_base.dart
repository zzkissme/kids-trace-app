/// 연습장 그림을 기기로 내보낼 때 돌려주는 결과.
enum ImageExportOutcome {
  /// 저장했거나 공유 창을 열어 넘겼다.
  done,

  /// 사용자가 공유 창을 닫았다 (실패가 아니다).
  cancelled,

  /// 이 브라우저·기기에서는 할 수 없다.
  unsupported,

  /// 해 보려 했지만 실패했다.
  failed,
}
