import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_tts/flutter_tts.dart';

import 'language.dart';
import 'quechua.dart';

final voiceVolume = ValueNotifier<double>(1);

class Voice {
  static final _tts = FlutterTts();
  static const _audio = MethodChannel('rimaykullayki/quechua');
  static final active = ValueNotifier<bool>(false);
  static final paused = ValueNotifier<bool>(false);
  static List<(String, String?)> _queue = [];
  static int _position = 0;
  static int _request = 0;
  static Future<void> _stopping = Future.value();

  static Future<void> _stopTts() async {
    try {
      await _tts.stop();
    } catch (_) {}
  }

  static Future<void> _stopClips() async {
    try {
      await _audio.invokeMethod<void>('stop');
    } catch (_) {}
  }

  static Future<void> _stopEngines() =>
      _stopping = Future.wait<void>([_stopTts(), _stopClips()]).then((_) {});

  static Future<void> stop() {
    _request++;
    active.value = false;
    paused.value = false;
    _queue = [];
    _position = 0;
    return _stopEngines();
  }

  static Future<void> pause() {
    if (!active.value) return Future.value();
    _request++;
    active.value = false;
    paused.value = true;
    return _stopEngines();
  }

  static Future<void> resume(BuildContext context) => _play(context, _stopping);

  static Future<void> speak(BuildContext context, String text) =>
      read(context, [tr(context, text)]);

  static Future<void> readQuechua(BuildContext context, String text) =>
      read(context, [text], quechuaOverride: true);

  static Future<void> read(
    BuildContext context,
    List<String> phrases, {
    bool? quechuaOverride,
  }) {
    final local = quechuaOverride ?? inQuechua(context);
    final stopping = stop();
    final speech = local ? phrases.expand(quechuaSpeechParts) : phrases;
    _queue = [
      for (final phrase in speech)
        if (phrase.trim().isNotEmpty)
          (phrase, local ? quechuaAudioKey(phrase) : null),
    ];
    return _play(context, stopping);
  }

  static Future<void> _play(BuildContext context, Future<void> stopping) async {
    if (_queue.isEmpty) return;
    final request = ++_request;
    paused.value = false;
    active.value = true;
    await stopping;
    if (request != _request || !context.mounted) return;
    try {
      var ttsReady = false;
      while (_position < _queue.length && request == _request) {
        final (phrase, clip) = _queue[_position];
        if (clip != null) {
          final finished = await _audio.invokeMethod<bool>('play', {
            'id': clip,
            'volume': voiceVolume.value,
          });
          if (finished == false) break;
        } else {
          if (!ttsReady) {
            await _tts.awaitSpeakCompletion(true);
            await _tts.setLanguage('es-PE');
            await _tts.setSpeechRate(.43);
            await _tts.setVolume(voiceVolume.value);
            ttsReady = true;
          }
          if (request != _request) break;
          await _tts.speak(phrase);
        }
        if (request == _request) _position++;
      }
    } catch (_) {
      if (context.mounted && request == _request) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: AppText('No se pudo reproducir el audio.')),
        );
      }
    } finally {
      if (request == _request) active.value = false;
    }
  }
}

class ReadAs extends StatelessWidget {
  const ReadAs({super.key, required this.phrases, required this.child});
  final List<String> phrases;
  final Widget child;

  @override
  Widget build(BuildContext context) => Semantics(
    label: phrases.join('. '),
    excludeSemantics: true,
    child: child,
  );
}

class StopReadingOnNavigation extends NavigatorObserver {
  @override
  void didPush(Route<dynamic> route, Route<dynamic>? previousRoute) =>
      Voice.stop();
  @override
  void didPop(Route<dynamic> route, Route<dynamic>? previousRoute) =>
      Voice.stop();
  @override
  void didReplace({Route<dynamic>? newRoute, Route<dynamic>? oldRoute}) =>
      Voice.stop();
}

class ReadingScaffold extends StatefulWidget {
  const ReadingScaffold({
    super.key,
    this.appBar,
    this.body,
    this.bottomNavigationBar,
  });
  final PreferredSizeWidget? appBar;
  final Widget? body;
  final Widget? bottomNavigationBar;

  static void read(BuildContext context) =>
      context.findAncestorStateOfType<_ReadingScaffoldState>()?.read();

  @override
  State<ReadingScaffold> createState() => _ReadingScaffoldState();
}

class _ReadingScaffoldState extends State<ReadingScaffold> {
  final _body = GlobalKey();
  final _navigation = GlobalKey();

  Iterable<String> _contents(BuildContext? root) sync* {
    if (root == null) return;
    final stack = <Element>[root as Element];
    while (stack.isNotEmpty) {
      final element = stack.removeLast();
      final child = element.widget;
      if (child is Offstage && child.offstage) continue;
      if (child is ReadAs) {
        yield* child.phrases;
        continue;
      }
      if (child is Text) {
        final text = child.data ?? child.textSpan?.toPlainText() ?? '';
        if (text.trim().isNotEmpty) yield text;
        continue;
      }
      if (child is EditableText) {
        if (child.controller.text.isNotEmpty && !child.obscureText)
          yield child.controller.text;
        continue;
      }
      if (child is NavigationDestination) {
        yield child.label;
        continue;
      }
      final children = <Element>[];
      element.visitChildElements(children.add);
      stack.addAll(children.reversed);
    }
  }

  void read() {
    Voice.read(context, [
      ..._contents(_body.currentContext),
      ..._contents(_navigation.currentContext),
    ]);
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: widget.appBar,
    body: KeyedSubtree(
      key: _body,
      child: widget.body ?? const SizedBox.shrink(),
    ),
    bottomNavigationBar: widget.bottomNavigationBar == null
        ? null
        : KeyedSubtree(key: _navigation, child: widget.bottomNavigationBar!),
  );
}

// Mount the full contents of these short screens so playback includes rows below the fold.
class ScreenList extends StatelessWidget {
  const ScreenList({super.key, required this.children, this.padding});
  final List<Widget> children;
  final EdgeInsets? padding;

  @override
  Widget build(BuildContext context) => SingleChildScrollView(
    padding: padding,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: children,
    ),
  );
}
