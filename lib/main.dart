import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'screens/tracing_screen.dart';
import 'services/cloud/cloud_client.dart';
import 'services/cloud/sync_controller.dart';
import 'services/custom_words.dart';
import 'services/pen_mode.dart';
import 'services/progress_manager.dart';
import 'theme/app_theme.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  SystemChrome.setPreferredOrientations(const <DeviceOrientation>[
    DeviceOrientation.landscapeLeft,
    DeviceOrientation.landscapeRight,
    DeviceOrientation.portraitUp,
  ]);
  runApp(const KidsTraceApp());
}

class KidsTraceApp extends StatefulWidget {
  const KidsTraceApp({super.key});

  @override
  State<KidsTraceApp> createState() => _KidsTraceAppState();
}

class _KidsTraceAppState extends State<KidsTraceApp> {
  late final ProgressManager _manager;
  late final CustomWordManager _words;
  late final SyncController _sync;
  late final PenMode _penMode;

  @override
  void initState() {
    super.initState();
    _manager = ProgressManager();
    _words = CustomWordManager();
    _penMode = PenMode();
    _sync = SyncController(
      progress: _manager,
      words: _words,
      client: createCloudClient(),
    );
    _boot();
  }

  /// 기기에 저장된 진도·내 단어·펜 설정을 먼저 읽고, 이어서 클라우드(로그인)를 연다.
  Future<void> _boot() async {
    await Future.wait(<Future<void>>[
      _manager.load(),
      _words.load(),
      _penMode.load(),
    ]);
    if (!mounted) return;
    await _sync.start();
  }

  @override
  void dispose() {
    _sync.dispose();
    _penMode.dispose();
    _words.dispose();
    _manager.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // 펜 전용(손바닥 무시) 설정을 모든 판과 위쪽 막대가 함께 본다.
    return PenModeScope(
      mode: _penMode,
      child: MaterialApp(
        title: '따라쓰기 놀이터',
        debugShowCheckedModeBanner: false,
        theme: AppTheme.build(),
        builder: (context, child) {
          return MediaQuery.withClampedTextScaling(
            maxScaleFactor: 1.25,
            child: child ?? const SizedBox.shrink(),
          );
        },
        home: AnimatedBuilder(
          animation: _manager,
          builder: (context, _) {
            if (!_manager.isLoaded) {
              return const _SplashScreen();
            }
            return TracingScreen(
              manager: _manager,
              words: _words,
              sync: _sync,
            );
          },
        ),
      ),
    );
  }
}

class _SplashScreen extends StatelessWidget {
  const _SplashScreen();

  @override
  Widget build(BuildContext context) {
    return const Scaffold(
      body: DecoratedBox(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: <Color>[AppTheme.cream, AppTheme.mint, AppTheme.sky],
          ),
        ),
        child: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              Icon(Icons.gesture_rounded, size: 64, color: AppTheme.coral),
              SizedBox(height: 14),
              Text(
                '따라쓰기 놀이터',
                style: TextStyle(
                  fontSize: 26,
                  fontWeight: FontWeight.w900,
                  color: AppTheme.navy,
                ),
              ),
              SizedBox(height: 16),
              SizedBox(
                width: 28,
                height: 28,
                child: CircularProgressIndicator(strokeWidth: 3),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
