import 'child_photo_picker_base.dart';

/// 브라우저가 아닌 곳(테스트·앱)에서는 사진 고르기를 아직 쓸 수 없다.
/// 화면은 이 환경에서 안내 문구만 보여 주고, 이모지 아바타를 그대로 쓴다.
bool get isChildPhotoPickSupportedOnPlatform => false;

Future<ChildPhotoPick> pickChildPhotoOnPlatform() async =>
    const ChildPhotoPick.unsupported();
