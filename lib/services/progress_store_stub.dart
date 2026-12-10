import 'progress_store_base.dart';

/// 클라우드를 쓸 수 없거나 저장소가 없는 환경 — 메모리에만 둔다.
ProgressStore createPlatformProgressStore({String key = defaultProgressKey}) =>
    MemoryProgressStore();
