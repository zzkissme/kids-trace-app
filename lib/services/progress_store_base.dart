/// 진도 저장소 인터페이스.
///
/// 지금은 기기 로컬(웹은 localStorage, 그 외는 임시 파일)에 저장하지만,
/// 로그인·클라우드 동기화를 붙일 때 이 인터페이스만 Firestore 구현으로 바꾸면 된다.
abstract class ProgressStore {
  Future<String?> read();
  Future<void> write(String data);
  Future<void> clear();
}

/// 테스트와 저장소가 없는 환경을 위한 메모리 저장소.
class MemoryProgressStore implements ProgressStore {
  MemoryProgressStore([this._data]);

  String? _data;

  @override
  Future<String?> read() async => _data;

  @override
  Future<void> write(String data) async => _data = data;

  @override
  Future<void> clear() async => _data = null;
}
