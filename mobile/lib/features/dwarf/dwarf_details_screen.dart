import 'package:material_ui/material_ui.dart';

import '../../core/plural.dart';
import '../../core/theme.dart';
import '../../core/widgets/common.dart';
import '../../core/widgets/dwarf_avatar.dart';
import '../../data/game_rules.dart';
import '../../data/models.dart';
import '../map/map_screen.dart' show collectDemoMessage;

const _headerHeight = 330.0;
const _sheetTop = 306.0;

/// Dwarf details (FR2.1-FR2.3).
class DwarfDetailsScreen extends StatelessWidget {
  const DwarfDetailsScreen({super.key, required this.dwarfId});

  final int dwarfId;

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: Colors.white,
    body: GameBuilder(
      builder: (context, game) {
        final view = game.dwarf(dwarfId);
        return Stack(
          children: [
            const Positioned(top: 0, left: 0, right: 0, height: _headerHeight, child: _Header()),
            Positioned.fill(
              top: _sheetTop,
              child: view == null ? const Center(child: Text('Nie znaleziono krasnala.')) : _Sheet(view: view),
            ),
            Positioned(top: MediaQuery.paddingOf(context).top + 12, left: 16, child: const BackCircleButton()),
          ],
        );
      },
    ),
  );
}

class _Header extends StatelessWidget {
  const _Header();

  @override
  Widget build(BuildContext context) => const DecoratedBox(
    decoration: BoxDecoration(
      gradient: RadialGradient(
        center: Alignment(0, 0.2),
        radius: 0.9,
        colors: [Color(0xFFFFF1C7), Color(0xFFFBD9A0), Color(0xFFF4B860)],
        stops: [0, 0.55, 1],
      ),
    ),
    child: Align(alignment: Alignment(0, 0.35), child: DwarfAvatar(size: 190)),
  );
}

class _Sheet extends StatelessWidget {
  const _Sheet({required this.view});

  final DwarfView view;

  @override
  Widget build(BuildContext context) {
    final distance = view.distance.round();
    final location = view.nearBuilding == null ? 'Wrocław' : 'Kampus PWr, przy budynku ${view.nearBuilding}';
    return Container(
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
      ),
      padding: EdgeInsets.fromLTRB(20, 22, 20, 16 + MediaQuery.paddingOf(context).bottom),
      child: Column(
        children: [
          Expanded(
            child: SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Wrap(
                    spacing: 8,
                    runSpacing: 6,
                    children: [
                      _statusChip(distance),
                      if (!view.collected) const StatusChip('Nowy', tone: ChipTone.gold),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Text(
                    view.dwarf.name,
                    style: const TextStyle(fontSize: 26, fontWeight: FontWeight.w800, letterSpacing: -0.4),
                  ),
                  const SizedBox(height: 4),
                  Row(
                    children: [
                      const Icon(Icons.place_outlined, size: 16, color: AppColors.muted),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(location, style: const TextStyle(fontSize: 13, color: AppColors.muted)),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  const Text(
                    'Po zebraniu krasnal trafia do inwentarza. Możesz go potem umieścić '
                    'w budynku kampusu, aby wzmocnić w nim swój kierunek.',
                    style: TextStyle(fontSize: 14, height: 1.55, color: AppColors.body),
                  ),
                  if (view.dwarf.artist case final artist?) ...[
                    const SizedBox(height: 8),
                    Text('Autor figurki: $artist', style: const TextStyle(fontSize: 13, color: AppColors.muted)),
                  ],
                  const SizedBox(height: 18),
                  Row(
                    children: [
                      Expanded(
                        child: _InfoTile(label: 'Zasięg zbierania', value: '${GameRules.collectRadius.round()} m'),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: _InfoTile(
                          label: 'Zebrało go',
                          value: '${view.collectors} ${plural(view.collectors, 'gracz', 'graczy', 'graczy')}',
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          FilledButton(
            onPressed: view.inRange ? () => showDemoMessage(context, collectDemoMessage) : null,
            child: Text(_buttonLabel(distance)),
          ),
        ],
      ),
    );
  }

  Widget _statusChip(int distance) {
    if (view.placedIn case final code?) return StatusChip('W budynku $code', tone: ChipTone.blue);
    if (view.collected) return const StatusChip('W inwentarzu', tone: ChipTone.blue);
    if (view.inRange) return StatusChip('W zasięgu · $distance m', dot: true);
    return StatusChip('Poza zasięgiem · $distance m', tone: ChipTone.neutral, dot: true);
  }

  String _buttonLabel(int distance) {
    if (view.placedIn case final code?) return 'Krasnal jest w budynku $code';
    if (view.collected) return 'Krasnal jest w Twoim inwentarzu';
    if (view.inRange) return 'Zbierz krasnala';
    return 'Podejdź bliżej (${distance - GameRules.collectRadius.round()} m)';
  }
}

class _InfoTile extends StatelessWidget {
  const _InfoTile({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(12),
    decoration: BoxDecoration(color: AppColors.background, borderRadius: BorderRadius.circular(14)),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: AppText.label),
        const SizedBox(height: 2),
        Text(value, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800)),
      ],
    ),
  );
}
