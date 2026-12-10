import 'dart:io';

import 'progress_store_base.dart';

/// 앱을 다시 열어도 진도가 남도록 임시 폴더에 JSON 한 장으로 저장한다.
/// (플러그인 없이 동작하도록 만든 로컬 저장. 로그인하면 같은 자료를 Firestore 에도 올린다)
class FileProgressStore implements ProgressStore {
  FileProgressStore({String fileName = 'progress.json'})
      : _file = File(
          '${Directory.systemTemp.path}${Platform.pathSeparator}'
          'kids_trace_app${Platform.pathSeparator}$fileName',
        );

  final File _file;

  @override
  Future<String?> read() async {
    try {
      if (!await _file.exists()) return null;
      return await _file.readAsString();
    } catch (_) {
      return null;
    }
  }

  @override
  Future<void> write(String data) async {
    try {
      await _file.parent.create(recursive: true);
      await _file.writeAsString(data, flush: true);
    } catch (_) {
      // 저장에 실패해도 학습은 계속되도록 조용히 넘어간다.
    }
  }

  @override
  Future<void> clear() async {
    try {
      if (await _file.exists()) await _file.delete();
    } catch (_) {
      // 무시
    }
  }
}

ProgressStore createPlatformProgressStore({String key = defaultProgressKey}) =>
    FileProgressStore(fileName: '$key.json');
