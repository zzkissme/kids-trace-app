import 'speech_engine.dart';

/// 웹이 아닌 플랫폼(테스트·데스크톱)의 기본 엔진.
///
/// 안드로이드 앱을 빌드할 때는 이 파일 대신 flutter_tts 구현을 연결하면 된다.
SpeechEngine createPlatformSpeechEngine() => const SilentSpeechEngine();
