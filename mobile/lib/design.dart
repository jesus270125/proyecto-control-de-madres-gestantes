import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import 'language.dart';
import 'reading.dart';
export 'reading.dart';

const wine = Color(0xFF7B1E3A);
const ink = Color(0xFF5E142B);
const rose = Color(0xFFF4E4E9);
const cream = Color(0xFFF7ECCD);
const background = Color(0xFFFFF9F7);
const urgentRed = Color(0xFFB9252D);
const minTextScale = .9;
const maxTextScale = 1.3;
final textScale = ValueNotifier<double>(1);
final navigationTab = ValueNotifier<int>(0);

Widget art(String id, {double size = 28}) => SvgPicture.asset(
  'assets/figma/$id.svg',
  width: size,
  height: size,
  fit: BoxFit.contain,
);

class BrandBar extends StatelessWidget implements PreferredSizeWidget {
  const BrandBar({super.key, this.onBack, this.pattern = false});
  final VoidCallback? onBack;
  final bool pattern;
  @override
  Size get preferredSize => const Size.fromHeight(64);
  @override
  Widget build(BuildContext context) => AppBar(
    automaticallyImplyLeading: false,
    backgroundColor: wine,
    foregroundColor: Colors.white,
    toolbarHeight: 56,
    centerTitle: true,
    leading: onBack != null || Navigator.canPop(context)
        ? IconButton(
            onPressed: onBack ?? () => Navigator.maybePop(context),
            tooltip: tr(context, 'Volver'),
            icon: art('b52c2', size: 24),
          )
        : null,
    title: const Text(
      'RIMAYKULLAYKI',
      style: TextStyle(
        fontSize: 16,
        letterSpacing: .5,
        fontWeight: FontWeight.w800,
      ),
    ),
    actions: [
      ListenableBuilder(
        listenable: Listenable.merge([Voice.active, Voice.paused]),
        builder: (context, _) {
          final playing = Voice.active.value;
          final paused = Voice.paused.value;
          return Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (playing || paused)
                IconButton(
                  tooltip: tr(context, 'Repetir lectura'),
                  onPressed: () => ReadingScaffold.read(context),
                  icon: const Icon(Icons.replay),
                ),
              IconButton(
                tooltip: tr(
                  context,
                  playing
                      ? 'Pausar lectura'
                      : paused
                      ? 'Continuar lectura'
                      : 'Leer pantalla',
                ),
                onPressed: () {
                  if (playing) {
                    Voice.pause();
                  } else if (paused) {
                    Voice.resume(context);
                  } else {
                    ReadingScaffold.read(context);
                  }
                },
                icon: playing
                    ? const Icon(Icons.pause)
                    : paused
                    ? const Icon(Icons.play_arrow)
                    : art('ea311', size: 27),
              ),
            ],
          );
        },
      ),
    ],
    bottom: PreferredSize(
      preferredSize: const Size.fromHeight(8),
      child: SizedBox(
        height: 8,
        child: pattern
            ? Row(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: List.generate(
                  18,
                  (i) => art(i % 3 == 0 ? 'febe8' : '091ba', size: 8),
                ),
              )
            : null,
      ),
    ),
  );
}

class RoundedCard extends StatelessWidget {
  const RoundedCard({
    super.key,
    required this.child,
    this.color = Colors.white,
    this.padding = const EdgeInsets.all(16),
    this.onTap,
    this.borderColor,
  });
  final Widget child;
  final Color color;
  final EdgeInsets padding;
  final VoidCallback? onTap;
  final Color? borderColor;
  @override
  Widget build(BuildContext context) => Card(
    color: color,
    elevation: 0,
    margin: EdgeInsets.zero,
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(16),
      side: borderColor == null
          ? BorderSide.none
          : BorderSide(color: borderColor!),
    ),
    child: InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Padding(padding: padding, child: child),
    ),
  );
}

class PrimaryButton extends StatelessWidget {
  const PrimaryButton(
    this.text, {
    super.key,
    required this.onPressed,
    this.secondary = false,
    this.icon,
    this.color,
  });
  final String text;
  final VoidCallback? onPressed;
  final bool secondary;
  final Widget? icon;
  final Color? color;
  @override
  Widget build(BuildContext context) => SizedBox(
    width: double.infinity,
    child: FilledButton(
      onPressed: onPressed,
      style: FilledButton.styleFrom(
        backgroundColor: color ?? (secondary ? rose : wine),
        foregroundColor: secondary ? ink : Colors.white,
        minimumSize: const Size(0, 56),
        padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 16),
        tapTargetSize: MaterialTapTargetSize.padded,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          if (icon != null) ...[icon!, const SizedBox(width: 10)],
          Flexible(
            child: AppText(
              text,
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
            ),
          ),
        ],
      ),
    ),
  );
}

class SectionTitle extends StatelessWidget {
  const SectionTitle(this.text, {super.key});
  final String text;
  @override
  Widget build(BuildContext context) => AppText(
    text,
    style: const TextStyle(
      fontSize: 24,
      fontWeight: FontWeight.w800,
      color: ink,
      height: 1.2,
    ),
  );
}

class ListenButton extends StatelessWidget {
  const ListenButton(this.text, {super.key, this.details = const []});
  final String text;
  final List<String> details;
  @override
  Widget build(BuildContext context) => IconButton(
    onPressed: () => Voice.read(
      context,
      [text, ...details].map((line) => tr(context, line)).toList(),
    ),
    tooltip: tr(context, 'Escuchar'),
    icon: const Icon(Icons.volume_up_outlined, color: wine),
  );
}

class FigNavigation extends StatelessWidget {
  const FigNavigation({super.key, required this.selected, this.onSelected});
  final int selected;
  final ValueChanged<int>? onSelected;
  void open(BuildContext context, int index) {
    if (onSelected != null) {
      onSelected!(index);
      return;
    }
    navigationTab.value = index;
    Navigator.of(context).popUntil((route) => route.isFirst);
  }

  @override
  Widget build(BuildContext context) {
    final items = [
      ('Inicio', selected == 0 ? 'b0b91' : '1a92d'),
      ('Controles', selected == 1 ? 'dc844' : '7138c'),
      ('Alertas', '6379c'),
      ('Ajustes', 'ad59c'),
    ];
    return Material(
      color: Colors.white,
      child: DecoratedBox(
        decoration: const BoxDecoration(
          border: Border(top: BorderSide(color: rose)),
        ),
        child: SafeArea(
          top: false,
          child: SizedBox(
            height:
                72.0 +
                (MediaQuery.textScalerOf(context).scale(12) - 12)
                        .clamp(0, 24)
                        .toDouble() *
                    4,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
              child: Row(
                children: [
                  for (var index = 0; index < items.length; index++)
                    Expanded(
                      child: Semantics(
                        selected: index == selected,
                        button: true,
                        child: InkWell(
                          onTap: () => open(context, index),
                          borderRadius: BorderRadius.circular(16),
                          child: Ink(
                            decoration: BoxDecoration(
                              color: index == selected ? rose : Colors.white,
                              borderRadius: BorderRadius.circular(16),
                            ),
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                art(items[index].$2, size: 24),
                                const SizedBox(height: 3),
                                AppText(
                                  items[index].$1,
                                  textAlign: TextAlign.center,
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: index == selected
                                        ? wine
                                        : const Color(0xFF6B6B6B),
                                    fontWeight: index == selected
                                        ? FontWeight.w800
                                        : FontWeight.w600,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
