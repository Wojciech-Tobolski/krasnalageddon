import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/plural.dart';
import '../../core/theme.dart';
import '../../core/widgets/common.dart';
import '../../core/widgets/dwarf_avatar.dart';
import '../../data/models.dart';
import '../../data/providers.dart';

const _collapsedCount = 4;

/// First launch (FR4.1-FR4.3): anonymous UUID and the choice of a major.
class OnboardingScreen extends ConsumerStatefulWidget {
  const OnboardingScreen({super.key});

  @override
  ConsumerState<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends ConsumerState<OnboardingScreen> {
  int? _selected;
  bool _showAll = false;
  bool _joining = false;

  @override
  Widget build(BuildContext context) {
    final session = ref.watch(sessionProvider);
    return Scaffold(
      body: DecoratedBox(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [AppColors.onboardingTop, AppColors.background],
            stops: [0, 0.35],
          ),
        ),
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 26, 20, 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const _Header(),
                const SizedBox(height: 28),
                const Text('Wybierz swój kierunek', style: TextStyle(fontSize: 19, fontWeight: FontWeight.w800)),
                const SizedBox(height: 4),
                const Text(
                  'Budynki przejmujesz dla swojego kierunku. Wyboru nie da się później zmienić.',
                  style: TextStyle(fontSize: 13, color: AppColors.muted, height: 1.45),
                ),
                const SizedBox(height: 16),
                Expanded(
                  child: ref
                      .watch(majorsProvider)
                      .when(
                        data: _majorList,
                        loading: () => const Center(child: CircularProgressIndicator()),
                        error: (error, _) => Text('Nie udało się wczytać kierunków: $error'),
                      ),
                ),
                _AnonymityNote(shortId: session.shortPlayerId),
                const SizedBox(height: 14),
                FilledButton(
                  onPressed: _selected == null || _joining ? null : _join,
                  child: const Text('Dołącz do gry'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _majorList(List<Major> majors) {
    final sorted = [...majors]..sort((a, b) => b.players.compareTo(a.players));
    final visible = _showAll ? sorted : sorted.take(_collapsedCount).toList();
    return ListView(
      padding: EdgeInsets.zero,
      children: [
        for (final major in visible) ...[
          _MajorCard(major: major, selected: major.id == _selected, onTap: () => setState(() => _selected = major.id)),
          const SizedBox(height: 9),
        ],
        if (sorted.length > _collapsedCount)
          Center(
            child: TextButton(
              onPressed: () => setState(() => _showAll = !_showAll),
              child: Text(
                _showAll ? 'Pokaż mniej kierunków' : 'Pokaż wszystkie kierunki',
                style: const TextStyle(color: AppColors.accent, fontWeight: FontWeight.w600, fontSize: 13),
              ),
            ),
          ),
      ],
    );
  }

  Future<void> _join() async {
    setState(() => _joining = true);
    // The router leaves this screen as soon as the session changes.
    await ref.read(sessionProvider.notifier).join(_selected!);
  }
}

class _Header extends StatelessWidget {
  const _Header();

  @override
  Widget build(BuildContext context) => Row(
    children: [
      Container(
        width: 64,
        height: 64,
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(20),
          boxShadow: const [BoxShadow(color: Color(0x2ED7263D), blurRadius: 14, offset: Offset(0, 4))],
        ),
        alignment: Alignment.center,
        child: const DwarfAvatar(size: 48),
      ),
      const SizedBox(width: 14),
      const Expanded(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Krasnale PWr', style: TextStyle(fontSize: 24, fontWeight: FontWeight.w800, letterSpacing: -0.4)),
            Text('Zbieraj krasnale. Przejmuj budynki.', style: TextStyle(fontSize: 13, color: AppColors.muted)),
          ],
        ),
      ),
    ],
  );
}

class _MajorCard extends StatelessWidget {
  const _MajorCard({required this.major, required this.selected, required this.onTap});

  final Major major;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    // The chosen major becomes the player's colour, which is always blue.
    final color = selected ? AppColors.myMajor : major.color;
    return Semantics(
      selected: selected,
      child: AppCard(
        child: Material(
          type: MaterialType.transparency,
          child: InkWell(
            borderRadius: BorderRadius.circular(16),
            onTap: onTap,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: selected ? AppColors.myMajor : Colors.transparent, width: 2),
              ),
              child: Row(
                children: [
                  ColorDot(color, size: 14),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(major.name, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700)),
                        Text(
                          '${major.players} ${plural(major.players, 'gracz', 'graczy', 'graczy')}',
                          style: AppText.label,
                        ),
                      ],
                    ),
                  ),
                  _Radio(selected: selected),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _Radio extends StatelessWidget {
  const _Radio({required this.selected});

  final bool selected;

  @override
  Widget build(BuildContext context) => Container(
    width: 22,
    height: 22,
    decoration: BoxDecoration(
      shape: BoxShape.circle,
      color: selected ? AppColors.myMajor : Colors.transparent,
      border: selected ? null : Border.all(color: AppColors.line, width: 2),
    ),
    child: selected ? const Icon(Icons.check, size: 14, color: Colors.white) : null,
  );
}

class _AnonymityNote extends StatelessWidget {
  const _AnonymityNote({required this.shortId});

  final String shortId;

  @override
  Widget build(BuildContext context) => Row(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      const Icon(Icons.place_outlined, size: 18, color: AppColors.muted),
      const SizedBox(width: 10),
      Expanded(
        child: Text.rich(
          TextSpan(
            style: const TextStyle(fontSize: 11.5, color: Color(0xFF4B5563), height: 1.45),
            children: [
              const TextSpan(text: 'Gra jest anonimowa: urządzenie otrzymuje identyfikator '),
              TextSpan(
                text: shortId,
                style: const TextStyle(fontWeight: FontWeight.w700),
              ),
              const TextSpan(text: '. Po dołączeniu poprosimy o dostęp do lokalizacji GPS.'),
            ],
          ),
        ),
      ),
    ],
  );
}
