// 연습장·낱말 크기 조절 화면 스크린샷(골든 이미지) 생성용 스크립트.
//
//   flutter test tool/screenshots/practice_shots_test.dart --update-goldens
//
// 로 실행하면 tool/screenshots/goldens/ 아래에 PNG 가 만들어집니다.
// (일반 `flutter test` 대상이 되지 않도록 test/ 밖에 두었습니다.)
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kids_trace_app/data/practice_input.dart';
import 'package:kids_trace_app/screens/tracing_screen.dart';
import 'package:kids_trace_app/services/progress_manager.dart';
import 'package:kids_trace_app/services/progress_store_base.dart';
import 'package:kids_trace_app/theme/app_theme.dart';
import 'package:kids_trace_app/widgets/korean_word_view.dart';

const String koreanFont = '/usr/share/fonts/pickle-hwp/NotoSansCJKkr-Regular.otf';
const String emojiFont = '/usr/share/fonts/truetype/noto/NotoColorEmoji.ttf';
const String iconFont =
    '/workspace/sdk/flutter/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf';

Future<void> _loadFont(String family, String path) async {
  final bytes = await File(path).readAsBytes();
  final loader = FontLoader(family)
    ..addFont(Future<ByteData>.value(ByteData.view(bytes.buffer)));
  await loader.load();
}

void main() {
  setUpAll(() async {
    await _loadFont('Roboto', koreanFont);
    await _loadFont('Noto Color Emoji', emojiFont);
    await _loadFont('MaterialIcons', iconFont);
  });

  Future<void> pump(
    WidgetTester tester,
    Size size, {
    double ratio = 1.5,
    String input = '가나다',
  }) async {
    tester.view.physicalSize = Size(size.width * ratio, size.height * ratio);
    tester.view.devicePixelRatio = ratio;
    addTearDown(tester.view.reset);
    PracticeInput.lastInput = input;
    final manager = ProgressManager(store: MemoryProgressStore());
    await manager.load();
    final theme = AppTheme.build();
    await tester.pumpWidget(
      MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: theme.copyWith(
          textTheme: theme.textTheme.apply(
            fontFamily: 'Roboto',
            fontFamilyFallback: const <String>['Noto Color Emoji'],
          ),
        ),
        home: TracingScreen(manager: manager),
      ),
    );
    await tester.pump(const Duration(milliseconds: 900));
  }

  Future<void> openPractice(WidgetTester tester) async {
    await tester.tap(find.byKey(const ValueKey<String>('practice-pad-button')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
  }

  testWidgets('26 연습장 (태블릿)', (tester) async {
    await pump(tester, const Size(1280, 800));
    await openPractice(tester);
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('goldens/26-practice-pad.png'),
    );
  });

  testWidgets('27 연습장 (폰, 사과)', (tester) async {
    await pump(tester, const Size(390, 844), ratio: 2, input: '사과');
    await openPractice(tester);
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('goldens/27-practice-pad-phone.png'),
    );
  });

  testWidgets('28 낱말 바탕글자 크게', (tester) async {
    await pump(tester, const Size(1280, 800));
    await tester.tap(find.text('단어'));
    await tester.pump(const Duration(milliseconds: 400));
    await tester.tap(find.descendant(
      of: find.byType(GuideSizeControl),
      matching: find.text('크게'),
    ));
    await tester.pump(const Duration(milliseconds: 400));
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('goldens/28-word-guide-large.png'),
    );
  });
}
