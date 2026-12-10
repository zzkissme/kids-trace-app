import 'dart:async';

import 'package:flutter/foundation.dart';

import '../custom_words.dart';
import '../progress_manager.dart';
import 'cloud_api.dart';
import 'sync_payload.dart';

/// 지금 자료가 어디에 저장되고 있는지.
enum SyncStatus {
  /// 이 기기에만 저장 중 (로그인 전이거나 클라우드를 쓸 수 없음)
  localOnly,

  /// 클라우드 연결을 여는 중
  connecting,

  /// 계정과 주고받는 중
  syncing,

  /// 계정에 저장된 것과 같음
  synced,

  /// 클라우드와 주고받지 못함 (기기에는 저장됨)
  failed,
}

/// 로그인과 동기화를 맡는 한 곳.
///
/// 화면은 이 객체만 보면 된다. 로그인·로그아웃·자료 합치기·올리기는 모두 여기서 일어나고,
/// 진도([ProgressManager])와 내 단어([CustomWordManager])는 기기 저장을 그대로 유지한다.
class SyncController extends ChangeNotifier {
  SyncController({
    required ProgressManager progress,
    required CustomWordManager words,
    CloudClient? client,
  }) : this._(progress, words, client);

  SyncController._(this._progress, this._words, this._client);

  /// 계정에 올리는 사이 잠깐 기다리는 시간 (연속된 획 기록을 한 번에 올린다)
  static const Duration uploadDelay = Duration(milliseconds: 900);

  final ProgressManager _progress;
  final CustomWordManager _words;
  final CloudClient? _client;

  StreamSubscription<CloudUser?>? _authSub;
  StreamSubscription<String?>? _dataSub;
  Timer? _uploadTimer;

  CloudUser? _user;
  SyncStatus _status = SyncStatus.localOnly;
  String? _message;
  DateTime? _lastSyncedAt;
  String? _lastPayload;
  bool _started = false;
  bool _busy = false;
  bool _applyingRemote = false;
  bool _disposed = false;

  /// 이 환경에서 클라우드를 쓸 수 있는지 (웹에서만 true)
  bool get isCloudAvailable => _client != null;

  CloudUser? get user => _user;

  bool get isSignedIn => _user != null;

  SyncStatus get status => _status;

  /// 마지막 실패 이유 (사람이 읽을 문장)
  String? get message => _message;

  DateTime? get lastSyncedAt => _lastSyncedAt;

  bool get isBusy =>
      _status == SyncStatus.syncing || _status == SyncStatus.connecting;

  /// 화면 어디에나 한 줄로 붙일 수 있는 상태 문장
  String get statusLabel => switch (_status) {
        SyncStatus.synced => '클라우드 동기화됨',
        SyncStatus.syncing => '동기화 중…',
        SyncStatus.connecting => '클라우드 확인 중…',
        SyncStatus.failed => '동기화하지 못했어요',
        SyncStatus.localOnly => '이 기기에만 저장 중',
      };

  /// 위쪽 막대의 작은 칩에 쓰는 짧은 문장
  String get shortStatusLabel => switch (_status) {
        SyncStatus.synced => '동기화됨',
        SyncStatus.syncing => '동기화 중',
        SyncStatus.connecting => '확인 중',
        SyncStatus.failed => '기기에 저장',
        SyncStatus.localOnly => '기기에 저장',
      };

  /// 클라우드를 열고 로그인 상태를 지켜본다. 한 번만 하면 된다.
  Future<void> start() async {
    if (_started) return;
    _started = true;
    final client = _client;
    if (client == null) {
      _setStatus(SyncStatus.localOnly);
      return;
    }
    _setStatus(SyncStatus.connecting);
    try {
      await client.initialize();
      _progress.addListener(_onLocalChanged);
      _words.addListener(_onLocalChanged);
      _authSub = client.authStateChanges().listen(
        _onAuthChanged,
        onError: (Object error) {
          _fail(error, '로그인 상태를 확인하지 못했어요.');
        },
      );
      final current = client.currentUser;
      if (current != null) {
        await _onSignedIn(current);
      } else if (_status == SyncStatus.connecting) {
        _setStatus(SyncStatus.localOnly);
      }
    } on CloudException catch (error) {
      _fail(error, error.message);
    } catch (_) {
      _fail(null, '클라우드 연결을 열지 못했어요. 이 기기에만 저장돼요.');
    }
  }

  /// Google 계정으로 로그인. 실패하면 화면에 보여 줄 문장을 돌려준다.
  Future<String?> signInWithGoogle() => _runSignIn(
        () => _client!.signInWithGoogle(),
      );

  /// 이메일·비밀번호로 로그인
  Future<String?> signInWithEmail(String email, String password) {
    final invalid = _validate(email, password, signUp: false);
    if (invalid != null) return Future<String?>.value(invalid);
    return _runSignIn(
      () => _client!.signInWithEmail(email.trim(), password),
    );
  }

  /// 이메일·비밀번호로 새 계정 만들기
  Future<String?> signUpWithEmail(String email, String password) {
    final invalid = _validate(email, password, signUp: true);
    if (invalid != null) return Future<String?>.value(invalid);
    return _runSignIn(
      () => _client!.signUpWithEmail(email.trim(), password),
    );
  }

  /// 로그아웃 — 이 기기에 있는 진도·내 단어는 그대로 남는다.
  Future<void> signOut() async {
    _uploadTimer?.cancel();
    // 구독 정리는 기다리지 않는다 (브로드캐스트 스트림의 cancel 은 늦게 끝날 수 있다).
    _cancelDataWatch();
    _user = null;
    _lastPayload = null;
    _message = null;
    _setStatus(SyncStatus.localOnly);
    try {
      await _client?.signOut();
    } catch (_) {
      // 로그아웃 실패는 화면 상태만 되돌린다.
    }
  }

  /// 다른 기기 변경을 지켜보던 구독을 정리한다.
  void _cancelDataWatch() {
    final sub = _dataSub;
    _dataSub = null;
    if (sub == null) return;
    unawaited(sub.cancel().catchError((Object _) {}));
  }

  /// 지금 바로 계정에 올린다 (바뀐 것이 없으면 아무 일도 하지 않는다).
  Future<void> syncNow() async {
    if (!isSignedIn || _client == null) return;
    _uploadTimer?.cancel();
    await _upload();
  }

  /// 화면을 닫을 때 정리
  @override
  void dispose() {
    _disposed = true;
    _uploadTimer?.cancel();
    _authSub?.cancel();
    _cancelDataWatch();
    if (_started && _client != null) {
      _progress.removeListener(_onLocalChanged);
      _words.removeListener(_onLocalChanged);
    }
    super.dispose();
  }

  // ------------------------------------------------------------- 로그인 처리

  Future<String?> _runSignIn(Future<CloudUser> Function() run) async {
    final client = _client;
    if (client == null) return '이 브라우저에서는 로그인을 쓸 수 없어요';
    try {
      if (!client.isReady) await client.initialize();
      final user = await run();
      _user = user;
      _notify();
      await _onSignedIn(user);
      return null;
    } on CloudException catch (error) {
      _message = error.message;
      _notify();
      return error.message;
    } catch (_) {
      const message = '로그인하지 못했어요. 잠시 뒤 다시 해 주세요';
      _message = message;
      _notify();
      return message;
    }
  }

  String? _validate(String email, String password, {required bool signUp}) {
    final mail = email.trim();
    if (mail.isEmpty) return '이메일을 적어 주세요';
    final looksLikeEmail =
        RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(mail);
    if (!looksLikeEmail) return '이메일 주소를 다시 확인해 주세요';
    if (password.isEmpty) return '비밀번호를 적어 주세요';
    if (signUp && password.length < 6) return '비밀번호는 6자 이상으로 정해 주세요';
    return null;
  }

  void _onAuthChanged(CloudUser? user) {
    final previous = _user;
    _user = user;
    _notify();
    if (user == null) {
      _uploadTimer?.cancel();
      _cancelDataWatch();
      _lastPayload = null;
      if (_status != SyncStatus.failed) _setStatus(SyncStatus.localOnly);
      return;
    }
    if (previous?.uid != user.uid || _status != SyncStatus.synced) {
      unawaited(_onSignedIn(user));
    }
  }

  /// 로그인한 계정의 자료를 내려받아 기기 자료와 합치고, 합친 결과를 올린다.
  Future<void> _onSignedIn(CloudUser user) async {
    final client = _client;
    if (client == null || _busy || _disposed) return;
    _busy = true;
    _setStatus(SyncStatus.syncing);
    try {
      final remote = await client.loadData(user.uid);
      await _applyRemote(remote);
      final merged = _currentPayload();
      await client.saveData(user.uid, merged);
      _lastPayload = merged;
      _lastSyncedAt = DateTime.now();
      _message = null;
      _cancelDataWatch();
      _dataSub = client.watchData(user.uid).listen(
        _onRemotePayload,
        onError: (Object error) {
          _fail(error, '다른 기기의 변경을 받지 못했어요.');
        },
      );
      _setStatus(SyncStatus.synced);
    } on CloudException catch (error) {
      _fail(error, error.message);
    } catch (_) {
      _fail(null, '계정의 진도를 불러오지 못했어요.');
    } finally {
      _busy = false;
    }
  }

  // ------------------------------------------------------------- 자료 주고받기

  String _currentPayload() => SyncPayload(
        progress: _progress.toSyncJson(),
        words: _words.words,
      ).encode();

  /// 클라우드 문자열을 기기 자료와 합친다.
  Future<void> _applyRemote(String? raw) async {
    final remote = SyncPayload.decode(raw);
    if (remote == null) return;
    _applyingRemote = true;
    try {
      await _progress.applySyncJson(remote.progress);
      await _words.applyRemoteWords(remote.words);
    } finally {
      _applyingRemote = false;
    }
  }

  void _onLocalChanged() {
    if (_applyingRemote || !isSignedIn || _busy || _disposed) return;
    _uploadTimer?.cancel();
    _uploadTimer = Timer(uploadDelay, () {
      unawaited(_upload());
    });
  }

  Future<void> _upload() async {
    final client = _client;
    final user = _user;
    if (client == null || user == null || _busy || _disposed) return;
    final payload = _currentPayload();
    if (payload == _lastPayload) return;
    _busy = true;
    _setStatus(SyncStatus.syncing);
    try {
      await client.saveData(user.uid, payload);
      _lastPayload = payload;
      _lastSyncedAt = DateTime.now();
      _message = null;
      _setStatus(SyncStatus.synced);
    } on CloudException catch (error) {
      _fail(error, error.message);
    } catch (_) {
      _fail(null, '클라우드에 저장하지 못했어요. 이 기기에는 저장돼 있어요.');
    } finally {
      _busy = false;
    }
  }

  void _onRemotePayload(String? raw) {
    if (!isSignedIn || _busy || _disposed) return;
    if (raw == null || raw == _lastPayload) return;
    unawaited(_pullRemote(raw));
  }

  /// 다른 기기에서 저장한 자료를 받아 합치고, 합친 결과가 다르면 다시 올린다.
  Future<void> _pullRemote(String raw) async {
    final client = _client;
    final user = _user;
    if (client == null || user == null || _busy) return;
    _busy = true;
    try {
      await _applyRemote(raw);
      final merged = _currentPayload();
      if (merged != raw) {
        await client.saveData(user.uid, merged);
      }
      _lastPayload = merged;
      _lastSyncedAt = DateTime.now();
      _message = null;
      _setStatus(SyncStatus.synced);
    } on CloudException catch (error) {
      _fail(error, error.message);
    } catch (_) {
      _fail(null, '다른 기기의 진도를 합치지 못했어요.');
    } finally {
      _busy = false;
    }
  }

  // ------------------------------------------------------------- 상태 바꾸기

  void _setStatus(SyncStatus status) {
    if (_status == status) {
      _notify();
      return;
    }
    _status = status;
    _notify();
  }

  void _fail(Object? error, String fallback) {
    _message = error is CloudException ? error.message : fallback;
    _status = SyncStatus.failed;
    _notify();
  }

  void _notify() {
    if (_disposed) return;
    notifyListeners();
  }
}
