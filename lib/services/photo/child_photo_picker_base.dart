/// 아이 사진 고르기 결과.
///
/// 160×160 JPEG 를 `data:image/jpeg;base64,…` 한 줄로 돌려준다.
enum ChildPhotoPickStatus {
  /// 사진을 골라 줄였다.
  picked,

  /// 사용자가 고르지 않고 창을 닫았다.
  cancelled,

  /// 이 환경에서는 파일 창을 열 수 없다 (테스트·앱 등).
  unsupported,

  /// 골랐지만 읽거나 줄이지 못했다.
  failed,
}

class ChildPhotoPick {
  const ChildPhotoPick.picked(this.dataUrl)
      : status = ChildPhotoPickStatus.picked;

  const ChildPhotoPick.cancelled()
      : status = ChildPhotoPickStatus.cancelled,
        dataUrl = null;

  const ChildPhotoPick.unsupported()
      : status = ChildPhotoPickStatus.unsupported,
        dataUrl = null;

  const ChildPhotoPick.failed()
      : status = ChildPhotoPickStatus.failed,
        dataUrl = null;

  final ChildPhotoPickStatus status;
  final String? dataUrl;

  bool get isPicked =>
      status == ChildPhotoPickStatus.picked && (dataUrl?.isNotEmpty ?? false);

  /// 고르지 못했을 때 창 안에 보여 줄 한 줄 (취소에는 아무 말도 하지 않는다)
  String? get problem => switch (status) {
        ChildPhotoPickStatus.unsupported =>
          '이 환경에서는 사진을 고를 수 없어요. 브라우저에서 열어 주세요.',
        ChildPhotoPickStatus.failed => '사진을 읽지 못했어요. 다른 사진으로 다시 해 주세요.',
        ChildPhotoPickStatus.picked || ChildPhotoPickStatus.cancelled => null,
      };
}
