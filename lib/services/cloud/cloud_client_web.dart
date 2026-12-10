import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';

import 'cloud_api.dart';

/// 웹(태블릿 브라우저)용 Firebase 통로.
///
/// 로그인은 Firebase Authentication(Google · 이메일/비밀번호), 저장은
/// Cloud Firestore 의 `users/{uid}/profile/data` 문서 한 칸을 쓴다.
/// 규칙은 `request.auth.uid == userId` 일 때만 읽고 쓰기를 허용한다.
CloudClient? createPlatformCloudClient() => FirebaseCloudClient();

class FirebaseCloudClient implements CloudClient {
  FirebaseCloudClient();

  /// Firebase 콘솔에서 만든 웹 앱 설정 (공개되어도 되는 값이다 — 접근은 보안 규칙이 막는다)
  static const FirebaseOptions _options = FirebaseOptions(
    apiKey: 'AIzaSyBewT3IVQMuNBfWyd1R5glb5MVfYJt34DE',
    authDomain: 'kids-trace-app.firebaseapp.com',
    projectId: 'kids-trace-app',
    storageBucket: 'kids-trace-app.firebasestorage.app',
    messagingSenderId: '1046781249508',
    appId: '1:1046781249508:web:2d392366ee7e988322a9f1',
  );

  static Future<void>? _initializing;

  FirebaseAuth? _auth;
  FirebaseFirestore? _db;
  bool _ready = false;

  String _path(String uid) => 'users/$uid/profile/data';

  @override
  bool get isReady => _ready;

  @override
  Future<void> initialize() async {
    if (_ready) return;
    try {
      await (_initializing ??= _start());
      _ready = true;
    } on CloudException {
      _initializing = null;
      rethrow;
    } catch (_) {
      _initializing = null;
      throw const CloudException(
        'init-failed',
        '클라우드 연결을 열지 못했어요. 이 기기에만 저장돼요.',
      );
    }
  }

  Future<void> _start() async {
    if (Firebase.apps.isEmpty) {
      await Firebase.initializeApp(options: _options);
    }
    _auth = FirebaseAuth.instance;
    _db = FirebaseFirestore.instance;
  }

  @override
  CloudUser? get currentUser {
    final user = _auth?.currentUser;
    return user == null ? null : _toCloudUser(user);
  }

  @override
  Stream<CloudUser?> authStateChanges() {
    final auth = _auth;
    if (auth == null) return const Stream<CloudUser?>.empty();
    return auth.authStateChanges().map(
          (user) => user == null ? null : _toCloudUser(user),
        );
  }

  @override
  Future<CloudUser> signInWithGoogle() async {
    final auth = _requiredAuth();
    try {
      final provider = GoogleAuthProvider()
        ..setCustomParameters(<String, String>{'prompt': 'select_account'});
      final credential = await auth.signInWithPopup(provider);
      final user = credential.user;
      if (user == null) {
        throw const CloudException('no-user', '로그인 정보를 받지 못했어요.');
      }
      return _toCloudUser(user);
    } on FirebaseAuthException catch (error) {
      throw _authException(error);
    } catch (error) {
      rethrowIfCloud(error);
      throw const CloudException('google-failed', 'Google 로그인을 마치지 못했어요.');
    }
  }

  @override
  Future<CloudUser> signInWithEmail(String email, String password) async {
    final auth = _requiredAuth();
    try {
      final credential = await auth.signInWithEmailAndPassword(
        email: email.trim(),
        password: password,
      );
      final user = credential.user;
      if (user == null) {
        throw const CloudException('no-user', '로그인 정보를 받지 못했어요.');
      }
      return _toCloudUser(user);
    } on FirebaseAuthException catch (error) {
      throw _authException(error);
    } on CloudException {
      rethrow;
    } catch (_) {
      throw const CloudException('email-failed', '로그인하지 못했어요. 잠시 뒤 다시 해 주세요.');
    }
  }

  @override
  Future<CloudUser> signUpWithEmail(String email, String password) async {
    final auth = _requiredAuth();
    try {
      final credential = await auth.createUserWithEmailAndPassword(
        email: email.trim(),
        password: password,
      );
      final user = credential.user;
      if (user == null) {
        throw const CloudException('no-user', '계정을 만들지 못했어요.');
      }
      return _toCloudUser(user);
    } on FirebaseAuthException catch (error) {
      throw _authException(error);
    } on CloudException {
      rethrow;
    } catch (_) {
      throw const CloudException('signup-failed', '계정을 만들지 못했어요. 잠시 뒤 다시 해 주세요.');
    }
  }

  @override
  Future<void> signOut() async {
    await _auth?.signOut();
  }

  @override
  Future<String?> loadData(String uid) async {
    final db = _requiredDb();
    try {
      final snapshot = await db.doc(_path(uid)).get();
      final data = snapshot.data();
      final payload = data?['payload'];
      return payload is String && payload.isNotEmpty ? payload : null;
    } catch (_) {
      throw const CloudException('load-failed', '저장된 진도를 불러오지 못했어요.');
    }
  }

  @override
  Future<void> saveData(String uid, String payload) async {
    final db = _requiredDb();
    try {
      await db.doc(_path(uid)).set(
        <String, dynamic>{
          'payload': payload,
          'schema': 1,
          'updatedAt': FieldValue.serverTimestamp(),
        },
        SetOptions(merge: true),
      );
    } catch (_) {
      throw const CloudException('save-failed', '클라우드에 저장하지 못했어요.');
    }
  }

  @override
  Stream<String?> watchData(String uid) {
    final db = _requiredDb();
    return db.doc(_path(uid)).snapshots().map((snapshot) {
      final payload = snapshot.data()?['payload'];
      return payload is String && payload.isNotEmpty ? payload : null;
    });
  }

  FirebaseAuth _requiredAuth() {
    final auth = _auth;
    if (auth == null) {
      throw const CloudException('not-ready', '클라우드 연결이 아직 준비되지 않았어요.');
    }
    return auth;
  }

  FirebaseFirestore _requiredDb() {
    final db = _db;
    if (db == null) {
      throw const CloudException('not-ready', '클라우드 연결이 아직 준비되지 않았어요.');
    }
    return db;
  }

  CloudUser _toCloudUser(User user) {
    final provider = user.providerData.any((info) => info.providerId == 'google.com')
        ? CloudProvider.google
        : (user.email == null ? CloudProvider.unknown : CloudProvider.password);
    return CloudUser(
      uid: user.uid,
      email: user.email,
      displayName: user.displayName,
      provider: provider,
    );
  }

  /// Firebase 오류 코드를 화면에 그대로 보여 줄 한국어 문장으로 바꾼다.
  CloudException _authException(FirebaseAuthException error) {
    final code = error.code;
    final message = switch (code) {
      'invalid-email' => '이메일 주소를 다시 확인해 주세요.',
      'user-not-found' => '이 이메일로 가입된 계정이 없어요. 회원가입을 해 주세요.',
      'wrong-password' ||
      'invalid-credential' =>
        '이메일 또는 비밀번호가 맞지 않아요.',
      'user-disabled' => '이 계정은 잠겨 있어요. 다른 계정으로 로그인해 주세요.',
      'email-already-in-use' => '이미 가입된 이메일이에요. 로그인해 주세요.',
      'weak-password' => '비밀번호는 6자 이상으로 정해 주세요.',
      'operation-not-allowed' => '이 로그인 방법이 꺼져 있어요.',
      'too-many-requests' => '시도가 너무 많아요. 잠시 뒤 다시 해 주세요.',
      'network-request-failed' => '인터넷 연결을 확인해 주세요.',
      'popup-closed-by-user' ||
      'cancelled-popup-request' =>
        '로그인 창을 닫았어요.',
      'popup-blocked' => '브라우저가 로그인 창을 막았어요. 팝업을 허용해 주세요.',
      'unauthorized-domain' => '이 주소에서는 로그인할 수 없어요.',
      'missing-password' => '비밀번호를 적어 주세요.',
      _ => '로그인하지 못했어요. 잠시 뒤 다시 해 주세요.',
    };
    return CloudException(code, message);
  }
}

void rethrowIfCloud(Object error) {
  if (error is CloudException) throw error;
}
