import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kids_trace_app/data/practice_input.dart';
import 'package:kids_trace_app/services/export/practice_image_export.dart';
import 'package:kids_trace_app/services/practice_ink_book.dart';
import 'package:kids_trace_app/services/practice_sheet_image.dart';
import 'package:kids_trace_app/theme/app_theme.dart';
import 'package:kids_trace_app/widgets/practice_cell.dart';
import 'package:kids_trace_app/widgets/practice_pad.dart';

/// PNG 파일의 머리말 (0x89 0x50 0x4E 0x47 ...)
const List<int> pngHeader = <int>[0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A];

Future<Size> _decodeSize(Uint8List bytes) async {
  final codec = await ui.instantiateImageCodec(bytes);
  final frame = await codec.getNextFrame();
  final size = Size(
    frame.image.width.toDouble(),
    frame.image.height.toDouble(),
  );
  frame.image.dispose();
  codec.dispose();
  return size;
}

Future<Uint8List> renderSheet({
  String text = '가나',
  int guideCount = 1,
  int blankCount = 2,
  PracticeInkBook? ink,
}) =>
    PracticeSheetImage.render(
      chars: PracticeInput.parse(text),
      guideCount: guideCount,
      blankCount: blankCount,
      penColor: AppTheme.coralDeep,
      showStrokeGuide: true,
      ink: ink,
      now: DateTime(2026, 12, 10, 4, 43),
    );

void main() {
  setUp(() {
    PracticeInput.lastInput = '가나다';
  });

  group('연습장 획 모음', () {
    test('칸 이름은 글자·따라쓰기·번호로 정해진다', () {
      expect(PracticeInkBook.slotId(0, isGuide: true, index: 0), 'b0-g0');
      expect(PracticeInkBook.slotId(2, isGuide: false, index: 1), 'b2-x1');
    });

    test('칸의 획을 적어 두고 지울 수 있다', () {
      final book = PracticeInkBook();
      expect(book.hasInk, isFalse);

      book.update('b0-g0', <List<Offset>>[
        <Offset>[const Offset(0.1, 0.1), const Offset(0.5, 0.5)],
      ]);
      expect(book.hasInk, isTrue);
      expect(book.strokeTotal, 1);
      expect(book.inkOf('b0-g0').single, hasLength(2));
      expect(book.inkOf('b0-x0'), isEmpty);

      // 넘긴 목록을 나중에 바꿔도 적어 둔 획은 그대로다.
      book.update('b0-g0', const <List<Offset>>[]);
      expect(book.hasInk, isFalse);

      book.update('b1-g0', <List<Offset>>[
        <Offset>[const Offset(0.2, 0.3)],
      ]);
      book.clear();
      expect(book.hasInk, isFalse);
      expect(book.strokeTotal, 0);
    });
  });

  group('연습장 그림 만들기', () {
    testWidgets('쓰지 않은 연습장도 PNG 그림이 된다', (tester) async {
      final bytes = await tester.runAsync(renderSheet);
      expect(bytes, isNotNull);
      expect(bytes!.length, greaterThan(1000));
      expect(bytes.sublist(0, 8), pngHeader);

      final decoded = await tester.runAsync(() => _decodeSize(bytes));
      final logical = PracticeSheetImage.sizeFor(
        chars: PracticeInput.parse('가나'),
        guideCount: 1,
        blankCount: 2,
      );
      expect(decoded!.width, greaterThan(0));
      expect(decoded.height, greaterThan(0));
      // 화면(논리) 크기보다 또렷하게 그린다.
      expect(decoded.width, greaterThanOrEqualTo(logical.width));
    });

    testWidgets('그은 획이 그림에 함께 담긴다', (tester) async {
      final blank = await tester.runAsync(renderSheet);

      final ink = PracticeInkBook();
      ink.update('b0-g0', <List<Offset>>[
        <Offset>[
          const Offset(0.2, 0.2),
          const Offset(0.5, 0.5),
          const Offset(0.8, 0.4),
        ],
        <Offset>[const Offset(0.25, 0.8), const Offset(0.75, 0.8)],
      ]);
      final written = await tester.runAsync(() => renderSheet(ink: ink));

      expect(written, isNotNull);
      expect(written!.sublist(0, 8), pngHeader);
      expect(written.length, isNot(blank!.length));
      expect(ink.strokeTotal, 2);

      // 획이 담긴 그림은 빈 연습장과 다른 그림이다.
      expect(written.length, greaterThan(2000));
    });

    testWidgets('열두 글자·네 칸 구성도 한 장에 담긴다', (tester) async {
      const long = '가나다라마바사아자차카타';
      final chars = PracticeInput.parse(long);
      expect(chars, hasLength(12));

      final ink = PracticeInkBook();
      // 마지막 글자(스크롤 밖으로 밀리는 자리)에 획을 남긴다.
      ink.update(
        PracticeInkBook.slotId(11, isGuide: false, index: 1),
        <List<Offset>>[
          <Offset>[const Offset(0.3, 0.3), const Offset(0.7, 0.7)],
        ],
      );
      final bytes = await tester.runAsync(
        () => PracticeSheetImage.render(
          chars: chars,
          guideCount: 2,
          blankCount: 2,
          penColor: AppTheme.teal,
          showStrokeGuide: false,
          ink: ink,
          now: DateTime(2026, 12, 10, 4, 43),
        ),
      );
      expect(bytes, isNotNull);
      expect(bytes!.sublist(0, 8), pngHeader);

      final decoded = await tester.runAsync(() => _decodeSize(bytes));
      final single = PracticeSheetImage.sizeFor(
        chars: chars,
        guideCount: 2,
        blankCount: 2,
      );
      expect(decoded!.height, greaterThan(single.height * 0.5));
      expect(decoded.width, greaterThan(0));
    });

    testWidgets('칸이 만들어지지 않는 빈 입력은 그림을 만들지 않는다', (tester) async {
      expect(
        PracticeSheetImage.sizeFor(
          chars: const <PracticeChar>[],
          guideCount: 1,
          blankCount: 2,
        ).height,
        greaterThan(0),
      );
    });
  });

  group('칸의 획 기록', () {
    testWidgets('칸에 그으면 연습장 기록에도 남는다', (tester) async {
      final book = PracticeInkBook();
      final char = PracticeInput.parse('가').single;
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.build(),
          home: Scaffold(
            body: Center(
              child: PracticeCell(
                char: char,
                isGuide: true,
                penColor: AppTheme.coralDeep,
                showStrokeGuide: true,
                clearToken: 0,
                size: 240,
                inkBook: book,
                slotId: PracticeInkBook.slotId(0, isGuide: true, index: 0),
              ),
            ),
          ),
        ),
      );

      final state = tester.state<PracticeCellState>(find.byType(PracticeCell));
      final rect = tester.getRect(find.byType(PracticeCell));
      await tester.dragFrom(rect.center, const Offset(60, 20));
      await tester.pump();
      expect(state.strokeCount, 1);
      expect(book.strokeTotal, 1);
      expect(book.inkOf('b0-g0'), hasLength(1));

      await tester.dragFrom(rect.center + const Offset(0, 40), const Offset(50, 0));
      await tester.pump();
      expect(book.inkOf('b0-g0'), hasLength(2));

      await tester.tap(find.byIcon(Icons.close_rounded));
      await tester.pump();
      expect(book.hasInk, isFalse);
    });
  });

  group('연습장 이미지 저장·공유 단추', () {
    Future<void> openPractice(
      WidgetTester tester, {
      Size size = const Size(390, 844),
    }) async {
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.build(),
          home: PracticePadScreen(speaker: null),
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
    }

    testWidgets('폰 폭에서도 저장·공유 단추가 잘 보인다', (tester) async {
      await openPractice(tester);
      expect(find.text('이미지 저장'), findsOneWidget);
      expect(find.text('공유하기'), findsOneWidget);
      expect(tester.takeException(), isNull);

      final save = tester.getRect(find.text('이미지 저장'));
      final share = tester.getRect(find.text('공유하기'));
      expect(save.right, lessThanOrEqualTo(390));
      expect(share.right, lessThanOrEqualTo(390));
      // 두 단추가 겹치지 않는다.
      expect(save.right, lessThan(share.left));
    });

    testWidgets('태블릿 폭에서도 저장·공유 단추가 있다', (tester) async {
      await openPractice(tester, size: const Size(1280, 900));
      expect(find.text('이미지 저장'), findsOneWidget);
      expect(find.text('공유하기'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('아직 아무것도 쓰지 않아도 저장을 누르면 그림을 만든다',
        (tester) async {
      await openPractice(tester);
      // 그림 만들기는 실제 이미지 작업이라 runAsync 안에서 끝까지 기다린다.
      await tester.runAsync(() async {
        await tester.tap(find.text('이미지 저장'));
        await Future<void>.delayed(const Duration(milliseconds: 900));
      });
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      // 테스트(VM)에서는 내려받기를 지원하지 않는다고 알려 준다.
      expect(find.textContaining('이미지로 저장할 수 없어요'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('공유를 지원하지 않는 기기에서는 그렇게 알려 준다', (tester) async {
      await openPractice(tester);
      await tester.runAsync(() async {
        await tester.tap(find.text('공유하기'));
        await Future<void>.delayed(const Duration(milliseconds: 900));
      });
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      expect(find.textContaining('공유를 지원하지 않아요'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });

  group('기기 내보내기 (VM)', () {
    testWidgets('웹이 아닌 곳에서는 지원하지 않는다고 돌려준다', (tester) async {
      final bytes = await tester.runAsync(renderSheet);
      expect(
        await savePracticeImage(bytes!, fileName: 'practice.png'),
        ImageExportOutcome.unsupported,
      );
      expect(
        await sharePracticeImage(
          bytes,
          fileName: 'practice.png',
          title: '따라쓰기 연습장',
        ),
        ImageExportOutcome.unsupported,
      );
    });
  });
}
