import 'dart:ui';

/// 학습 카테고리
enum GlyphCategory {
  consonant('한글 자음'),
  vowel('한글 모음'),
  syllable('가나다'),
  number('숫자 1~99');

  const GlyphCategory(this.label);
  final String label;
}

/// 한 획을 이루는 그리기 명령. 좌표는 모두 0~1 정규화된 사각형 안의 값이다.
sealed class PathCommand {
  const PathCommand();

  Offset get end;
  void addTo(Path path);
}

class MoveCommand extends PathCommand {
  const MoveCommand(this.to);
  final Offset to;

  @override
  Offset get end => to;

  @override
  void addTo(Path path) => path.moveTo(to.dx, to.dy);
}

class LineCommand extends PathCommand {
  const LineCommand(this.to);
  final Offset to;

  @override
  Offset get end => to;

  @override
  void addTo(Path path) => path.lineTo(to.dx, to.dy);
}

class CubicCommand extends PathCommand {
  const CubicCommand(this.control1, this.control2, this.to);
  final Offset control1;
  final Offset control2;
  final Offset to;

  @override
  Offset get end => to;

  @override
  void addTo(Path path) =>
      path.cubicTo(control1.dx, control1.dy, control2.dx, control2.dy,
          to.dx, to.dy);
}

/// 아이가 따라 그릴 한 획.
class TraceStroke {
  TraceStroke(this.commands, {this.hint = ''})
      : assert(commands.isNotEmpty, '한 획에는 최소 하나의 명령이 필요합니다'),
        assert(commands.first is MoveCommand, '획은 MoveCommand로 시작해야 합니다');

  final List<PathCommand> commands;

  /// 이 획을 그을 때의 짧은 안내말 (예: '가로로 쭉!')
  final String hint;

  Offset get start => commands.first.end;
  Offset get end => commands.last.end;

  Path toPath() {
    final path = Path();
    for (final command in commands) {
      command.addTo(path);
    }
    return path;
  }
}

/// ㄱ, 1 처럼 한 화면에서 따라 쓰는 한 글자.
class GlyphDefinition {
  const GlyphDefinition({
    required this.id,
    required this.symbol,
    required this.name,
    required this.category,
    required this.strokes,
    required this.tip,
  });

  final String id;

  /// 화면에 크게 보여 줄 글자 (ㄱ, 1, 10 ...)
  final String symbol;

  /// 읽는 이름 (기역, 일 ...)
  final String name;

  final GlyphCategory category;
  final List<TraceStroke> strokes;

  /// 획 전체를 한 문장으로 안내하는 말
  final String tip;

  int get strokeCount => strokes.length;
}
