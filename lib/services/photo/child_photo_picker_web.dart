import 'dart:async';
import 'dart:js_interop';
import 'dart:js_interop_unsafe';

import 'child_photo_picker_base.dart';

/// 브라우저의 기본 기능만 써서 아이 사진을 고르고 줄인다. 외부 라이브러리를 쓰지 않는다.
///
/// ① 숨은 `<input type="file" accept="image/*">` 를 눌러 사진을 고르게 하고
/// ② 고른 사진의 가운데를 정사각형으로 잘라
/// ③ 160×160 JPEG(품질 0.82, 필요하면 더 낮게)로 다시 그려 data URL 로 돌려준다.
///
/// 12MP 아이폰 사진도 10~25KB 로 줄어서 계정 문서에 진도와 함께 실린다.

const int _targetSide = 160;

/// 이보다 길면(≈30KB) 품질을 낮춰 한 번 더 그린다.
const int _maxDataUrlLength = 40000;
const List<double> _qualitySteps = <double>[0.82, 0.62, 0.45];

@JS('document')
external JSObject get _document;

@JS('URL')
external JSObject get _urlObject;

@JS('Image')
external JSFunction get _imageConstructor;

bool get isChildPhotoPickSupportedOnPlatform => true;

Future<ChildPhotoPick> pickChildPhotoOnPlatform() async {
  JSObject? input;
  try {
    final created =
        _document.callMethod<JSObject>('createElement'.toJS, 'input'.toJS);
    input = created;
    created.setProperty('type'.toJS, 'file'.toJS);
    created.setProperty('accept'.toJS, 'image/*'.toJS);
    // 화면에는 보이지 않게 두되, 그리기는 되도록 화면 밖에 놓는다.
    created.setProperty(
      'style'.toJS,
      JSObject()
        ..setProperty('position'.toJS, 'fixed'.toJS)
        ..setProperty('left'.toJS, '-10000px'.toJS)
        ..setProperty('top'.toJS, '0'.toJS)
        ..setProperty('width'.toJS, '1px'.toJS)
        ..setProperty('height'.toJS, '1px'.toJS)
        ..setProperty('opacity'.toJS, '0'.toJS),
    );
    final body = _document.getProperty<JSObject?>('body'.toJS);
    body?.callMethod<JSAny?>('appendChild'.toJS, created);

    final file = await _chooseFile(created);
    if (file == null) return const ChildPhotoPick.cancelled();
    final dataUrl = await _shrinkToDataUrl(file);
    if (dataUrl == null) return const ChildPhotoPick.failed();
    return ChildPhotoPick.picked(dataUrl);
  } catch (_) {
    return const ChildPhotoPick.failed();
  } finally {
    final box = input;
    if (box != null) {
      try {
        _document
            .getProperty<JSObject?>('body'.toJS)
            ?.callMethod<JSAny?>('removeChild'.toJS, box);
      } catch (_) {
        // 사진 고르기 창을 정리하지 못해도 결과에는 영향이 없다.
      }
    }
  }
}

/// 사진을 고를 때까지 기다린다. 고르지 않고 닫으면 null.
///
/// 브라우저는 고른 뒤 `change`, 그냥 닫으면 `cancel` 을 보낸다. 둘 다 오지 않는
/// 경우에만 3분 뒤에 그만 기다린다 (사진을 고르는 중에 먼저 포기하지 않도록).
Future<JSObject?> _chooseFile(JSObject input) {
  final completer = Completer<JSObject?>();
  late final JSAny onChange;
  late final JSAny onCancel;
  Timer? giveUp;

  JSObject? firstFile() {
    final files = input.getProperty<JSAny?>('files'.toJS);
    if (files.isA<JSObject>()) {
      final list = files as JSObject;
      final length =
          list.getProperty<JSNumber?>('length'.toJS)?.toDartInt ?? 0;
      if (length > 0) {
        return list.callMethod<JSObject?>('item'.toJS, 0.toJS);
      }
    }
    return null;
  }

  void finish(JSObject? file) {
    if (completer.isCompleted) return;
    giveUp?.cancel();
    input.callMethod<JSAny?>('removeEventListener'.toJS, 'change'.toJS, onChange);
    input.callMethod<JSAny?>('removeEventListener'.toJS, 'cancel'.toJS, onCancel);
    completer.complete(file);
  }

  onChange = ((JSAny? event) => finish(firstFile())).toJS;
  onCancel = ((JSAny? event) => finish(null)).toJS;
  giveUp = Timer(const Duration(minutes: 3), () => finish(null));

  input.callMethod<JSAny?>('addEventListener'.toJS, 'change'.toJS, onChange);
  input.callMethod<JSAny?>('addEventListener'.toJS, 'cancel'.toJS, onCancel);
  input.callMethod<JSAny?>('click'.toJS);
  return completer.future;
}

/// 고른 파일을 160×160 JPEG data URL 로 줄인다. 읽지 못하면 null.
Future<String?> _shrinkToDataUrl(JSObject file) async {
  final url =
      _urlObject.callMethod<JSString>('createObjectURL'.toJS, file).toDart;
  try {
    final image = _imageConstructor.callAsConstructor<JSObject>();
    final loaded = Completer<bool>();
    image.callMethod<JSAny?>(
      'addEventListener'.toJS,
      'load'.toJS,
      ((JSAny? event) {
        if (!loaded.isCompleted) loaded.complete(true);
      }).toJS,
    );
    image.callMethod<JSAny?>(
      'addEventListener'.toJS,
      'error'.toJS,
      ((JSAny? event) {
        if (!loaded.isCompleted) loaded.complete(false);
      }).toJS,
    );
    image.setProperty('src'.toJS, url.toJS);
    final decoded = await loaded.future.timeout(
      const Duration(seconds: 20),
      onTimeout: () => false,
    );
    if (!decoded) return null;

    final width =
        image.getProperty<JSNumber?>('naturalWidth'.toJS)?.toDartInt ?? 0;
    final height =
        image.getProperty<JSNumber?>('naturalHeight'.toJS)?.toDartInt ?? 0;
    if (width <= 0 || height <= 0) return null;
    final side = width < height ? width : height;
    final left = (width - side) ~/ 2;
    final top = (height - side) ~/ 2;

    final canvas =
        _document.callMethod<JSObject>('createElement'.toJS, 'canvas'.toJS);
    canvas.setProperty('width'.toJS, _targetSide.toJS);
    canvas.setProperty('height'.toJS, _targetSide.toJS);
    final context = canvas.callMethod<JSObject?>('getContext'.toJS, '2d'.toJS);
    if (context == null) return null;
    context.callMethodVarArgs<JSAny?>('drawImage'.toJS, <JSAny?>[
      image,
      left.toJS,
      top.toJS,
      side.toJS,
      side.toJS,
      0.toJS,
      0.toJS,
      _targetSide.toJS,
      _targetSide.toJS,
    ]);

    String? best;
    for (final quality in _qualitySteps) {
      final dataUrl = canvas
          .callMethod<JSString>(
            'toDataURL'.toJS,
            'image/jpeg'.toJS,
            quality.toJS,
          )
          .toDart;
      if (!dataUrl.startsWith('data:image/')) return null;
      best = dataUrl;
      if (dataUrl.length <= _maxDataUrlLength) break;
    }
    return best;
  } finally {
    try {
      _urlObject.callMethod<JSAny?>('revokeObjectURL'.toJS, url.toJS);
    } catch (_) {
      // 주소 정리에 실패해도 사진은 이미 만들었다.
    }
  }
}
