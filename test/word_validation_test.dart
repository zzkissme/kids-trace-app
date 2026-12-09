import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kids_trace_app/engine/trace_mask.dart';
import 'package:kids_trace_app/models/learning.dart';
import 'package:kids_trace_app/screens/tracing_screen.dart';
import 'package:kids_trace_app/services/progress_manager.dart';
import 'package:kids_trace_app/services/progress_store_base.dart';
import 'package:kids_trace_app/theme/app_theme.dart';
import 'package:kids_trace_app/widgets/guide_text_layout.dart';
import 'package:kids_trace_app/widgets/guide_trace_board.dart';
import 'package:kids_trace_app/widgets/korean_word_view.dart';

import 'word_helpers.dart';

void main() {
  Future<ProgressManager> pumpWordScreen(
    WidgetTester tester, {
    Size size = const Size(1280, 800),
    GuideTextMask? mask,
  }) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final manager = ProgressManager(store: MemoryProgressStore());
    await manager.load();
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.build(),
        home: TracingScreen(
          manager: manager,
          initialSubject: Subject.korean,
          initialModeId: 'k_word',
          wordMaskOverride: mask,
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 400));
    return manager;
  }

  testWidgets('안내 글씨 모양을 따라 쓰면 칭찬과 별을 받는다', (tester) async {
    final manager = await pumpWordScreen(tester, mask: gaMask('사과'));
    await drawShape(tester, gaMaskSegments('사과'));
    expect(boardState(tester).hasInk, isTrue);

    await tapComplete(tester);

    expect(find.text('참 잘했어요!'), findsOneWidget);
    expect(find.text('사과, 잘 따라 썼어요!'), findsOneWidget);
    expect(manager.starsFor('w_apple'), 3);
  });

  testWidgets('아무렇게나 갈겨쓰면 참 잘했어요가 나오지 않는다', (tester) async {
    final manager = await pumpWordScreen(tester, mask: gaMask('사과'));
    final rect = globalGlyphRect(tester);
    // 안내 글자를 무시하고 판 전체를 위아래로 마구 갈긴다.
    for (var row = 0; row < 7; row++) {
      final y = rect.top + rect.height * (0.12 + row * 0.11);
      await drawPath(tester, <Offset>[
        for (var i = 0; i <= 8; i++)
          Offset(i.isEven ? rect.left - 20 : rect.right + 20, y),
      ]);
    }

    await tapComplete(tester);

    expect(find.text('참 잘했어요!'), findsNothing);
    expect(find.text(ShapeTraceResult.retryMessage), findsOneWidget);
    expect(manager.starsFor('w_apple'), 0);
    // 다시 쓸 수 있도록 그은 선은 그대로 둔다.
    expect(boardState(tester).hasInk, isTrue);
  });

  testWidgets('가로줄만 그으면 다시 써 보자고 한다', (tester) async {
    final manager = await pumpWordScreen(tester, mask: gaMask('사과'));
    final rect = globalGlyphRect(tester);
    await drawPath(tester, <Offset>[
      for (var i = 0; i <= 10; i++)
        Offset(rect.left + rect.width * (0.05 + i * 0.09), rect.center.dy),
    ]);

    await tapComplete(tester);

    expect(find.text('참 잘했어요!'), findsNothing);
    expect(find.text(ShapeTraceResult.retryMessage), findsOneWidget);
    expect(manager.starsFor('w_apple'), 0);
  });

  testWidgets('첫 획만 그으면 통과하지 못한다', (tester) async {
    final manager = await pumpWordScreen(tester, mask: gaMask('사과'));
    await drawShape(tester, gaMaskSegments('사과').sublist(0, 1));

    await tapComplete(tester);

    expect(find.text('참 잘했어요!'), findsNothing);
    expect(manager.starsFor('w_apple'), 0);
  });

  testWidgets('못 채운 자리를 짚어 주고 안내는 잠시 뒤 사라진다', (tester) async {
    await pumpWordScreen(tester, mask: gaMask('사과'));
    await drawShape(tester, gaMaskSegments('사과').sublist(0, 2));
    await tapComplete(tester);
    expect(boardState(tester).mask, isNotNull);

    expect(find.text(ShapeTraceResult.retryMessage), findsOneWidget);
    await tester.pump(const Duration(seconds: 7));
    expect(find.text(ShapeTraceResult.retryMessage), findsNothing);
  });

  testWidgets('안내 글씨 모양을 실제 글꼴에서 읽어 둔다', (tester) async {
    await pumpWordScreen(tester);
    expect(boardState(tester).mask, isNull);

    // 글꼴 그림 읽기는 실제 비동기 작업이라 runAsync 로 돌려 준다.
    await tester.runAsync(() async {
      await Future<void>.delayed(const Duration(milliseconds: 400));
    });
    await tester.pump();

    final mask = boardState(tester).mask;
    expect(mask, isNotNull);
    expect(mask!.mask.inkCount, greaterThan(0));
    expect(mask.contentBox.width, greaterThan(0.3));
  });

  testWidgets('실제 글꼴 격자로도 모양을 안 따라 쓰면 통과하지 못한다', (tester) async {
    final manager = await pumpWordScreen(tester);
    await tester.runAsync(() async {
      await Future<void>.delayed(const Duration(milliseconds: 400));
    });
    await tester.pump();
    expect(boardState(tester).mask, isNotNull);

    // 안내 글씨 한가운데에 짧은 가로줄만 긋는다.
    final rect = globalGlyphRect(tester);
    await drawPath(tester, <Offset>[
      for (var i = 0; i <= 8; i++)
        Offset(rect.left + rect.width * (0.1 + i * 0.1), rect.center.dy),
    ]);
    await tapComplete(tester);

    expect(find.text('참 잘했어요!'), findsNothing);
    expect(find.text(ShapeTraceResult.retryMessage), findsOneWidget);
    expect(manager.starsFor('w_apple'), 0);
  });

  testWidgets('낱말을 바꾸면 새 글자 격자를 다시 읽는다', (tester) async {
    await pumpWordScreen(tester);
    await tester.runAsync(() async {
      await Future<void>.delayed(const Duration(milliseconds: 300));
    });
    await tester.pump();
    expect(boardState(tester).mask, isNotNull);

    await tester.tap(find.text('공룡').first);
    await tester.pump();
    // 글자를 바꾼 직후에는 옛 격자로 채점하지 않는다.
    expect(boardState(tester).mask, isNull);

    await tester.runAsync(() async {
      await Future<void>.delayed(const Duration(milliseconds: 300));
    });
    await tester.pump();
    expect(boardState(tester).mask, isNotNull);
  });

  testWidgets('폰 폭에서도 낱말 칸이 판을 넓게 쓰고 넘치지 않는다', (tester) async {
    await pumpWordScreen(tester, size: const Size(390, 844), mask: gaMask('사과'));
    final board = tester.renderObject<RenderBox>(find.byType(GuideTraceBoard));
    final rect = boardState(tester).glyphRect!;
    expect(rect.width / board.size.width, greaterThan(0.85));
    expect(tester.takeException(), isNull);
  });

  testWidgets('넓은 화면에서 낱말 글씨가 판을 거의 다 채운다', (tester) async {
    await pumpWordScreen(tester, size: const Size(1280, 800), mask: gaMask('사과'));
    final board = tester.renderObject<RenderBox>(find.byType(GuideTraceBoard));
    final rect = boardState(tester).glyphRect!;
    // 예전에는 가운데 정사각형의 66%만 써서 판 너비의 절반쯤이었다.
    expect(rect.width / board.size.width, greaterThan(0.85));
    expect(rect.height, greaterThan(200));
  });

  testWidgets('낱말 화면 머리말이 납작해져 글씨 칸이 커진다', (tester) async {
    await pumpWordScreen(tester, size: const Size(390, 844), mask: gaMask('사과'));
    final board = tester.renderObject<RenderBox>(find.byType(GuideTraceBoard));
    // 예전 머리말은 그림 76 + 간격 8 = 84px 를 늘 차지했다.
    expect(find.byType(WordPracticeView), findsOneWidget);
    expect(board.size.height, greaterThan(440));
  });
}
