import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kids_trace_app/screens/tracing_screen.dart';
import 'package:kids_trace_app/services/progress_manager.dart';
import 'package:kids_trace_app/services/progress_store_base.dart';
import 'package:kids_trace_app/theme/app_theme.dart';

void main() {
  Future<ProgressManager> pumpApp(WidgetTester tester,
      {Size size = const Size(1280, 900)}) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final manager = ProgressManager(store: MemoryProgressStore());
    await manager.load();
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.build(),
        home: TracingScreen(manager: manager),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    return manager;
  }

  testWidgets('첫 화면에 ㄱ 따라쓰기가 열린다', (tester) async {
    await pumpApp(tester);
    expect(find.text('따라쓰기 놀이터'), findsOneWidget);
    expect(find.text('기역'), findsOneWidget);
    expect(find.text('1 / 1획'), findsOneWidget);
    expect(find.text('다시 쓰기'), findsOneWidget);
  });

  testWidgets('숫자 탭으로 바꾸면 1부터 시작한다', (tester) async {
    await pumpApp(tester);
    await tester.tap(find.text('숫자'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.text('일'), findsOneWidget);
    expect(find.text('1 / 1획'), findsOneWidget);
    expect(find.text('위에서 아래로 곧게!'), findsOneWidget);
  });

  testWidgets('글자를 고르면 그 글자로 바뀐다', (tester) async {
    await pumpApp(tester);
    await tester.tap(find.text('ㅁ'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.text('미음'), findsOneWidget);
    expect(find.text('1 / 3획'), findsOneWidget);
  });

  testWidgets('다음 버튼으로 다음 글자로 넘어간다', (tester) async {
    await pumpApp(tester);
    await tester.tap(find.text('다음'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.text('니은'), findsOneWidget);
  });

  testWidgets('아이 추가 시트가 열린다', (tester) async {
    await pumpApp(tester);
    await tester.tap(find.text('우리 아이'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.text('아이 고르기'), findsOneWidget);
    expect(find.text('아이 추가'), findsOneWidget);
  });

  testWidgets('세로 화면에서도 레이아웃이 넘치지 않는다', (tester) async {
    await pumpApp(tester, size: const Size(800, 1280));
    expect(find.text('기역'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('작은 가로 화면에서도 레이아웃이 넘치지 않는다', (tester) async {
    await pumpApp(tester, size: const Size(1024, 768));
    expect(find.text('기역'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
