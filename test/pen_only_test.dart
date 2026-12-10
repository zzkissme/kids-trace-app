import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kids_trace_app/data/practice_input.dart';
import 'package:kids_trace_app/screens/tracing_screen.dart';
import 'package:kids_trace_app/services/pen_mode.dart';
import 'package:kids_trace_app/services/pen_pointer_filter.dart';
import 'package:kids_trace_app/services/progress_manager.dart';
import 'package:kids_trace_app/services/progress_store_base.dart';
import 'package:kids_trace_app/theme/app_theme.dart';
import 'package:kids_trace_app/widgets/pen_only_toggle.dart';
import 'package:kids_trace_app/widgets/practice_cell.dart';
import 'package:kids_trace_app/widgets/practice_pad.dart';

/// 펜 전용(손바닥 무시) 설정과 입력 걸러 내기를 확인한다.

/// 저장한 값을 눈으로 볼 수 있는 시험용 저장소
class FakePenStore implements ProgressStore {
  FakePenStore([this.data]);

  String? data;
  int writes = 0;

  @override
  Future<String?> read() async => data;

  @override
  Future<void> write(String value) async {
    data = value;
    writes++;
  }

  @override
  Future<void> clear() async => data = null;
}

PointerDownEvent downEvent(
  int pointer,
  PointerDeviceKind kind, {
  Offset position = Offset.zero,
  double radiusMajor = 0,
}) =>
    PointerDownEvent(
      pointer: pointer,
      kind: kind,
      position: position,
      radiusMajor: radiusMajor,
    );

PointerMoveEvent moveEvent(
  int pointer,
  PointerDeviceKind kind, {
  Offset position = Offset.zero,
  double radiusMajor = 0,
}) =>
    PointerMoveEvent(
      pointer: pointer,
      kind: kind,
      position: position,
      radiusMajor: radiusMajor,
    );

PointerUpEvent upEvent(int pointer, PointerDeviceKind kind) =>
    PointerUpEvent(pointer: pointer, kind: kind, position: Offset.zero);

void main() {
  group('입력 걸러 내기', () {
    test('꺼져 있으면 손가락으로 그린다', () {
      final filter = PenPointerFilter();
      expect(
        filter.down(downEvent(1, PointerDeviceKind.touch)),
        PenPointerAction.start,
      );
      expect(
        filter.move(moveEvent(1, PointerDeviceKind.touch)),
        PenPointerAction.move,
      );
      expect(filter.up(upEvent(1, PointerDeviceKind.touch)),
          PenPointerAction.end);
      expect(filter.isDrawing, isFalse);
    });

    test('펜 전용이면 손가락은 무시하고 펜·마우스는 받는다', () {
      final filter = PenPointerFilter(penOnly: true);
      expect(
        filter.down(downEvent(1, PointerDeviceKind.touch)),
        PenPointerAction.ignore,
      );
      expect(filter.isDrawing, isFalse);

      expect(
        filter.down(downEvent(2, PointerDeviceKind.stylus)),
        PenPointerAction.start,
      );
      expect(
        filter.move(moveEvent(2, PointerDeviceKind.stylus)),
        PenPointerAction.move,
      );
      expect(filter.up(upEvent(2, PointerDeviceKind.stylus)),
          PenPointerAction.end);

      expect(
        filter.down(downEvent(3, PointerDeviceKind.invertedStylus)),
        PenPointerAction.start,
      );
      expect(filter.up(upEvent(3, PointerDeviceKind.invertedStylus)),
          PenPointerAction.end);

      expect(
        filter.down(downEvent(4, PointerDeviceKind.mouse)),
        PenPointerAction.start,
      );
      expect(filter.up(upEvent(4, PointerDeviceKind.mouse)),
          PenPointerAction.end);
    });

    test('펜 전용이면 그리던 손가락 획도 무시하고 끝내지 않는다', () {
      final filter = PenPointerFilter(penOnly: true);
      filter.down(downEvent(9, PointerDeviceKind.stylus));
      expect(
        filter.down(downEvent(10, PointerDeviceKind.touch)),
        PenPointerAction.ignore,
      );
      // 손가락이 떼져도 펜 획은 그대로 이어진다.
      expect(filter.up(upEvent(10, PointerDeviceKind.touch)),
          PenPointerAction.ignore);
      expect(filter.isDrawing, isTrue);
      expect(filter.up(upEvent(9, PointerDeviceKind.stylus)),
          PenPointerAction.end);
    });

    test('손바닥이 펜을 막지 않는다 (펜이 먼저 닿은 경우)', () {
      final filter = PenPointerFilter();
      expect(
        filter.down(downEvent(1, PointerDeviceKind.stylus)),
        PenPointerAction.start,
      );
      // 손바닥이 펜 옆에 닿아도 펜 획은 그대로
      expect(
        filter.down(downEvent(2, PointerDeviceKind.touch, radiusMajor: 42)),
        PenPointerAction.ignore,
      );
      // 작은 손가락이 닿아도 펜이 그리는 동안에는 무시한다.
      expect(
        filter.down(downEvent(3, PointerDeviceKind.touch, radiusMajor: 8)),
        PenPointerAction.ignore,
      );
      expect(
        filter.move(moveEvent(3, PointerDeviceKind.touch, radiusMajor: 8)),
        PenPointerAction.ignore,
      );
      expect(
        filter.move(moveEvent(1, PointerDeviceKind.stylus)),
        PenPointerAction.move,
      );
      expect(filter.up(upEvent(2, PointerDeviceKind.touch)),
          PenPointerAction.ignore);
      expect(filter.up(upEvent(1, PointerDeviceKind.stylus)),
          PenPointerAction.end);
    });

    test('손바닥이 먼저 닿아도 펜이 오면 펜 획으로 넘어간다', () {
      final filter = PenPointerFilter();
      // 넓게 닿은 손바닥은 시작조차 하지 않는다.
      expect(
        filter.down(downEvent(1, PointerDeviceKind.touch, radiusMajor: 34)),
        PenPointerAction.ignore,
      );
      // 그 뒤 손가락으로 그리다가
      expect(
        filter.down(downEvent(2, PointerDeviceKind.touch, radiusMajor: 6)),
        PenPointerAction.start,
      );
      // 펜이 내려오면 손가락 획은 버리고 펜 획을 시작한다.
      expect(
        filter.down(downEvent(3, PointerDeviceKind.stylus)),
        PenPointerAction.takeOver,
      );
      expect(filter.ownerPointer, 3);
      expect(
        filter.move(moveEvent(2, PointerDeviceKind.touch, radiusMajor: 6)),
        PenPointerAction.ignore,
      );
      expect(
        filter.move(moveEvent(3, PointerDeviceKind.stylus)),
        PenPointerAction.move,
      );
    });

    test('반지름이 26 이하인 손가락은 그대로 받는다', () {
      final filter = PenPointerFilter();
      expect(
        filter.down(downEvent(1, PointerDeviceKind.touch, radiusMajor: 0)),
        PenPointerAction.start,
      );
      filter.reset();
      expect(
        filter.down(downEvent(2, PointerDeviceKind.touch, radiusMajor: 26)),
        PenPointerAction.start,
      );
      filter.reset();
      expect(
        filter.down(downEvent(3, PointerDeviceKind.touch, radiusMajor: 26.1)),
        PenPointerAction.ignore,
      );
    });

    test('펜 전용을 도중에 켜도 그리던 획은 끝까지 이어 준다', () {
      final filter = PenPointerFilter();
      expect(
        filter.down(downEvent(1, PointerDeviceKind.touch)),
        PenPointerAction.start,
      );
      filter.penOnly = true;
      expect(
        filter.move(moveEvent(1, PointerDeviceKind.touch)),
        PenPointerAction.move,
      );
      expect(filter.up(upEvent(1, PointerDeviceKind.touch)),
          PenPointerAction.end);
    });
  });

  group('펜 전용 저장', () {
    test('켜고 끈 값을 기기에 저장하고 다시 읽어 온다', () async {
      final store = FakePenStore();
      final mode = PenMode(store: store);
      expect(mode.penOnly, isFalse);

      await mode.setPenOnly(true);
      expect(mode.penOnly, isTrue);
      expect(store.data, '1');

      // 앱을 다시 열어도 켜져 있던 상태가 이어진다.
      final reopened = PenMode(store: store);
      await reopened.load();
      expect(reopened.penOnly, isTrue);

      await reopened.setPenOnly(false);
      expect(store.data, '0');
      final again = PenMode(store: store);
      await again.load();
      expect(again.penOnly, isFalse);
    });

    test('저장된 값이 없으면 꺼진 상태로 시작한다', () async {
      final store = FakePenStore();
      final mode = PenMode(store: store);
      await mode.load();
      expect(mode.penOnly, isFalse);
      expect(store.writes, 0);
    });
  });

  group('쓰는 판', () {
    Future<PracticeCellState> pumpCell(
      WidgetTester tester, {
      required PenMode mode,
    }) async {
      final key = GlobalKey<PracticeCellState>();
      final char = PracticeInput.parse('가').single;
      await tester.pumpWidget(
        PenModeScope(
          mode: mode,
          child: MaterialApp(
            theme: AppTheme.build(),
            home: Scaffold(
              body: Center(
                child: PracticeCell(
                  key: key,
                  char: char,
                  isGuide: true,
                  penColor: AppTheme.coralDeep,
                  showStrokeGuide: true,
                  clearToken: 0,
                  size: 260,
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pump();
      return key.currentState!;
    }

    Offset centerOf(WidgetTester tester) =>
        tester.getCenter(find.byType(PracticeCell));

    testWidgets('펜 전용이 켜지면 손가락은 안 써지고 펜·마우스는 써진다', (tester) async {
      final mode = PenMode(store: FakePenStore(), penOnly: true);
      final state = await pumpCell(tester, mode: mode);
      final center = centerOf(tester);

      // 손가락
      final finger = await tester.startGesture(center - const Offset(40, 40));
      await finger.moveBy(const Offset(30, 30));
      await tester.pump();
      await finger.up();
      await tester.pump();
      expect(state.strokeCount, 0, reason: '펜 전용에서는 손가락을 무시해야 한다');

      // 펜(스타일러스)
      final pen = await tester.startGesture(
        center - const Offset(50, 0),
        kind: PointerDeviceKind.stylus,
      );
      await pen.moveBy(const Offset(20, 0));
      await pen.moveBy(const Offset(20, 0));
      await tester.pump();
      await pen.up();
      await tester.pump();
      expect(state.strokeCount, 1, reason: '펜은 그대로 써져야 한다');
      expect(state.inkPointCount, greaterThanOrEqualTo(3));

      // 마우스 (컴퓨터에서 시험해 볼 때)
      final mouse = await tester.startGesture(
        center + const Offset(0, 40),
        kind: PointerDeviceKind.mouse,
      );
      await mouse.moveBy(const Offset(15, 0));
      await tester.pump();
      await mouse.up();
      await tester.pump();
      expect(state.strokeCount, 2, reason: '마우스도 써져야 한다');
    });

    testWidgets('펜 전용이 꺼져 있으면 손가락으로 써진다', (tester) async {
      final mode = PenMode(store: FakePenStore());
      final state = await pumpCell(tester, mode: mode);
      final center = centerOf(tester);

      final finger = await tester.startGesture(center - const Offset(40, 0));
      await finger.moveBy(const Offset(20, 0));
      await finger.moveBy(const Offset(20, 0));
      await tester.pump();
      await finger.up();
      await tester.pump();
      expect(state.strokeCount, 1);
      expect(state.inkPointCount, greaterThanOrEqualTo(3));
    });

    testWidgets('손가락과 펜이 함께 닿아도 펜이 막히지 않는다', (tester) async {
      final mode = PenMode(store: FakePenStore());
      final state = await pumpCell(tester, mode: mode);
      final center = centerOf(tester);

      // 손가락이 먼저 닿아 그리고 있는 중에
      final finger = await tester.startGesture(center - const Offset(50, 50));
      await finger.moveBy(const Offset(10, 10));
      await tester.pump();

      // 펜이 내려오면 손가락 획은 버리고 펜 획을 새로 긋는다.
      final pen = await tester.startGesture(
        center - const Offset(40, 0),
        kind: PointerDeviceKind.stylus,
      );
      await pen.moveBy(const Offset(20, 0));
      await pen.moveBy(const Offset(20, 0));
      await tester.pump();
      await pen.up();
      await tester.pump();

      expect(state.strokeCount, 1, reason: '손가락 획은 버리고 펜 획만 남아야 한다');
      expect(state.inkPointCount, greaterThanOrEqualTo(3),
          reason: '펜으로 그린 점이 남아야 한다');

      // 손가락이 떼지고 움직여도 획은 그대로
      await finger.moveBy(const Offset(10, 10));
      await finger.up();
      await tester.pump();
      expect(state.strokeCount, 1);
    });

    testWidgets('손바닥처럼 넓게 닿은 손가락은 획을 시작하지 않는다', (tester) async {
      final mode = PenMode(store: FakePenStore());
      final state = await pumpCell(tester, mode: mode);
      final center = centerOf(tester);

      final palm = await tester.createGesture(
        kind: PointerDeviceKind.touch,
        pointer: 41,
      );
      final palmStart = center - const Offset(30, 30);
      await palm.downWithCustomEvent(
        palmStart,
        PointerDownEvent(
          pointer: 41,
          position: palmStart,
          kind: PointerDeviceKind.touch,
          radiusMajor: 40,
        ),
      );
      await palm.updateWithCustomEvent(
        PointerMoveEvent(
          pointer: 41,
          position: center - const Offset(10, 20),
          kind: PointerDeviceKind.touch,
          radiusMajor: 40,
        ),
      );
      await tester.pump();
      await palm.up();
      await tester.pump();
      expect(state.strokeCount, 0, reason: '손바닥은 무시해야 한다');

      // 같은 손가락이라도 끝이 가늘게 닿으면 그대로 써진다.
      final finger = await tester.startGesture(center - const Offset(40, 0));
      await finger.moveBy(const Offset(20, 0));
      await tester.pump();
      await finger.up();
      await tester.pump();
      expect(state.strokeCount, 1);
    });
  });

  group('펜 전용 단추', () {
    Future<PenMode> pumpScreen(
      WidgetTester tester, {
      required Size size,
    }) async {
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final manager = ProgressManager(store: MemoryProgressStore());
      await manager.load();
      final mode = PenMode(store: FakePenStore());
      await tester.pumpWidget(
        PenModeScope(
          mode: mode,
          child: MaterialApp(
            theme: AppTheme.build(),
            home: TracingScreen(manager: manager),
          ),
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      return mode;
    }

    testWidgets('좁은 화면(390)에서도 위쪽 막대가 넘치지 않고 펜 전용을 켠다', (tester) async {
      final mode = await pumpScreen(
        tester,
        size: const Size(390, 844),
      );
      expect(tester.takeException(), isNull);
      expect(find.byKey(const ValueKey<String>('pen-only-toggle')),
          findsOneWidget);

      await tester.tap(find.byKey(const ValueKey<String>('pen-only-toggle')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      expect(mode.penOnly, isTrue);
      expect(find.text(penOnlyOnMessage), findsOneWidget);
    });

    testWidgets('넓은 화면(1280)에서도 아이콘 단추가 보이고 켜고 끈다', (tester) async {
      final mode = await pumpScreen(
        tester,
        size: const Size(1280, 900),
      );
      expect(tester.takeException(), isNull);
      expect(
        find.bySemanticsLabel('펜 전용 (손바닥 무시)'),
        findsOneWidget,
      );
      // 1280 에서는 과목 탭 자리를 지키려고 아이콘만 둔다.
      expect(find.text('펜 전용'), findsNothing);

      await tester.tap(find.byKey(const ValueKey<String>('pen-only-toggle')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      expect(mode.penOnly, isTrue);
      expect(find.text(penOnlyOnMessage), findsOneWidget);

      // 한 번 더 누르면 꺼진다.
      await tester.tap(find.byKey(const ValueKey<String>('pen-only-toggle')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      expect(mode.penOnly, isFalse);
      expect(find.text(penOnlyOffMessage), findsOneWidget);
    });

    testWidgets('아주 넓은 화면(1500)에서는 글자까지 보여 주고 넘치지 않는다', (tester) async {
      await pumpScreen(tester, size: const Size(1500, 950));
      expect(tester.takeException(), isNull);
      expect(find.text('펜 전용'), findsOneWidget);
    });

    testWidgets('연습장에도 펜 전용 스위치가 있고 좁은 화면에서 넘치지 않는다', (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final mode = PenMode(store: FakePenStore());
      await tester.pumpWidget(
        PenModeScope(
          mode: mode,
          child: MaterialApp(
            theme: AppTheme.build(),
            home: const PracticePadScreen(),
          ),
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      expect(tester.takeException(), isNull);

      final toggle = find.byKey(const ValueKey<String>('pen-only-switch'));
      expect(toggle, findsOneWidget);
      await tester.tap(toggle);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      expect(mode.penOnly, isTrue);
      expect(find.text(penOnlyOnMessage), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });
}
