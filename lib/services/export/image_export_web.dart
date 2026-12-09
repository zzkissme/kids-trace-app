import 'dart:js_interop';
import 'dart:js_interop_unsafe';
import 'dart:typed_data';

import 'image_export_base.dart';

/// 브라우저의 기본 기능만 써서 PNG 를 내려받거나 공유한다.
/// 외부 라이브러리를 쓰지 않는다.

@JS('Blob')
external JSFunction get _blobConstructor;

@JS('File')
external JSFunction get _fileConstructor;

@JS('URL')
external JSObject get _urlObject;

@JS('navigator')
external JSObject get _navigator;

@JS('document')
external JSObject get _document;

/// `new Blob([bytes], {type: 'image/png'})`
JSObject _pngBlob(Uint8List bytes) {
  final options = JSObject()..setProperty('type'.toJS, 'image/png'.toJS);
  return _blobConstructor.callAsConstructorVarArgs<JSObject>(<JSAny?>[
    <JSAny?>[bytes.toJS].toJS,
    options,
  ]);
}

Future<ImageExportOutcome> saveImageOnPlatform(
  Uint8List bytes,
  String fileName,
) async {
  try {
    final blob = _pngBlob(bytes);
    final url =
        _urlObject.callMethod<JSString>('createObjectURL'.toJS, blob).toDart;
    final anchor =
        _document.callMethod<JSObject>('createElement'.toJS, 'a'.toJS);
    anchor.setProperty('href'.toJS, url.toJS);
    anchor.setProperty('download'.toJS, fileName.toJS);
    anchor.setProperty('rel'.toJS, 'noopener'.toJS);
    anchor.setProperty(
      'style'.toJS,
      JSObject()..setProperty('display'.toJS, 'none'.toJS),
    );
    final body = _document['body'] as JSObject?;
    body?.callMethod<JSAny?>('appendChild'.toJS, anchor);
    anchor.callMethod<JSAny?>('click'.toJS);

    // 내려받기가 시작될 틈을 준 뒤에 정리한다.
    Future<void>.delayed(const Duration(seconds: 4), () {
      try {
        _urlObject.callMethod<JSAny?>('revokeObjectURL'.toJS, url.toJS);
        body?.callMethod<JSAny?>('removeChild'.toJS, anchor);
      } catch (_) {
        // 정리에 실패해도 저장은 이미 끝났다.
      }
    });
    return ImageExportOutcome.done;
  } catch (_) {
    return ImageExportOutcome.failed;
  }
}

Future<ImageExportOutcome> shareImageOnPlatform(
  Uint8List bytes,
  String fileName,
  String title,
  String? text,
) async {
  try {
    // 파일 공유는 지원하지 않는 브라우저가 많다 (데스크톱 등).
    if (_navigator['canShare'] == null) {
      return ImageExportOutcome.unsupported;
    }
    final blob = _pngBlob(bytes);
    final fileOptions = JSObject()..setProperty('type'.toJS, 'image/png'.toJS);
    final file = _fileConstructor.callAsConstructorVarArgs<JSObject>(<JSAny?>[
      <JSAny?>[blob].toJS,
      fileName.toJS,
      fileOptions,
    ]);
    final data = JSObject()
      ..setProperty('files'.toJS, <JSAny?>[file].toJS)
      ..setProperty('title'.toJS, title.toJS);
    if (text != null && text.isNotEmpty) {
      data.setProperty('text'.toJS, text.toJS);
    }
    final canShare =
        _navigator.callMethod<JSBoolean>('canShare'.toJS, data).toDart;
    if (!canShare) return ImageExportOutcome.unsupported;

    final promise =
        _navigator.callMethod<JSPromise<JSAny?>>('share'.toJS, data);
    // 공유 창을 사용자가 그냥 닫은 것(AbortError)과 진짜 실패를 구분한다.
    final guarded = promise.callMethod<JSPromise<JSAny?>>(
      'catch'.toJS,
      ((JSAny? error) => _jsErrorName(error).toJS).toJS,
    );
    final result = await guarded.toDart;
    if (result.isA<JSString>()) {
      final name = (result as JSString).toDart;
      if (name == 'AbortError') return ImageExportOutcome.cancelled;
      return ImageExportOutcome.failed;
    }
    return ImageExportOutcome.done;
  } catch (_) {
    return ImageExportOutcome.failed;
  }
}

/// 자바스크립트 오류 객체의 `name` (없으면 빈 문자열)
String _jsErrorName(JSAny? error) {
  if (error.isA<JSObject>()) {
    final name = (error as JSObject).getProperty<JSAny?>('name'.toJS);
    if (name.isA<JSString>()) return (name as JSString).toDart;
  }
  return '';
}
