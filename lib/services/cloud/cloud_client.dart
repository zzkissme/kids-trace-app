/// 클라우드 통로 선택.
///
/// - 웹(브라우저): Firebase (로그인 + Firestore)
/// - 그 밖(테스트·네이티브): 클라우드 없음 → 기기 저장만
library;

import 'cloud_api.dart';
import 'cloud_client_stub.dart'
    if (dart.library.js_interop) 'cloud_client_web.dart' as platform;

/// 클라우드를 쓸 수 없는 환경이면 null.
CloudClient? createCloudClient() => platform.createPlatformCloudClient();
