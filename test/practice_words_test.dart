import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kids_trace_app/screens/tracing_screen.dart';
import 'package:kids_trace_app/services/custom_words.dart';
import 'package:kids_trace_app/services/progress_manager.dart';
import 'package:kids_trace_app/services/progress_store_base.dart';
import 'package:kids_trace_app/theme/app_theme.dart';
import 'package:kids_trace_app/widgets/custom_word_chip.dart';
import 'package:kids_trace_app/widgets/practice_pad.dart';

void main() {
  Future<CustomWordManager> pumpPad(
    WidgetTester tester, {
    ProgressStore? store,
    Size size = const Size(1024, 768),
  }) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final words = CustomWordManager(store: store ?? MemoryProgressStore());
    await words.load();
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.build(),
        home: PracticePadScreen(wordManager: words),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    return words;
  }

  Future<void> settle(WidgetTester tester) async {
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
  }

  group('연습장 내 단어', () {
    testWidgets('적은 글자를 내 단어로 저장하고 눌러서 다시 불러온다', (tester) async {
      final store = MemoryProgressStore();
      final words = await pumpPad(tester, store: store);

      await tester.enterText(find.byType(TextField), '지우');
      await tester.pump();
      await tester.tap(find.byKey(const ValueKey<String>('practice-save-word')));
      await settle(tester);

      expect(words.words.map((word) => word.text).toList(), <String>['지우']);
      expect(find.widgetWithText(CustomWordChip, '지우'), findsOneWidget);

      // 다른 글자를 적다가 저장한 단어를 누르면 그 글자로 돌아온다.
      await tester.enterText(find.byType(TextField), '사과');
      await tester.pump();
      expect(
        find.byKey(const ValueKey<String>('practice-사-guide-0')),
        findsOneWidget,
      );
      await tester.tap(find.widgetWithText(CustomWordChip, '지우'));
      await tester.pump();
      expect(
        find.byKey(const ValueKey<String>('practice-지-guide-0')),
        findsOneWidget,
      );

      // 기기에도 남는다.
      expect(await store.read(), contains('지우'));
      expect(tester.takeException(), isNull);
    });

    testWidgets('앱을 다시 열어도 내 단어가 남아 있다', (tester) async {
      final store = MemoryProgressStore();
      await pumpPad(tester, store: store);
      await tester.enterText(find.byType(TextField), '할머니');
      await tester.pump();
      await tester.tap(find.byKey(const ValueKey<String>('practice-save-word')));
      await settle(tester);

      final reopened = CustomWordManager(store: store);
      await reopened.load();
      expect(reopened.words.map((word) => word.text).toList(), <String>['할머니']);

      await tester.pumpWidget(const SizedBox.shrink());
      final words = await pumpPad(tester, store: store);
      expect(find.widgetWithText(CustomWordChip, '할머니'), findsOneWidget);
      expect(words.words, hasLength(1));
    });

    testWidgets('X 를 누르면 내 단어에서 지운다', (tester) async {
      final words = await pumpPad(tester);
      await tester.enterText(find.byType(TextField), '지우');
      await tester.pump();
      await tester.tap(find.byKey(const ValueKey<String>('practice-save-word')));
      await settle(tester);
      expect(words.words, hasLength(1));

      final chip = find.widgetWithText(CustomWordChip, '지우');
      await tester.tap(
        find.descendant(of: chip, matching: find.byIcon(Icons.close_rounded)),
      );
      await settle(tester);

      expect(words.words, isEmpty);
      expect(find.widgetWithText(CustomWordChip, '지우'), findsNothing);
      expect(tester.takeException(), isNull);
    });

    testWidgets('같은 단어는 두 번 저장하지 않는다', (tester) async {
      final words = await pumpPad(tester);
      await tester.enterText(find.byType(TextField), '지우');
      await tester.pump();
      await tester.tap(find.byKey(const ValueKey<String>('practice-save-word')));
      await settle(tester);
      await tester.tap(find.byKey(const ValueKey<String>('practice-save-word')));
      await settle(tester);

      expect(words.words, hasLength(1));
      expect(find.text('이미 내 단어에 있어요'), findsOneWidget);
    });

    testWidgets('빈 글자는 저장하지 않고 이유를 알려 준다', (tester) async {
      final words = await pumpPad(tester);
      await tester.enterText(find.byType(TextField), '');
      await tester.pump();
      await tester.tap(find.byKey(const ValueKey<String>('practice-save-word')));
      await settle(tester);

      expect(words.words, isEmpty);
      expect(find.text('저장할 글자를 먼저 적어 주세요'), findsOneWidget);
    });

    testWidgets('폰 폭에서도 내 단어 저장 단추가 넘치지 않는다', (tester) async {
      await pumpPad(tester, size: const Size(390, 844));
      expect(
        find.byKey(const ValueKey<String>('practice-save-word')),
        findsOneWidget,
      );
      expect(tester.takeException(), isNull);
    });
  });

  group('낱말 놀이의 내 단어', () {
    Future<({ProgressManager manager, CustomWordManager words})> pumpApp(
      WidgetTester tester, {
      Size size = const Size(1280, 900),
    }) async {
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final manager = ProgressManager(store: MemoryProgressStore());
      await manager.load();
      final words = CustomWordManager(store: MemoryProgressStore());
      await words.load();
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.build(),
          home: TracingScreen(manager: manager, words: words),
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      return (manager: manager, words: words);
    }

    testWidgets('연습장에서 저장한 단어가 단어 놀이에도 나오고 골라서 따라 쓴다',
        (tester) async {
      final app = await pumpApp(tester);
      await app.words.add('할머니');
      await settle(tester);

      await tester.tap(find.text('단어'));
      await settle(tester);

      expect(find.text('내 단어'), findsOneWidget);
      final chip = find.widgetWithText(CustomWordChip, '할머니');
      expect(chip, findsOneWidget);

      await tester.tap(chip);
      await settle(tester);
      expect(find.text('할머니'), findsWidgets);
      expect(tester.takeException(), isNull);
    });

    testWidgets('단어 놀이에서도 새 내 단어를 저장할 수 있다', (tester) async {
      final app = await pumpApp(tester);
      await tester.tap(find.text('단어'));
      await settle(tester);

      await tester.tap(find.byIcon(Icons.add_circle_outline_rounded));
      await settle(tester);
      expect(find.text('내 단어 저장'), findsOneWidget);

      await tester.enterText(find.byType(TextField).last, '사랑해');
      await tester.pump();
      await tester.tap(find.byKey(const ValueKey<String>('custom-word-save')));
      await settle(tester);

      expect(app.words.words.map((word) => word.text), contains('사랑해'));
      expect(find.widgetWithText(CustomWordChip, '사랑해'), findsOneWidget);
    });
  });
}
