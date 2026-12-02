import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'screens/tracing_screen.dart';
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

  @override
  void initState() {
    super.initState();
    _manager = ProgressManager();
    _manager.load();
  }

  @override
  void dispose() {
    _manager.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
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
          return TracingScreen(manager: _manager);
        },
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
