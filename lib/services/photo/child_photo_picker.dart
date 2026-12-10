/// 아이 사진 고르기의 플랫폼별 구현 고르기.
///
/// - 웹(태블릿·폰 브라우저): 숨은 파일 입력을 열어 사진을 고르게 하고
///   가운데를 정사각형으로 잘라 160×160 JPEG 로 줄여 돌려준다.
/// - 그 밖의 환경(테스트·앱): 아직 지원하지 않는다고 알린다.
library;

import 'child_photo_picker_base.dart';
import 'child_photo_picker_stub.dart'
    if (dart.library.js_interop) 'child_photo_picker_web.dart' as platform;

export 'child_photo_picker_base.dart';

/// 지금 환경에서 사진 고르기를 쓸 수 있는지
bool get isChildPhotoPickSupported =>
    platform.isChildPhotoPickSupportedOnPlatform;

/// 사진을 골라 작은 data URL 로 돌려준다.
Future<ChildPhotoPick> pickChildPhoto() =>
    platform.pickChildPhotoOnPlatform();
