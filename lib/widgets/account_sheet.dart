import 'package:flutter/material.dart';

import '../models/child_profile.dart';
import '../services/cloud/cloud_api.dart';
import '../services/cloud/sync_controller.dart';
import '../services/progress_manager.dart';
import '../theme/app_theme.dart';
import 'child_avatar.dart';

/// 위쪽 막대의 계정 단추.
///
/// 로그인 전에는 `로그인 · 동기화`, 로그인하면 이름과 `동기화됨` 을 보여 준다.
class AccountChip extends StatelessWidget {
  const AccountChip({
    super.key,
    required this.sync,
    required this.onTap,
    this.compact = false,
  });

  final SyncController sync;
  final VoidCallback onTap;

  /// 좁은 화면에서는 글자 없이 동그라미만
  final bool compact;

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: sync,
      builder: (context, _) {
        final user = sync.user;
        return Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: onTap,
            borderRadius: BorderRadius.circular(22),
            child: Container(
              key: const ValueKey<String>('account-chip'),
              padding: EdgeInsets.fromLTRB(6, 5, compact ? 10 : 12, 5),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(22),
                border: Border.all(
                  color: user == null
                      ? const Color(0xFFDCE6F3)
                      : const Color(0xFFBFE9DF),
                ),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  _ChipAvatar(user: user),
                  if (compact) ...<Widget>[
                    const SizedBox(width: 6),
                    Text(
                      user == null ? '로그인' : sync.shortStatusLabel,
                      style: TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w800,
                        color: user != null && sync.status == SyncStatus.synced
                            ? const Color(0xFF1F9C82)
                            : AppTheme.navy,
                      ),
                    ),
                  ] else ...<Widget>[
                    const SizedBox(width: 8),
                    if (user == null)
                      const Text(
                        '로그인 · 동기화',
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w800,
                          color: AppTheme.navy,
                        ),
                      )
                    else
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: <Widget>[
                          ConstrainedBox(
                            constraints: const BoxConstraints(maxWidth: 96),
                            child: Text(
                              user.label,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 13.5,
                                height: 1.15,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                          Row(
                            mainAxisSize: MainAxisSize.min,
                            children: <Widget>[
                              _StatusDot(status: sync.status),
                              const SizedBox(width: 4),
                              Text(
                                sync.shortStatusLabel,
                                style: TextStyle(
                                  fontSize: 10.5,
                                  height: 1.15,
                                  fontWeight: FontWeight.w700,
                                  color: sync.status == SyncStatus.synced
                                      ? const Color(0xFF1F9C82)
                                      : AppTheme.softNavy,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    const SizedBox(width: 2),
                    const Icon(
                      Icons.expand_more_rounded,
                      size: 20,
                      color: AppTheme.softNavy,
                    ),
                  ],
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

class _ChipAvatar extends StatelessWidget {
  const _ChipAvatar({required this.user});

  final CloudUser? user;

  @override
  Widget build(BuildContext context) {
    final user = this.user;
    if (user == null) {
      return const CircleAvatar(
        radius: 17,
        backgroundColor: Color(0xFFEFF4FB),
        child: Icon(
          Icons.person_outline_rounded,
          size: 20,
          color: AppTheme.softNavy,
        ),
      );
    }
    final label = user.label;
    return CircleAvatar(
      radius: 17,
      backgroundColor: const Color(0xFFDFF3ED),
      child: Text(
        label.isEmpty ? '?' : label.characters.first.toUpperCase(),
        style: const TextStyle(
          fontSize: 15,
          fontWeight: FontWeight.w900,
          color: Color(0xFF1F9C82),
        ),
      ),
    );
  }
}

class _StatusDot extends StatelessWidget {
  const _StatusDot({required this.status});

  final SyncStatus status;

  @override
  Widget build(BuildContext context) {
    final color = switch (status) {
      SyncStatus.synced => const Color(0xFF2BB6A3),
      SyncStatus.syncing || SyncStatus.connecting => AppTheme.sun,
      SyncStatus.failed => AppTheme.coralDeep,
      SyncStatus.localOnly => const Color(0xFFB8C4D6),
    };
    return Container(
      width: 6,
      height: 6,
      decoration: BoxDecoration(color: color, shape: BoxShape.circle),
    );
  }
}

/// 계정·동기화 시트를 연다. (아이 고르기도 이 시트 안에 있다)
Future<void> showAccountSheet(
  BuildContext context, {
  required SyncController sync,
  required ProgressManager progress,
  required ValueChanged<String> onChildSelected,
  required VoidCallback onAddChild,
  required ValueChanged<ChildProfile> onEditChild,
}) {
  return showModalBottomSheet<void>(
    context: context,
    backgroundColor: Colors.white,
    isScrollControlled: true,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(30)),
    ),
    builder: (sheetContext) => AnimatedBuilder(
      // 로그인 상태가 바뀜 때와 아이 사진·이름이 바뀜 때 모두 새로 그린다.
      animation: Listenable.merge(<Listenable>[sync, progress]),
      builder: (context, _) => Padding(
        padding: EdgeInsets.only(
          bottom: MediaQuery.viewInsetsOf(sheetContext).bottom,
        ),
        child: AccountSheet(
          sync: sync,
          progress: progress,
          onChildSelected: (id) {
            Navigator.of(sheetContext).pop();
            onChildSelected(id);
          },
          onAddChild: () {
            Navigator.of(sheetContext).pop();
            onAddChild();
          },
          onEditChild: onEditChild,
          onClose: () => Navigator.of(sheetContext).maybePop(),
        ),
      ),
    ),
  );
}

/// 계정 로그인·동기화·아이 고르기 시트 내용.
class AccountSheet extends StatefulWidget {
  const AccountSheet({
    super.key,
    required this.sync,
    required this.progress,
    required this.onChildSelected,
    required this.onAddChild,
    required this.onEditChild,
    required this.onClose,
  });

  final SyncController sync;
  final ProgressManager progress;
  final ValueChanged<String> onChildSelected;
  final VoidCallback onAddChild;
  final ValueChanged<ChildProfile> onEditChild;
  final VoidCallback onClose;

  @override
  State<AccountSheet> createState() => _AccountSheetState();
}

class _AccountSheetState extends State<AccountSheet> {
  final TextEditingController _email = TextEditingController();
  final TextEditingController _password = TextEditingController();
  bool _signUp = false;
  bool _busy = false;
  bool _obscure = true;
  String? _error;

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  SyncController get _sync => widget.sync;

  Future<void> _run(Future<String?> Function() action) async {
    if (_busy) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    final error = await action();
    if (!mounted) return;
    setState(() {
      _busy = false;
      _error = error;
    });
  }

  Future<void> _submitEmail() async {
    final email = _email.text;
    final password = _password.text;
    await _run(
      () => _signUp
          ? _sync.signUpWithEmail(email, password)
          : _sync.signInWithEmail(email, password),
    );
    if (!mounted) return;
    if (_error == null && _sync.isSignedIn) {
      _password.clear();
    }
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 560),
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 10, 20, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Center(
                child: Container(
                  width: 42,
                  height: 4,
                  decoration: BoxDecoration(
                    color: const Color(0xFFE3E9F2),
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 14),
              Row(
                children: <Widget>[
                  const Icon(
                    Icons.cloud_sync_rounded,
                    color: AppTheme.teal,
                    size: 26,
                  ),
                  const SizedBox(width: 8),
                  const Expanded(
                    child: Text(
                      '계정 · 동기화',
                      style: TextStyle(fontSize: 22, fontWeight: FontWeight.w900),
                    ),
                  ),
                  IconButton(
                    onPressed: widget.onClose,
                    tooltip: '닫기',
                    icon: const Icon(Icons.close_rounded),
                  ),
                ],
              ),
              if (_sync.isSignedIn)
                _SignedInCard(
                  sync: _sync,
                  busy: _busy,
                  onSignOut: () => _run(() async {
                    await _sync.signOut();
                    return null;
                  }),
                  onSyncNow: () => _run(() async {
                    await _sync.syncNow();
                    return _sync.message;
                  }),
                )
              else
                _SignInForm(
                  sync: _sync,
                  email: _email,
                  password: _password,
                  signUp: _signUp,
                  busy: _busy,
                  obscure: _obscure,
                  error: _error,
                  onToggleObscure: () =>
                      setState(() => _obscure = !_obscure),
                  onToggleMode: () => setState(() {
                    _signUp = !_signUp;
                    _error = null;
                  }),
                  onGoogle: () => _run(_sync.signInWithGoogle),
                  onSubmit: _submitEmail,
                ),
              const SizedBox(height: 18),
              const Divider(height: 1),
              const SizedBox(height: 14),
              const Text(
                '아이 고르기',
                style: TextStyle(fontSize: 17, fontWeight: FontWeight.w900),
              ),
              const SizedBox(height: 4),
              Text(
                '아이마다 별과 진도가 따로 쌓여요. 연필 단추로 사진·이름을 바꿀 수 있어요.',
                style: TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w600,
                  color: AppTheme.softNavy.withValues(alpha: 0.95),
                ),
              ),
              const SizedBox(height: 10),
              for (final child in widget.progress.children)
                _AccountChildRow(
                  child: child,
                  selected: child.id == widget.progress.activeChildId,
                  stars: widget.progress.totalStars(childId: child.id),
                  onTap: () => widget.onChildSelected(child.id),
                  onEdit: () => widget.onEditChild(child),
                ),
              const SizedBox(height: 6),
              SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(
                  onPressed: widget.onAddChild,
                  style: OutlinedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 13),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                  ),
                  icon: const Icon(Icons.person_add_alt_1_rounded),
                  label: const Text(
                    '아이 추가',
                    style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800),
                  ),
                ),
              ),
              const SizedBox(height: 10),
              Text(
                '로그인하지 않아도 앱은 그대로 쓸 수 있어요. '
                '로그인하면 별·진도·내 단어가 계정에 저장돼 다른 기기에서도 이어서 해요.',
                style: TextStyle(
                  fontSize: 12,
                  height: 1.4,
                  fontWeight: FontWeight.w600,
                  color: AppTheme.softNavy.withValues(alpha: 0.9),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// 로그인 전에 보이는 Google + 이메일 로그인 폼.
class _SignInForm extends StatelessWidget {
  const _SignInForm({
    required this.sync,
    required this.email,
    required this.password,
    required this.signUp,
    required this.busy,
    required this.obscure,
    required this.error,
    required this.onToggleObscure,
    required this.onToggleMode,
    required this.onGoogle,
    required this.onSubmit,
  });

  final SyncController sync;
  final TextEditingController email;
  final TextEditingController password;
  final bool signUp;
  final bool busy;
  final bool obscure;
  final String? error;
  final VoidCallback onToggleObscure;
  final VoidCallback onToggleMode;
  final VoidCallback onGoogle;
  final VoidCallback onSubmit;

  @override
  Widget build(BuildContext context) {
    final available = sync.isCloudAvailable;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        const SizedBox(height: 4),
        if (!available)
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            decoration: BoxDecoration(
              color: const Color(0xFFFFF3D6),
              borderRadius: BorderRadius.circular(14),
            ),
            child: const Text(
              '이 환경에서는 로그인을 쓸 수 없어요. '
              '브라우저에서 https://zzkissme.github.io/kids-trace-app/ 로 열어 주세요. '
              '지금은 이 기기에만 저장돼요.',
              style: TextStyle(
                fontSize: 12.5,
                height: 1.4,
                fontWeight: FontWeight.w700,
                color: Color(0xFF7A4A12),
              ),
            ),
          ),
        if (available) ...<Widget>[
          SizedBox(
            width: double.infinity,
            child: OutlinedButton(
              key: const ValueKey<String>('account-google'),
              onPressed: busy ? null : onGoogle,
              style: OutlinedButton.styleFrom(
                padding: const EdgeInsets.symmetric(vertical: 14),
                backgroundColor: Colors.white,
                side: const BorderSide(color: Color(0xFFE0E6F0)),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: <Widget>[
                  _GoogleMark(busy: busy),
                  const SizedBox(width: 10),
                  const Text(
                    'Google 계정으로 계속',
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w800,
                      color: AppTheme.navy,
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 14),
          Row(
            children: <Widget>[
              const Expanded(child: Divider()),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 10),
                child: Text(
                  '또는 이메일로',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: AppTheme.softNavy.withValues(alpha: 0.9),
                  ),
                ),
              ),
              const Expanded(child: Divider()),
            ],
          ),
          const SizedBox(height: 12),
          Center(
            child: Container(
              padding: const EdgeInsets.all(3),
              decoration: BoxDecoration(
                color: const Color(0xFFF2F5FA),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  _ModeTab(
                    label: '로그인',
                    selected: !signUp,
                    onTap: signUp ? onToggleMode : null,
                  ),
                  _ModeTab(
                    label: '회원가입',
                    selected: signUp,
                    onTap: signUp ? null : onToggleMode,
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            key: const ValueKey<String>('account-email'),
            controller: email,
            enabled: !busy,
            keyboardType: TextInputType.emailAddress,
            autocorrect: false,
            decoration: _fieldDecoration('이메일', 'name@example.com'),
          ),
          const SizedBox(height: 10),
          TextField(
            key: const ValueKey<String>('account-password'),
            controller: password,
            enabled: !busy,
            obscureText: obscure,
            onSubmitted: (_) => onSubmit(),
            decoration: _fieldDecoration(
              '비밀번호',
              signUp ? '6자 이상' : '비밀번호',
            ).copyWith(
              suffixIcon: IconButton(
                onPressed: onToggleObscure,
                tooltip: obscure ? '비밀번호 보기' : '비밀번호 가리기',
                icon: Icon(
                  obscure
                      ? Icons.visibility_off_rounded
                      : Icons.visibility_rounded,
                  size: 20,
                  color: AppTheme.softNavy,
                ),
              ),
            ),
          ),
          if (error != null) ...<Widget>[
            const SizedBox(height: 10),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              decoration: BoxDecoration(
                color: const Color(0xFFFFEFEA),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: const Color(0xFFFFCDBE)),
              ),
              child: Text(
                error!,
                key: const ValueKey<String>('account-error'),
                style: const TextStyle(
                  fontSize: 12.5,
                  height: 1.35,
                  fontWeight: FontWeight.w700,
                  color: Color(0xFFB3401C),
                ),
              ),
            ),
          ],
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            child: FilledButton(
              key: const ValueKey<String>('account-submit'),
              onPressed: busy ? null : onSubmit,
              style: FilledButton.styleFrom(
                backgroundColor: AppTheme.coral,
                padding: const EdgeInsets.symmetric(vertical: 14),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
              ),
              child: busy
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(
                        strokeWidth: 2.4,
                        color: Colors.white,
                      ),
                    )
                  : Text(
                      signUp ? '회원가입하고 동기화 시작' : '로그인하고 동기화하기',
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
            ),
          ),
          const SizedBox(height: 8),
        ],
        const SizedBox(height: 10),
        Row(
          children: <Widget>[
            Icon(
              sync.status == SyncStatus.synced
                  ? Icons.cloud_done_rounded
                  : Icons.phone_iphone_rounded,
              size: 15,
              color: AppTheme.softNavy,
            ),
            const SizedBox(width: 5),
            Text(
              sync.statusLabel,
              key: const ValueKey<String>('account-status'),
              style: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: AppTheme.softNavy,
              ),
            ),
          ],
        ),
      ],
    );
  }

  static InputDecoration _fieldDecoration(String label, String hint) {
    return InputDecoration(
      labelText: label,
      hintText: hint,
      filled: true,
      fillColor: const Color(0xFFF7F9FC),
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: Color(0xFFE3E9F2)),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: Color(0xFFE3E9F2)),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: AppTheme.coral, width: 2),
      ),
    );
  }
}

class _ModeTab extends StatelessWidget {
  const _ModeTab({required this.label, required this.selected, this.onTap});

  final String label;
  final bool selected;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 8),
        decoration: BoxDecoration(
          color: selected ? Colors.white : Colors.transparent,
          borderRadius: BorderRadius.circular(9),
          boxShadow: selected
              ? const <BoxShadow>[
                  BoxShadow(
                    color: Color(0x14000000),
                    blurRadius: 6,
                    offset: Offset(0, 2),
                  ),
                ]
              : null,
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w800,
            color: selected ? AppTheme.navy : AppTheme.softNavy,
          ),
        ),
      ),
    );
  }
}

/// Google 로그인 단추 앞의 작은 표시 (G 한 글자).
class _GoogleMark extends StatelessWidget {
  const _GoogleMark({required this.busy});

  final bool busy;

  @override
  Widget build(BuildContext context) {
    if (busy) {
      return const SizedBox(
        width: 18,
        height: 18,
        child: CircularProgressIndicator(strokeWidth: 2.2),
      );
    }
    return Container(
      width: 22,
      height: 22,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: const Color(0xFF4285F4),
        borderRadius: BorderRadius.circular(6),
      ),
      child: const Text(
        'G',
        style: TextStyle(
          fontSize: 14,
          height: 1,
          fontWeight: FontWeight.w900,
          color: Colors.white,
        ),
      ),
    );
  }
}

/// 로그인한 뒤의 계정 카드 — 이름, 이메일, 저장 상태, 로그아웃.
class _SignedInCard extends StatelessWidget {
  const _SignedInCard({
    required this.sync,
    required this.busy,
    required this.onSignOut,
    required this.onSyncNow,
  });

  final SyncController sync;
  final bool busy;
  final VoidCallback onSignOut;
  final VoidCallback onSyncNow;

  @override
  Widget build(BuildContext context) {
    final user = sync.user!;
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(top: 4),
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
      decoration: BoxDecoration(
        color: const Color(0xFFF3FBF8),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0xFFCDEDE4)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              CircleAvatar(
                radius: 22,
                backgroundColor: const Color(0xFFDFF3ED),
                child: Text(
                  user.label.isEmpty
                      ? '?'
                      : user.label.characters.first.toUpperCase(),
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w900,
                    color: Color(0xFF1F9C82),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    Text(
                      user.label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    if ((user.email ?? '').isNotEmpty)
                      Text(
                        user.email!,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w600,
                          color: AppTheme.softNavy,
                        ),
                      ),
                    Text(
                      user.provider.label,
                      style: const TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w700,
                        color: AppTheme.softNavy,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: <Widget>[
              Icon(
                sync.status == SyncStatus.synced
                    ? Icons.cloud_done_rounded
                    : (sync.isBusy
                        ? Icons.cloud_sync_rounded
                        : Icons.cloud_off_rounded),
                size: 17,
                color: sync.status == SyncStatus.synced
                    ? const Color(0xFF1F9C82)
                    : AppTheme.softNavy,
              ),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  '${sync.statusLabel} · ${_lastSyncedText(sync.lastSyncedAt)}',
                  style: const TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                    color: AppTheme.softNavy,
                  ),
                ),
              ),
            ],
          ),
          if (sync.message != null) ...<Widget>[
            const SizedBox(height: 8),
            Text(
              sync.message!,
              style: const TextStyle(
                fontSize: 12,
                height: 1.35,
                fontWeight: FontWeight.w700,
                color: Color(0xFFB3401C),
              ),
            ),
          ],
          const SizedBox(height: 12),
          Row(
            children: <Widget>[
              Expanded(
                child: OutlinedButton.icon(
                  key: const ValueKey<String>('account-sync-now'),
                  onPressed: busy || sync.isBusy ? null : onSyncNow,
                  style: OutlinedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 11),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  icon: const Icon(Icons.sync_rounded, size: 18),
                  label: const Text(
                    '지금 동기화',
                    style: TextStyle(fontSize: 13, fontWeight: FontWeight.w800),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: TextButton.icon(
                  key: const ValueKey<String>('account-signout'),
                  onPressed: busy ? null : onSignOut,
                  style: TextButton.styleFrom(
                    foregroundColor: AppTheme.softNavy,
                    padding: const EdgeInsets.symmetric(vertical: 11),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  icon: const Icon(Icons.logout_rounded, size: 18),
                  label: const Text(
                    '로그아웃',
                    style: TextStyle(fontSize: 13, fontWeight: FontWeight.w800),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            '로그아웃해도 이 기기에 있는 진도는 그대로 남아요.',
            style: TextStyle(
              fontSize: 11.5,
              fontWeight: FontWeight.w600,
              color: AppTheme.softNavy.withValues(alpha: 0.9),
            ),
          ),
        ],
      ),
    );
  }

  static String _lastSyncedText(DateTime? time) {
    if (time == null) return '아직 주고받지 않음';
    final gap = DateTime.now().difference(time);
    if (gap.inSeconds < 60) return '방금';
    if (gap.inMinutes < 60) return '${gap.inMinutes}분 전';
    if (gap.inHours < 24) return '${gap.inHours}시간 전';
    return '${gap.inDays}일 전';
  }
}

class _AccountChildRow extends StatelessWidget {
  const _AccountChildRow({
    required this.child,
    required this.selected,
    required this.stars,
    required this.onTap,
    required this.onEdit,
  });

  final ChildProfile child;
  final bool selected;
  final int stars;
  final VoidCallback onTap;
  final VoidCallback onEdit;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Material(
        color: selected
            ? AppTheme.coral.withValues(alpha: 0.12)
            : const Color(0xFFF7F9FC),
        borderRadius: BorderRadius.circular(16),
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: onTap,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: selected ? AppTheme.coral : const Color(0xFFEDF1F7),
                width: selected ? 2 : 1,
              ),
            ),
            child: Row(
              children: <Widget>[
                ChildAvatar(
                  child: child,
                  radius: 18,
                  photoKey: ValueKey<String>('account-child-photo-${child.id}'),
                  borderColor: const Color(0xFFFFE0B2),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    child.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 15.5,
                      fontWeight: FontWeight.w800,
                      color: selected ? AppTheme.coralDeep : AppTheme.navy,
                    ),
                  ),
                ),
                IconButton(
                  key: ValueKey<String>('account-child-edit-${child.id}'),
                  onPressed: onEdit,
                  tooltip: '사진 · 이름 바꾸기',
                  visualDensity: VisualDensity.compact,
                  icon: const Icon(
                    Icons.edit_rounded,
                    size: 19,
                    color: AppTheme.softNavy,
                  ),
                ),
                const Icon(
                  Icons.star_rounded,
                  size: 18,
                  color: AppTheme.sun,
                ),
                const SizedBox(width: 3),
                Text(
                  '$stars',
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                if (selected) ...<Widget>[
                  const SizedBox(width: 6),
                  const Icon(
                    Icons.check_circle_rounded,
                    size: 18,
                    color: AppTheme.coral,
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
