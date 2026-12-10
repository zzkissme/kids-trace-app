import 'cloud_api.dart';

/// 클라우드를 쓸 수 없는 환경(테스트·네이티브) — 기기 저장만 쓴다.
CloudClient? createPlatformCloudClient() => null;
