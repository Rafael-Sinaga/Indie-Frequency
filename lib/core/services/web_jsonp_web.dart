// ignore_for_file: deprecated_member_use, avoid_web_libraries_in_flutter

import 'dart:async';
import 'dart:html' as html;
import 'dart:js_interop';
import 'dart:js_interop_unsafe';

@JS('globalThis')
external JSObject get _globalThis;

int _callbackSequence = 0;

Future<Map<String, dynamic>?> fetchJsonp(Uri uri, Duration timeout) {
  final completer = Completer<Map<String, dynamic>?>();
  final callbackName =
      'indieFrequencyJsonp_${DateTime.now().microsecondsSinceEpoch}_${_callbackSequence++}';
  final requestUri = uri.replace(
    queryParameters: {
      ...uri.queryParameters,
      'output': 'jsonp',
      'callback': callbackName,
    },
  );
  final script = html.ScriptElement()
    ..async = true
    ..src = requestUri.toString();

  void cleanup() {
    script.remove();
    _globalThis.delete(callbackName.toJS);
  }

  final timer = Timer(timeout, () {
    if (completer.isCompleted) return;
    cleanup();
    completer.complete(null);
  });

  _globalThis.setProperty(
    callbackName.toJS,
    ((JSAny? value) {
      if (completer.isCompleted) return;
      timer.cancel();
      cleanup();
      final converted = value.dartify();
      completer.complete(
        converted is Map ? Map<String, dynamic>.from(converted) : null,
      );
    }).toJS,
  );
  script.onError.listen((_) {
    if (completer.isCompleted) return;
    timer.cancel();
    cleanup();
    completer.complete(null);
  });
  html.document.head?.append(script);
  return completer.future;
}

Future<List<dynamic>?> fetchJsonpList(Uri uri, Duration timeout) {
  final completer = Completer<List<dynamic>?>();
  final callbackName =
      'indieFrequencyJsonp_${DateTime.now().microsecondsSinceEpoch}_${_callbackSequence++}';
  final requestUri = uri.replace(
    queryParameters: {...uri.queryParameters, 'callback': callbackName},
  );
  final script = html.ScriptElement()
    ..async = true
    ..src = requestUri.toString();

  void cleanup() {
    script.remove();
    _globalThis.delete(callbackName.toJS);
  }

  final timer = Timer(timeout, () {
    if (completer.isCompleted) return;
    cleanup();
    completer.complete(null);
  });
  _globalThis.setProperty(
    callbackName.toJS,
    ((JSAny? value) {
      if (completer.isCompleted) return;
      timer.cancel();
      cleanup();
      final converted = value.dartify();
      completer.complete(
        converted is List ? List<dynamic>.from(converted) : null,
      );
    }).toJS,
  );
  script.onError.listen((_) {
    if (completer.isCompleted) return;
    timer.cancel();
    cleanup();
    completer.complete(null);
  });
  html.document.head?.append(script);
  return completer.future;
}
