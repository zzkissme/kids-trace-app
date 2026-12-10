import 'dart:async';

import 'package:kids_trace_app/services/cloud/cloud_api.dart';

/// 테스트용 클라우드 — 로그인·저장·다른 기기 변경을 손으로 흉내 낸다.
class FakeCloudClient implements CloudClient {
  FakeCloudClient({this.current});

  /// 지금 로그인한 사람 (테스트에서 바꿔 가며 쓴다)
  CloudUser? current;

  /// 계정별로 저장된 자료
  final Map<String, String> saved = <String, String>{};

  /// 로그인할 때 던질 오류 (예: 비밀번호 틀림)
  CloudException? signInError;

  /// 초기화가 실패하는지
  bool failInitialize = false;

  int saveCount = 0;
  bool ready = false;

  final StreamController<CloudUser?> _authController =
      StreamController<CloudUser?>.broadcast();
  final StreamController<String?> _dataController =
      StreamController<String?>.broadcast();

  @override
  bool get isReady => ready;

  @override
  Future<void> initialize() async {
    if (failInitialize) {
      throw const CloudException('init-failed', '클라우드 연결을 열지 못했어요.');
    }
    ready = true;
  }

  @override
  CloudUser? get currentUser => current;

  @override
  Stream<CloudUser?> authStateChanges() => _authController.stream;

  @override
  Future<CloudUser> signInWithGoogle() async {
    return _complete(
      const CloudUser(
        uid: 'uid-parent',
        email: 'parent@example.com',
        displayName: '학부모',
        provider: CloudProvider.google,
      ),
    );
  }

  @override
  Future<CloudUser> signInWithEmail(String email, String password) async {
    return _complete(
      CloudUser(
        uid: 'uid-parent',
        email: email,
        displayName: null,
        provider: CloudProvider.password,
      ),
    );
  }

  @override
  Future<CloudUser> signUpWithEmail(String email, String password) async {
    return _complete(
      CloudUser(uid: 'uid-parent', email: email, provider: CloudProvider.password),
    );
  }

  CloudUser _complete(CloudUser user) {
    final error = signInError;
    if (error != null) throw error;
    current = user;
    return user;
  }

  @override
  Future<void> signOut() async {
    current = null;
    _authController.add(null);
  }

  @override
  Future<String?> loadData(String uid) async => saved[uid];

  @override
  Future<void> saveData(String uid, String payload) async {
    saveCount++;
    saved[uid] = payload;
  }

  @override
  Stream<String?> watchData(String uid) => _dataController.stream;

  /// 다른 기기에서 저장한 것처럼 알린다.
  void emitRemote(String payload) {
    saved[current?.uid ?? 'uid-parent'] = payload;
    _dataController.add(payload);
  }

  /// 로그인 상태가 바뀐 것처럼 알린다 (새로 열었을 때 로그인 복원 등)
  void emitAuth(CloudUser? user) {
    current = user;
    _authController.add(user);
  }

  Future<void> close() async {
    await _authController.close();
    await _dataController.close();
  }
}
