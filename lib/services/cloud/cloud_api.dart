import 'package:flutter/foundation.dart';

/// 로그인에 쓴 방법.
enum CloudProvider {
  google('Google 계정'),
  password('이메일 계정'),
  unknown('내 계정');

  const CloudProvider(this.label);

  final String label;
}

/// 로그인해서 들어온 사람 한 명.
@immutable
class CloudUser {
  const CloudUser({
    required this.uid,
    this.email,
    this.displayName,
    this.provider = CloudProvider.unknown,
  });

  /// 계정마다 다른 고유 id (Firestore 경로 `users/{uid}` 에 쓴다)
  final String uid;

  final String? email;
  final String? displayName;
  final CloudProvider provider;

  /// 화면에 보여 줄 짧은 이름 — 별명 → 이메일 앞부분 → '내 계정'
  String get label {
    final name = displayName?.trim() ?? '';
    if (name.isNotEmpty) return name;
    final mail = email?.trim() ?? '';
    if (mail.contains('@')) {
      final local = mail.split('@').first.trim();
      if (local.isNotEmpty) return local;
    }
    if (mail.isNotEmpty) return mail;
    return '내 계정';
  }

  @override
  bool operator ==(Object other) =>
      other is CloudUser &&
      other.uid == uid &&
      other.email == email &&
      other.displayName == displayName &&
      other.provider == provider;

  @override
  int get hashCode => Object.hash(uid, email, displayName, provider);
}

/// 로그인·동기화가 실패했을 때. [message] 는 화면에 그대로 보여 줄 한국어 문장이다.
class CloudException implements Exception {
  const CloudException(this.code, this.message);

  final String code;
  final String message;

  @override
  String toString() => 'CloudException($code): $message';
}

/// 클라우드(로그인 + 저장소)에 닿는 통로.
///
/// 웹에서는 Firebase 구현을 쓰고, 그 밖의 환경(테스트·네이티브)에서는
/// 이 통로 자체가 없어서(`null`) 앱은 기기 저장만으로 그대로 동작한다.
abstract class CloudClient {
  /// Firebase 를 처음 여는 준비. 여러 번 불러도 한 번만 준비한다.
  Future<void> initialize();

  /// [initialize] 가 끝나 바로 쓸 수 있는지
  bool get isReady;

  /// 지금 로그인해 있는 사람 (없으면 null)
  CloudUser? get currentUser;

  /// 로그인·로그아웃·새로 열기 때마다 바뀌는 로그인 상태
  Stream<CloudUser?> authStateChanges();

  /// Google 계정으로 로그인 (웹은 팝업 창)
  Future<CloudUser> signInWithGoogle();

  /// 이메일·비밀번호로 로그인
  Future<CloudUser> signInWithEmail(String email, String password);

  /// 이메일·비밀번호로 새 계정 만들기
  Future<CloudUser> signUpWithEmail(String email, String password);

  Future<void> signOut();

  /// 이 계정에 저장된 자료(없으면 null)
  Future<String?> loadData(String uid);

  /// 이 계정에 자료 저장
  Future<void> saveData(String uid, String payload);

  /// 다른 기기에서 저장한 자료가 바뀌면 알려 준다.
  Stream<String?> watchData(String uid);
}
