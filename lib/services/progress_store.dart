/// 앱 진도 저장소 선택.
///
/// - 웹/태블릿 브라우저: localStorage
/// - 그 외(안드로이드·데스크톱): 임시 폴더의 JSON 파일
/// - 테스트/미지원 플랫폼: 메모리
library;

import 'progress_store_base.dart';
import 'progress_store_stub.dart'
    if (dart.library.io) 'progress_store_io.dart'
    if (dart.library.js_interop) 'progress_store_web.dart' as platform;

export 'progress_store_base.dart';

ProgressStore createProgressStore() => platform.createPlatformProgressStore();
