import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../data/game_snapshot.dart';
import '../../data/providers.dart';
import '../theme.dart';

/// White rounded card with the soft shadow of the mock-ups.
class AppCard extends StatelessWidget {
  const AppCard({super.key, required this.child, this.padding = EdgeInsets.zero, this.color = Colors.white});

  final Widget child;
  final EdgeInsetsGeometry padding;
  final Color color;

  @override
  Widget build(BuildContext context) => Container(
    padding: padding,
    decoration: BoxDecoration(
      color: color,
      borderRadius: BorderRadius.circular(16),
      boxShadow: const [BoxShadow(color: Color(0x14000000), blurRadius: 3, offset: Offset(0, 1))],
    ),
    child: child,
  );
}

enum ChipTone { success, neutral, gold, blue }

class StatusChip extends StatelessWidget {
  const StatusChip(this.text, {super.key, this.tone = ChipTone.success, this.dot = false});

  final String text;
  final ChipTone tone;
  final bool dot;

  @override
  Widget build(BuildContext context) {
    final (background, foreground) = switch (tone) {
      ChipTone.success => (AppColors.successSoft, AppColors.success),
      ChipTone.neutral => (AppColors.neutralSoft, AppColors.muted),
      ChipTone.gold => (AppColors.goldSoft, AppColors.goldText),
      ChipTone.blue => (AppColors.myMajorSoft, AppColors.myMajorText),
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(color: background, borderRadius: BorderRadius.circular(999)),
      child: Text(
        dot ? '● $text' : text,
        style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: foreground),
      ),
    );
  }
}

class ColorDot extends StatelessWidget {
  const ColorDot(this.color, {super.key, this.size = 10});

  final Color color;
  final double size;

  @override
  Widget build(BuildContext context) => Container(
    width: size,
    height: size,
    decoration: BoxDecoration(color: color, shape: BoxShape.circle),
  );
}

class BackCircleButton extends StatelessWidget {
  const BackCircleButton({super.key, this.fallbackLocation = '/map'});

  final String fallbackLocation;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    label: 'Wróć',
    child: Material(
      color: Colors.white.withValues(alpha: 0.88),
      shape: const CircleBorder(),
      child: InkWell(
        customBorder: const CircleBorder(),
        onTap: () => context.canPop() ? context.pop() : context.go(fallbackLocation),
        child: const SizedBox.square(dimension: 40, child: Icon(Icons.arrow_back, size: 22, color: AppColors.ink)),
      ),
    ),
  );
}

/// "© OpenStreetMap contributors", required by the OSM licence (NFR10.1).
class OsmAttribution extends StatelessWidget {
  const OsmAttribution({super.key});

  static final _copyright = Uri.parse('https://www.openstreetmap.org/copyright');

  @override
  Widget build(BuildContext context) => GestureDetector(
    onTap: () => launchUrl(_copyright, mode: LaunchMode.externalApplication),
    child: Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(color: Colors.white.withValues(alpha: 0.85), borderRadius: BorderRadius.circular(4)),
      child: const Text('© OpenStreetMap contributors', style: TextStyle(fontSize: 10, color: AppColors.muted)),
    ),
  );
}

/// Loads the game snapshot and shows a spinner or an error until it is ready.
class GameBuilder extends ConsumerWidget {
  const GameBuilder({super.key, required this.builder});

  final Widget Function(BuildContext context, GameSnapshot game) builder;

  @override
  Widget build(BuildContext context, WidgetRef ref) => ref
      .watch(gameProvider)
      .when(
        data: (game) => builder(context, game),
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, _) => Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Text('Nie udało się wczytać danych gry.\n$error', textAlign: TextAlign.center),
          ),
        ),
      );
}

void showDemoMessage(BuildContext context, String message) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(message)));
}
