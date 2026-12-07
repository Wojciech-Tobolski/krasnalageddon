import 'package:flutter_map/flutter_map.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/plural.dart';
import '../../core/theme.dart';
import '../../core/widgets/common.dart';
import '../../data/game_snapshot.dart';
import '../../data/models.dart';
import '../map/map_layers.dart';

const _previewHeight = 240.0;
const _sheetTop = 218.0;
const placeDemoMessage = 'Wersja demonstracyjna: umieszczanie krasnali zadziała po połączeniu z serwerem.';

/// Building screen (FR3.1-FR3.5): control state and placing dwarfs.
class BuildingScreen extends StatelessWidget {
  const BuildingScreen({super.key, required this.code});

  final String code;

  @override
  Widget build(BuildContext context) => Scaffold(
    body: GameBuilder(
      builder: (context, game) {
        final building = game.building(code);
        if (building == null) return const Center(child: Text('Nie znaleziono budynku.'));
        final inside = game.isInside(building);
        return Stack(
          children: [
            Positioned(
              top: 0,
              left: 0,
              right: 0,
              height: _previewHeight,
              child: _Preview(game: game, building: building, inside: inside),
            ),
            Positioned.fill(
              top: _sheetTop,
              child: _Sheet(game: game, building: building, inside: inside),
            ),
            Positioned(top: MediaQuery.paddingOf(context).top + 10, left: 16, child: const BackCircleButton()),
          ],
        );
      },
    ),
  );
}

class _Preview extends StatelessWidget {
  const _Preview({required this.game, required this.building, required this.inside});

  final GameSnapshot game;
  final Building building;
  final bool inside;

  @override
  Widget build(BuildContext context) => FlutterMap(
    options: MapOptions(
      initialCameraFit: CameraFit.bounds(
        bounds: LatLngBounds.fromPoints(building.points),
        padding: EdgeInsets.fromLTRB(48, MediaQuery.paddingOf(context).top + 40, 48, 44),
        maxZoom: 18.5,
      ),
      interactionOptions: const InteractionOptions(flags: InteractiveFlag.none),
    ),
    children: [
      osmTileLayer(),
      PolygonLayer(polygons: buildingPolygons(game, highlighted: building.code)),
      if (inside)
        MarkerLayer(
          markers: [Marker(point: game.playerPosition, width: 26, height: 26, child: const PlayerDot())],
        ),
    ],
  );
}

class _Sheet extends StatelessWidget {
  const _Sheet({required this.game, required this.building, required this.inside});

  final GameSnapshot game;
  final Building building;
  final bool inside;

  @override
  Widget build(BuildContext context) {
    final control = game.controlOf(building.code);
    final available = game.availableCount;
    final canPlace = inside && available > 0;
    return Container(
      decoration: const BoxDecoration(
        color: AppColors.background,
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      padding: const EdgeInsets.fromLTRB(16, 20, 16, 16),
      child: Column(
        children: [
          Expanded(
            child: SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text('Budynek', style: AppText.label),
                            Text(building.code, style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w800)),
                            if (building.name case final name?)
                              Text(name, style: const TextStyle(fontSize: 13, color: AppColors.muted)),
                          ],
                        ),
                      ),
                      if (inside)
                        const Padding(
                          padding: EdgeInsets.only(top: 4),
                          child: StatusChip('Jesteś w budynku', dot: true),
                        ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  _ControllerCard(game: game, control: control),
                  const SizedBox(height: 10),
                  _CountsCard(game: game, control: control),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: AppColors.myMajor),
            onPressed: canPlace ? () => showDemoMessage(context, placeDemoMessage) : null,
            child: Text(
              !inside
                  ? 'Wejdź do budynku, aby umieścić krasnala'
                  : available == 0
                  ? 'Nie masz dostępnych krasnali'
                  : 'Umieść krasnala · masz $available',
            ),
          ),
        ],
      ),
    );
  }
}

class _ControllerCard extends StatelessWidget {
  const _ControllerCard({required this.game, required this.control});

  final GameSnapshot game;
  final BuildingControl control;

  @override
  Widget build(BuildContext context) {
    final owner = control.controllerId;
    final color = owner == null ? AppColors.free : game.colorOf(owner);
    return AppCard(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      child: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(color: color.withValues(alpha: 0.15), borderRadius: BorderRadius.circular(12)),
            child: Icon(Icons.apartment, size: 22, color: color),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(owner == null ? 'Stan' : 'Kontroluje', style: AppText.label),
                Text(
                  owner == null ? 'Budynek wolny' : game.major(owner).name,
                  style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _CountsCard extends StatelessWidget {
  const _CountsCard({required this.game, required this.control});

  final GameSnapshot game;
  final BuildingControl control;

  @override
  Widget build(BuildContext context) {
    final rows = control.counts.entries.where((e) => e.value > 0).toList()
      ..sort((a, b) {
        final byCount = b.value.compareTo(a.value);
        if (byCount != 0) return byCount;
        return a.key == control.controllerId ? -1 : (b.key == control.controllerId ? 1 : 0);
      });
    final leader = control.leaderCount;
    return AppCard(
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Krasnale w budynku', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700)),
          const SizedBox(height: 10),
          if (rows.isEmpty)
            const Text(
              'Nikt jeszcze nie umieścił tu krasnala.',
              style: TextStyle(fontSize: 12.5, color: AppColors.muted),
            ),
          for (final MapEntry(key: majorId, value: count) in rows) ...[
            _CountRow(
              name: game.major(majorId).name,
              color: game.colorOf(majorId),
              count: count,
              share: count / leader,
              mine: majorId == game.myMajorId,
            ),
            const SizedBox(height: 10),
          ],
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 9),
            decoration: BoxDecoration(color: AppColors.myMajorSoft, borderRadius: BorderRadius.circular(10)),
            child: Text(
              _hint(),
              style: const TextStyle(fontSize: 12, color: AppColors.myMajorText, fontWeight: FontWeight.w600),
            ),
          ),
        ],
      ),
    );
  }

  String _hint() {
    if (control.controllerId == game.myMajorId) {
      final lead = control.lead;
      return 'Twój kierunek kontroluje ten budynek. Przewaga: $lead ${plural(lead, 'krasnal', 'krasnale', 'krasnali')}.';
    }
    final needed = control.neededToCapture(game.myMajorId);
    return 'Umieść jeszcze $needed ${plural(needed, 'krasnala', 'krasnale', 'krasnali')}, '
        'aby przejąć budynek dla swojego kierunku.';
  }
}

class _CountRow extends StatelessWidget {
  const _CountRow({
    required this.name,
    required this.color,
    required this.count,
    required this.share,
    required this.mine,
  });

  final String name;
  final Color color;
  final int count;
  final double share;
  final bool mine;

  @override
  Widget build(BuildContext context) => Column(
    children: [
      Row(
        children: [
          ColorDot(color),
          const SizedBox(width: 6),
          Expanded(
            child: Text(name, style: TextStyle(fontSize: 12.5, fontWeight: mine ? FontWeight.w700 : FontWeight.w400)),
          ),
          Text('$count', style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700)),
        ],
      ),
      const SizedBox(height: 4),
      ClipRRect(
        borderRadius: BorderRadius.circular(4),
        child: LinearProgressIndicator(value: share, minHeight: 8, color: color, backgroundColor: AppColors.barTrack),
      ),
    ],
  );
}
