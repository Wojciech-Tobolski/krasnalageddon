import 'package:material_ui/material_ui.dart';

import '../../core/plural.dart';
import '../../core/theme.dart';
import '../../core/widgets/common.dart';
import '../../core/widgets/dwarf_avatar.dart';
import '../../data/game_snapshot.dart';
import '../../data/models.dart';

/// Territory statistics (FR6.1-FR6.3).
class StatsScreen extends StatelessWidget {
  const StatsScreen({super.key});

  @override
  Widget build(BuildContext context) => SafeArea(
    bottom: false,
    child: GameBuilder(
      builder: (context, game) {
        final ranking = game.ranking;
        final mine = game.dwarvesPlacedBy(game.myMajorId);
        return ListView(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
          children: [
            const Text('Statystyki terytorium', style: AppText.screenTitle),
            const SizedBox(height: 16),
            _ShareCard(game: game, ranking: ranking),
            const Padding(
              padding: EdgeInsets.fromLTRB(4, 16, 4, 8),
              child: Text(
                'RANKING KIERUNKÓW',
                style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, letterSpacing: 0.3, color: AppColors.muted),
              ),
            ),
            AppCard(
              child: ClipRRect(
                borderRadius: BorderRadius.circular(16),
                child: Column(
                  children: [
                    for (final (index, entry) in ranking.indexed)
                      _RankingRow(position: index + 1, entry: entry, mine: entry.major.id == game.myMajorId),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 12),
            AppCard(
              padding: const EdgeInsets.all(14),
              child: Row(
                children: [
                  Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(color: AppColors.goldSoft, borderRadius: BorderRadius.circular(14)),
                    alignment: Alignment.center,
                    child: const DwarfAvatar(size: 32),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text('Twój wkład', style: AppText.label),
                        Text(
                          '${game.placedCount} z $mine ${plural(mine, 'krasnala', 'krasnali', 'krasnali')} kierunku',
                          style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ],
        );
      },
    ),
  );
}

class _ShareCard extends StatelessWidget {
  const _ShareCard({required this.game, required this.ranking});

  final GameSnapshot game;
  final List<RankingEntry> ranking;

  @override
  Widget build(BuildContext context) {
    final total = game.buildings.length;
    final segments = [
      for (final entry in ranking)
        if (entry.buildings > 0) (game.colorOf(entry.major.id), entry.buildings),
      if (game.freeBuildings > 0) (AppColors.freeBar, game.freeBuildings),
    ];
    return AppCard(
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Expanded(
                child: Text('Kampus PWr', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700)),
              ),
              Text('$total ${plural(total, 'budynek', 'budynki', 'budynków')}', style: AppText.label),
            ],
          ),
          const SizedBox(height: 10),
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: SizedBox(
              height: 16,
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  for (final (index, (color, count)) in segments.indexed) ...[
                    if (index > 0) const SizedBox(width: 2),
                    Expanded(
                      flex: count,
                      child: ColoredBox(color: color),
                    ),
                  ],
                ],
              ),
            ),
          ),
          const SizedBox(height: 8),
          const Text('Udział kierunków w kontroli budynków (szary: wolne)', style: AppText.label),
        ],
      ),
    );
  }
}

class _RankingRow extends StatelessWidget {
  const _RankingRow({required this.position, required this.entry, required this.mine});

  final int position;
  final RankingEntry entry;
  final bool mine;

  @override
  Widget build(BuildContext context) {
    final color = mine ? AppColors.myMajor : entry.major.color;
    final dwarves = '${entry.dwarves} ${plural(entry.dwarves, 'krasnal', 'krasnale', 'krasnali')} w budynkach';
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
      decoration: BoxDecoration(
        color: mine ? AppColors.myMajorSoft : Colors.white,
        border: position == 1 ? null : const Border(top: BorderSide(color: AppColors.line)),
      ),
      child: Row(
        children: [
          SizedBox(
            width: 18,
            child: Text(
              '$position',
              style: TextStyle(
                fontWeight: mine ? FontWeight.w800 : FontWeight.w700,
                color: mine ? AppColors.myMajor : AppColors.muted,
              ),
            ),
          ),
          ColorDot(color),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  entry.major.name,
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: mine ? FontWeight.w700 : FontWeight.w600,
                    color: mine ? AppColors.myMajorText : AppColors.ink,
                  ),
                ),
                Text(
                  mine ? 'Twój kierunek · $dwarves' : dwarves,
                  style: const TextStyle(fontSize: 11, color: AppColors.muted),
                ),
              ],
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                '${entry.buildings}',
                style: TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w800,
                  color: mine ? AppColors.myMajor : AppColors.ink,
                ),
              ),
              Text(
                plural(entry.buildings, 'budynek', 'budynki', 'budynków'),
                style: const TextStyle(fontSize: 10.5, color: AppColors.muted),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
