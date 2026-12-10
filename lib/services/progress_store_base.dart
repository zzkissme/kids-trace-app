/// 진도 저장소 인터페이스.
///
/// 기기 로컬(웹은 localStorage, 그 외는 임시 파일)에 저장하면서,
/// 로그인했을 때는 같은 모양의 자료를 Firestore 에도 올린다.
abstract class ProgressStore {
  Future<String?> read();
  Future<void> write(String data);
  Future<void> clear();
}

/// 진도(별·아이)를 담는 기본 저장 칸 이름
const String defaultProgressKey = 'kids_trace_app.progress.v1';

/// 테스트와 저장소가 없는 환경을 위한 메모리 저장소.
class MemoryProgressStore implements ProgressStore {
  MemoryProgressStore([this._data]);

  String? _data;

  /// 시험에서 몇 번 저장했는지 볼 때 쓴다.
  int writeCount = 0;

  @override
  Future<String?> read() async => _data;

  @override
  Future<void> write(String data) async {
    _data = data;
    writeCount++;
  }

  @override
  Future<void> clear() async => _data = null;
}
