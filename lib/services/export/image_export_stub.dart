import 'dart:typed_data';

import 'image_export_base.dart';

/// 웹이 아닌 곳(테스트·안드로이드 앱)에서는 아직 그림을 내보내지 못한다.
/// 화면은 이 결과를 받아 "지금은 이미지로 저장할 수 없어요" 라고 알려 준다.
Future<ImageExportOutcome> saveImageOnPlatform(
  Uint8List bytes,
  String fileName,
) async =>
    ImageExportOutcome.unsupported;

Future<ImageExportOutcome> shareImageOnPlatform(
  Uint8List bytes,
  String fileName,
  String title,
  String? text,
) async =>
    ImageExportOutcome.unsupported;
