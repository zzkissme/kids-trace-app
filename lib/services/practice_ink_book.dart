import 'dart:ui' show Offset;

/// 연습장 칸마다 그은 획을 모아 두는 곳.
///
/// 칸([PracticeCell])은 자기 획이 바뀔 때마다 이 책에 알려 주고,
/// 연습장 전체를 그림(이미지)으로 만들 때는 이 책에 담긴 획을 그대로 그린다.
/// 화면에 보이는 칸은 스크롤 밖으로 밀리면 만들어지지 않을 수 있지만,
/// 이 책에는 그린 획이 모두 남아 있어 긴 낱말도 한 장에 담을 수 있다.
class PracticeInkBook {
  final Map<String, List<List<Offset>>> _ink = <String, List<List<Offset>>>{};

  /// 칸 하나를 가리키는 이름. 글자 순서 + 따라쓰기/빈칸 + 칸 번호.
  static String slotId(
    int block, {
    required bool isGuide,
    required int index,
  }) =>
      'b$block-${isGuide ? 'g' : 'x'}$index';

  /// 칸의 획을 새로 적어 둔다. 획이 없으면 지운 것으로 본다.
  void update(String slot, List<List<Offset>> strokes) {
    if (strokes.isEmpty) {
      _ink.remove(slot);
      return;
    }
    _ink[slot] = <List<Offset>>[
      for (final stroke in strokes) List<Offset>.of(stroke),
    ];
  }

  /// [slot] 칸에 남아 있는 획 (없으면 빈 목록)
  List<List<Offset>> inkOf(String slot) =>
      _ink[slot] ?? const <List<Offset>>[];

  /// 그은 획이 하나라도 있는지
  bool get hasInk => _ink.isNotEmpty;

  /// 남아 있는 획의 총 개수 (테스트·안내용)
  int get strokeTotal =>
      _ink.values.fold<int>(0, (sum, strokes) => sum + strokes.length);

  /// 전부 지운다. (글자를 새로 입력할 때)
  void clear() => _ink.clear();
}
