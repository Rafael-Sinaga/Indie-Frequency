// ignore_for_file: deprecated_member_use, avoid_web_libraries_in_flutter

import 'dart:html' as html;
import 'dart:js_interop';
import 'dart:ui_web' as ui;

import 'package:flutter/widgets.dart';

@JS('turnstile.render')
external JSString _renderTurnstile(
  JSObject container,
  _TurnstileOptions options,
);

@JS()
@anonymous
@staticInterop
class _TurnstileOptions {
  external factory _TurnstileOptions({
    required String sitekey,
    required JSFunction callback,
  });
}

class TurnstileChallenge extends StatefulWidget {
  const TurnstileChallenge({
    required this.siteKey,
    required this.onVerified,
    super.key,
  });
  final String siteKey;
  final ValueChanged<String> onVerified;
  @override
  State<TurnstileChallenge> createState() => _TurnstileChallengeState();
}

class _TurnstileChallengeState extends State<TurnstileChallenge> {
  static int _nextId = 0;
  late final String _viewType;
  late final String _elementId;

  @override
  void initState() {
    super.initState();
    final id = _nextId++;
    _viewType = 'turnstile-challenge-$id';
    _elementId = 'turnstile-element-$id';
    ui.platformViewRegistry.registerViewFactory(_viewType, (int _) {
      final container = html.DivElement()
        ..id = _elementId
        ..style.width = '100%'
        ..style.minHeight = '70px';
      _loadWidget(container);
      return container;
    });
  }

  void _loadWidget(html.DivElement container) {
    final script = html.ScriptElement()
      ..src =
          'https://challenges.cloudflare.com/turnstile/v0/api.js?render=explicit'
      ..async = true
      ..defer = true;
    script.onLoad.listen((_) {
      if (container.isConnected != true) return;
      final callback = ((JSString token) {
        final value = token.toDart;
        if (mounted && value.isNotEmpty) widget.onVerified(value);
      }).toJS;
      _renderTurnstile(
        container as JSObject,
        _TurnstileOptions(sitekey: widget.siteKey, callback: callback),
      );
    });
    html.document.head?.append(script);
  }

  @override
  Widget build(BuildContext context) =>
      SizedBox(height: 80, child: HtmlElementView(viewType: _viewType));
}
