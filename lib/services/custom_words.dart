import 'dart:convert';

import 'package:flutter/foundation.dart';

import '../data/practice_input.dart';
import 'progress_store.dart';

/// 부모가 저장해 둔 내 단어 하나 (예: 지우, 할머니, 사랑해, ABC).
@immutable
class CustomWord {
  const CustomWord({required this.text, required this.createdAt});

  /// 저장한 글자 (한글·영어·숫자, 최대 12글자)
  final String text;

  final DateTime createdAt;

  /// 같은 단어인지 알아보는 열쇠 (공백·대소문자 무시)
  String get key => text.replaceAll(' ', '').toLowerCase();

  /// 진도(별)를 글자마다 쌓을 때 쓰는 id. 기기가 달라도 같은 단어면 같은 id.
  String get progressId => 'custom_$key';

  Map<String, dynamic> toJson() => <String, dynamic>{
        'text': text,
        'createdAt': createdAt.toIso8601String(),
      };

  static CustomWord? fromJson(Object? json) {
    if (json is! Map) return null;
    final text = (json['text'] as String? ?? '').trim();
    if (text.isEmpty) return null;
    return CustomWord(
      text: text,
      createdAt: DateTime.tryParse(json['createdAt'] as String? ?? '') ??
          DateTime.fromMillisecondsSinceEpoch(0),
    );
  }

  static List<CustomWord> listFromJson(Object? json) {
    if (json is! List) return const <CustomWord>[];
    final words = <CustomWord>[];
    for (final item in json) {
      final word = fromJson(item);
      if (word != null && !words.any((known) => known.key == word.key)) {
        words.add(word);
      }
    }
    return words;
  }

  @override
  bool operator ==(Object other) =>
      other is CustomWord && other.text == text && other.createdAt == createdAt;

  @override
  int get hashCode => Object.hash(text, createdAt);
}

/// 내 단어 목록 — 기기에 늘 저장하고, 로그인해 있으면 계정에도 함께 저장된다.
///
/// 연습장과 단어 놀이가 이 목록 하나를 같이 쓴다.
class CustomWordManager extends ChangeNotifier {
  CustomWordManager({ProgressStore? store})
      : _store = store ?? createProgressStore(key: storageKey);

  /// 기기 저장 열쇠 (진도와 따로 둔다)
  static const String storageKey = 'kids_trace_app.words.v1';

  /// 한 계정에 저장할 수 있는 단어 수
  static const int maxWords = 40;

  /// 단어 한 개의 최대 글자 수 (연습장과 같다)
  static const int maxLength = PracticeInput.maxLength;

  final ProgressStore _store;
  final List<CustomWord> _words = <CustomWord>[];
  bool _loaded = false;

  List<CustomWord> get words => List<CustomWord>.unmodifiable(_words);

  bool get isLoaded => _loaded;

  bool get isEmpty => _words.isEmpty;

  Future<void> load() async {
    try {
      final raw = await _store.read();
      if (raw != null && raw.isNotEmpty) {
        final json = jsonDecode(raw);
        if (json is Map<String, dynamic>) {
          _words
            ..clear()
            ..addAll(CustomWord.listFromJson(json['words']));
          _sort();
        }
      }
    } catch (_) {
      // 저장된 값이 깨졌으면 빈 목록으로 시작한다.
    }
    _loaded = true;
    notifyListeners();
  }

  bool contains(String raw) {
    final key = PracticeInput.clean(raw).replaceAll(' ', '').toLowerCase();
    if (key.isEmpty) return false;
    return _words.any((word) => word.key == key);
  }

  /// 저장할 수 없는 이유를 돌려준다. 저장할 수 있으면 null.
  String? validate(String raw) {
    final cleaned = PracticeInput.clean(raw);
    if (cleaned.replaceAll(' ', '').isEmpty) {
      return raw.trim().isEmpty
          ? '저장할 글자를 먼저 적어 주세요'
          : '한글·영어·숫자만 저장할 수 있어요';
    }
    final withoutSpace = raw.replaceAll(RegExp(r'\s+'), '');
    if (withoutSpace.length > maxLength) {
      return '내 단어는 $maxLength글자까지 저장할 수 있어요';
    }
    if (contains(cleaned)) return '이미 내 단어에 있어요';
    if (_words.length >= maxWords) {
      return '내 단어는 $maxWords개까지 저장할 수 있어요';
    }
    return null;
  }

  /// 단어를 저장한다. 저장하지 못했으면 그 이유를 돌려준다.
  Future<String?> add(String raw) async {
    final error = validate(raw);
    if (error != null) return error;
    final cleaned = PracticeInput.clean(raw);
    _words.add(CustomWord(text: cleaned, createdAt: DateTime.now()));
    _sort();
    notifyListeners();
    await _persist();
    return null;
  }

  Future<void> remove(String text) async {
    final key = PracticeInput.clean(text).replaceAll(' ', '').toLowerCase();
    final before = _words.length;
    _words.removeWhere((word) => word.key == key);
    if (_words.length == before) return;
    notifyListeners();
    await _persist();
  }

  Map<String, dynamic> toJsonData() => <String, dynamic>{
        'version': 1,
        'words': _words.map((word) => word.toJson()).toList(growable: false),
      };

  /// 클라우드에서 받은 목록을 지금 목록과 합친다. (잃는 단어가 없다)
  Future<void> applyRemoteWords(List<CustomWord> remote) async {
    if (remote.isEmpty) return;
    final before = jsonEncode(toJsonData());
    final merged = <String, CustomWord>{};
    for (final word in <CustomWord>[..._words, ...remote]) {
      final existing = merged[word.key];
      if (existing == null || word.createdAt.isBefore(existing.createdAt)) {
        merged[word.key] = word;
      }
    }
    _words
      ..clear()
      ..addAll(merged.values);
    _sort();
    if (jsonEncode(toJsonData()) == before) return;
    notifyListeners();
    await _persist();
  }

  void _sort() {
    _words.sort((a, b) {
      final byTime = a.createdAt.compareTo(b.createdAt);
      return byTime != 0 ? byTime : a.text.compareTo(b.text);
    });
  }

  Future<void> _persist() async {
    await _store.write(jsonEncode(toJsonData()));
  }
}
