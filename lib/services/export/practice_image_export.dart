/// 연습장 이미지 저장·공유의 플랫폼별 구현 고르기.
///
/// - 웹(태블릿·폰 브라우저): 내려받기 + 브라우저 공유 창
/// - 그 밖의 환경(테스트·안드로이드 앱): 아직 지원하지 않음
library;

import 'dart:typed_data';

import 'image_export_base.dart';
import 'image_export_stub.dart'
    if (dart.library.js_interop) 'image_export_web.dart' as platform;

export 'image_export_base.dart';

/// 만든 PNG 를 기기에 저장한다.
Future<ImageExportOutcome> savePracticeImage(
  Uint8List bytes, {
  required String fileName,
}) =>
    platform.saveImageOnPlatform(bytes, fileName);

/// 만든 PNG 를 브라우저 공유 창(사진 저장·카카오톡 등)으로 넘긴다.
Future<ImageExportOutcome> sharePracticeImage(
  Uint8List bytes, {
  required String fileName,
  required String title,
  String? text,
}) =>
    platform.shareImageOnPlatform(bytes, fileName, title, text);
