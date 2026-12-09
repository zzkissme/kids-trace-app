import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kids_trace_app/models/learning.dart';
import 'package:kids_trace_app/screens/tracing_screen.dart';
import 'package:kids_trace_app/services/fullscreen/fullscreen.dart';
import 'package:kids_trace_app/services/progress_manager.dart';
import 'package:kids_trace_app/services/progress_store_base.dart';
import 'package:kids_trace_app/theme/app_theme.dart';
import 'package:kids_trace_app/widgets/guide_trace_board.dart';
import 'package:kids_trace_app/widgets/tracing_board.dart';
import 'package:kids_trace_app/widgets/practice_pad.dart';

void main() {
  Future<ProgressManager> pumpApp(
    WidgetTester tester, {
    Size size = const Size(1280, 800),
    String modeId = 'k_consonant',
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
          initialModeId: modeId,
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 400));
    return manager;
  }

  test('앱(웹 아님)에서는 브라우저 전체화면을 쓸 수 없다고 답한다', () async {
    expect(Fullscreen.isSupported, isFalse);
    expect(Fullscreen.isActive, isFalse);
    expect(await Fullscreen.enter(), isFalse);
    expect(await Fullscreen.exit(), isFalse);
    // 상태 알림을 걸어도 아무 일도 일어나지 않는다.
    Fullscreen.watch((active) {});
  });

  testWidgets('위쪽 막대에 전체화면 버튼이 있다', (tester) async {
    await pumpApp(tester);
    expect(find.text('전체화면'), findsOneWidget);
    expect(find.byIcon(Icons.fullscreen_rounded), findsOneWidget);
    // 좁은 화면에서도 아이콘 버튼은 남는다.
    await pumpApp(tester, size: const Size(390, 844));
    expect(find.byIcon(Icons.fullscreen_rounded), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('전체화면을 누르면 메뉴를 감추고 판을 넓히며 사파리 안내를 띄운다',
      (tester) async {
    await pumpApp(tester);
    final before = tester.renderObject<RenderBox>(find.byType(TracingBoard)).size;

    await tester.tap(find.text('전체화면'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));

    // 집중 모드: 메뉴 패널이 사라지고 돌아가기 버튼이 생긴다.
    expect(find.text('원래대로'), findsOneWidget);
    expect(find.text('전체화면'), findsNothing);
    expect(find.text('국어 · 한글 자음'), findsOneWidget);
    expect(find.text('연습장'), findsNothing);

    final after = tester.renderObject<RenderBox>(find.byType(TracingBoard)).size;
    expect(after.width, greaterThan(before.width));

    // 브라우저 전체화면이 막힌 곳에서는 방법을 알려 준다.
    expect(
      find.text(
        "사파리에서는 공유 버튼 → '홈 화면에 추가'로 열면 전체화면으로 쓸 수 있어요",
      ),
      findsOneWidget,
    );
  });

  testWidgets('원래대로를 누르면 메뉴가 돌아온다', (tester) async {
    await pumpApp(tester);
    await tester.tap(find.text('전체화면'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));

    await tester.tap(find.text('원래대로'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));

    expect(find.text('전체화면'), findsOneWidget);
    expect(find.text('원래대로'), findsNothing);
    expect(find.text('국어 · 메뉴'), findsOneWidget);
    expect(find.text('연습장'), findsWidgets);
  });

  testWidgets('전체화면에서도 낱말을 이어서 쓸 수 있다', (tester) async {
    await pumpApp(tester, modeId: 'k_word');
    await tester.tap(find.text('전체화면'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));

    expect(find.text('원래대로'), findsOneWidget);
    expect(find.text('다 썼어요'), findsOneWidget);
    expect(find.text('지우기'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('전체화면을 켜고 꺼도 그리던 선이 남는다', (tester) async {
    await pumpApp(tester, modeId: 'k_word');
    final board = find.byType(GuideTraceBoard);
    final box = tester.renderObject<RenderBox>(board);
    final origin = box.localToGlobal(Offset.zero);
    // 낱말 판 가운데에 짧게 그어 둔다.
    final start = origin + box.size.center(Offset.zero);
    final gesture = await tester.startGesture(start);
    for (var i = 1; i <= 10; i++) {
      await gesture.moveTo(start + Offset(i * 8.0, i * 4.0));
      await tester.pump(const Duration(milliseconds: 8));
    }
    await gesture.up();
    await tester.pump(const Duration(milliseconds: 80));

    final state = tester.state<GuideTraceBoardState>(board);
    expect(state.hasInk, isTrue);

    await tester.tap(find.text('전체화면'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.text('원래대로'), findsOneWidget);
    // 판이 새로 만들어지지 않고 그은 선이 그대로 남는다.
    expect(tester.state<GuideTraceBoardState>(find.byType(GuideTraceBoard)).hasInk,
        isTrue);
  });

  testWidgets('폰 폭에서도 전체화면을 켜고 끌 수 있다', (tester) async {
    await pumpApp(tester, size: const Size(390, 844));
    // 좁은 화면에서는 글자 없이 아이콘만 보인다.
    await tester.tap(find.byIcon(Icons.fullscreen_rounded));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.text('원래대로'), findsOneWidget);
    expect(find.byType(PracticePadScreen), findsNothing);

    await tester.tap(find.text('원래대로'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.byIcon(Icons.fullscreen_rounded), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
