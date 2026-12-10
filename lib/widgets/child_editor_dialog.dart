import 'package:flutter/material.dart';

import '../models/child_profile.dart';
import '../services/photo/child_photo_picker.dart';
import '../theme/app_theme.dart';
import 'child_avatar.dart';

/// 아이 추가·편집 창에서 정한 값.
class ChildEditorResult {
  const ChildEditorResult({
    required this.name,
    required this.avatar,
    required this.avatarDataUrl,
  });

  final String name;
  final String avatar;
  final String? avatarDataUrl;
}

/// 아이 추가·편집 창을 연다. [child] 를 주면 그 아이의 이름·사진을 바꾸는 창이 된다.
///
/// [pickPhoto] 는 테스트에서 사진 고르기를 흉내 낼 때 넣는다.
/// 넣지 않으면 지금 환경의 사진 고르기(웹: 파일 창)를 쓴다.
Future<ChildEditorResult?> showChildEditorDialog(
  BuildContext context, {
  ChildProfile? child,
  Future<ChildPhotoPick> Function()? pickPhoto,
}) {
  return showDialog<ChildEditorResult>(
    context: context,
    builder: (context) => ChildEditorDialog(
      child: child,
      pickPhoto: pickPhoto ?? pickChildPhoto,
    ),
  );
}

/// 아이 추가·편집 창.
///
/// 위쪽 동그라미에 사진(없으면 이모지)을 보여 주고, [사진 고르기]로 사진을 넣거나
/// [사진 지우기]로 지운다. 사진을 넣지 않으면 기본 이모지 아바타를 그대로 쓴다.
class ChildEditorDialog extends StatefulWidget {
  const ChildEditorDialog({
    super.key,
    this.child,
    required this.pickPhoto,
  });

  final ChildProfile? child;
  final Future<ChildPhotoPick> Function() pickPhoto;

  @override
  State<ChildEditorDialog> createState() => _ChildEditorDialogState();
}

class _ChildEditorDialogState extends State<ChildEditorDialog> {
  static const List<String> _emojis = <String>[
    '🐻',
    '🐰',
    '🐱',
    '🦊',
    '🐼',
    '🐤',
  ];

  late final TextEditingController _name =
      TextEditingController(text: widget.child?.name ?? '');
  late String _avatar = widget.child?.avatar ?? '🐰';
  late String? _photo = widget.child?.avatarDataUrl;

  bool _busy = false;
  String? _error;
  String? _notice;

  bool get _editing => widget.child != null;

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  Future<void> _pickPhoto() async {
    if (_busy) return;
    setState(() {
      _busy = true;
      _notice = null;
    });
    ChildPhotoPick result;
    try {
      result = await widget.pickPhoto();
    } catch (_) {
      result = const ChildPhotoPick.failed();
    }
    if (!mounted) return;
    setState(() {
      _busy = false;
      if (result.isPicked) {
        _photo = result.dataUrl;
      } else {
        _notice = result.problem;
      }
    });
  }

  void _clearPhoto() {
    if (_busy) return;
    setState(() {
      _photo = null;
      _notice = null;
    });
  }

  void _chooseEmoji(String emoji) {
    if (_busy) return;
    setState(() {
      _avatar = emoji;
      _photo = null;
      _notice = null;
    });
  }

  void _submit() {
    final name = _name.text.trim();
    if (name.isEmpty) {
      setState(() => _error = '아이 이름을 적어 주세요');
      return;
    }
    Navigator.of(context).pop(
      ChildEditorResult(name: name, avatar: _avatar, avatarDataUrl: _photo),
    );
  }

  @override
  Widget build(BuildContext context) {
    final preview = ChildProfile(
      id: 'child_preview',
      name: _name.text,
      avatar: _avatar,
      avatarDataUrl: _photo,
      createdAt: DateTime.now(),
    );

    return AlertDialog(
      title: Text(
        _editing ? '아이 사진 · 이름 바꾸기' : '아이 추가',
        style: const TextStyle(fontWeight: FontWeight.w900),
      ),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Center(
              child: Stack(
                clipBehavior: Clip.none,
                children: <Widget>[
                  GestureDetector(
                    key: const ValueKey<String>('child-photo-avatar'),
                    onTap: _pickPhoto,
                    child: ChildAvatar(
                      child: preview,
                      radius: 44,
                      photoKey: const ValueKey<String>('child-photo-preview'),
                      borderColor: const Color(0xFFFFE0B2),
                    ),
                  ),
                  Positioned(
                    right: -2,
                    bottom: -2,
                    child: GestureDetector(
                      key: const ValueKey<String>('child-photo-badge'),
                      onTap: _pickPhoto,
                      child: const ChildPhotoBadge(size: 30),
                    ),
                  ),
                  if (_busy)
                    const Positioned.fill(
                      child: IgnorePointer(
                        child: ColoredBox(
                          color: Color(0x66FFFFFF),
                          child: Center(
                            child: SizedBox(
                              width: 26,
                              height: 26,
                              child: CircularProgressIndicator(strokeWidth: 2.6),
                            ),
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 6,
              runSpacing: 4,
              alignment: WrapAlignment.center,
              children: <Widget>[
                OutlinedButton.icon(
                  key: const ValueKey<String>('child-photo-pick'),
                  onPressed: _busy ? null : _pickPhoto,
                  style: OutlinedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 8,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  icon: const Icon(Icons.add_a_photo_rounded, size: 18),
                  label: Text(
                    _photo == null ? '사진 고르기' : '사진 바꾸기',
                    style: const TextStyle(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
                if (_photo != null)
                  TextButton.icon(
                    key: const ValueKey<String>('child-photo-clear'),
                    onPressed: _busy ? null : _clearPhoto,
                    style: TextButton.styleFrom(
                      foregroundColor: AppTheme.softNavy,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 8,
                      ),
                    ),
                    icon: const Icon(Icons.delete_outline_rounded, size: 18),
                    label: const Text(
                      '사진 지우기',
                      style: TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
              ],
            ),
            if (_notice != null) ...<Widget>[
              const SizedBox(height: 8),
              Text(
                _notice!,
                key: const ValueKey<String>('child-photo-notice'),
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 12.5,
                  height: 1.35,
                  fontWeight: FontWeight.w700,
                  color: Color(0xFFB3401C),
                ),
              ),
            ],
            const SizedBox(height: 14),
            TextField(
              key: const ValueKey<String>('child-name'),
              controller: _name,
              autofocus: !_editing,
              enabled: !_busy,
              maxLength: 12,
              textInputAction: TextInputAction.done,
              onSubmitted: (_) => _submit(),
              decoration: InputDecoration(
                labelText: '아이 이름',
                hintText: '예: 지우',
                counterText: '',
                errorText: _error,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
            ),
            const SizedBox(height: 12),
            Text(
              _photo == null ? '사진이 없으면 이 그림으로 보여 줘요' : '사진을 지우면 이 그림으로 돌아가요',
              style: const TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w700,
                color: AppTheme.softNavy,
              ),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 10,
              runSpacing: 8,
              children: _emojis
                  .map(
                    (emoji) => GestureDetector(
                      key: ValueKey<String>('child-emoji-$emoji'),
                      onTap: () => _chooseEmoji(emoji),
                      child: Container(
                        padding: const EdgeInsets.all(7),
                        decoration: BoxDecoration(
                          color: _photo == null && _avatar == emoji
                              ? AppTheme.coral.withValues(alpha: 0.18)
                              : Colors.transparent,
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: _photo == null && _avatar == emoji
                                ? AppTheme.coral
                                : const Color(0xFFE3E8F0),
                          ),
                        ),
                        child: Text(
                          emoji,
                          style: const TextStyle(fontSize: 22),
                        ),
                      ),
                    ),
                  )
                  .toList(),
            ),
            const SizedBox(height: 10),
            Text(
              _editing
                  ? '이름과 사진만 바뀌고, 이 아이의 별·진도는 그대로 남아요.'
                  : '사진은 160×160으로 작게 줄여 이 기기와 계정에 함께 저장돼요.',
              style: TextStyle(
                fontSize: 11.5,
                height: 1.4,
                fontWeight: FontWeight.w600,
                color: AppTheme.softNavy.withValues(alpha: 0.95),
              ),
            ),
          ],
        ),
      ),
      actions: <Widget>[
        TextButton(
          key: const ValueKey<String>('child-cancel'),
          onPressed: _busy ? null : () => Navigator.of(context).pop(),
          child: const Text('취소'),
        ),
        FilledButton(
          key: const ValueKey<String>('child-save'),
          onPressed: _busy ? null : _submit,
          style: FilledButton.styleFrom(backgroundColor: AppTheme.coral),
          child: Text(_editing ? '저장' : '추가'),
        ),
      ],
    );
  }
}
