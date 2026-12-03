import 'package:flutter/material.dart';

import 'data/local_repository.dart';
import 'quechua.dart';

final useQuechua = ValueNotifier<bool>(false);

Future<void> loadLanguage(LocalRepository repository) async {
  useQuechua.value =
      repository is SettingsRepository &&
      await (repository as SettingsRepository).getSetting('language') == 'qve';
}

Future<void> setLanguage(LocalRepository repository, bool enabled) async {
  if (repository is SettingsRepository) {
    await (repository as SettingsRepository).saveSetting(
      'language',
      enabled ? 'qve' : 'es',
    );
  }
  useQuechua.value = enabled;
}

class AppLanguage extends InheritedNotifier<ValueNotifier<bool>> {
  AppLanguage({super.key, required super.child}) : super(notifier: useQuechua);
}

bool inQuechua(BuildContext context) =>
    context
        .dependOnInheritedWidgetOfExactType<AppLanguage>()
        ?.notifier
        ?.value ??
    false;

String tr(BuildContext context, String text) =>
    inQuechua(context) ? quechua(text) : text;

class AppText extends StatelessWidget {
  const AppText(
    this.data, {
    super.key,
    this.style,
    this.textAlign,
    this.maxLines,
    this.overflow,
  });
  final String data;
  final TextStyle? style;
  final TextAlign? textAlign;
  final int? maxLines;
  final TextOverflow? overflow;

  @override
  Widget build(BuildContext context) => Text(
    tr(context, data),
    style: style,
    textAlign: textAlign,
    maxLines: maxLines,
    overflow: overflow,
  );
}
