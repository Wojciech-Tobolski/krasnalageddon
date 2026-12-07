import 'package:flutter_map/flutter_map.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/plural.dart';
import '../../core/router.dart';
import '../../core/theme.dart';
import '../../core/widgets/common.dart';
import '../../core/widgets/dwarf_avatar.dart';
import '../../data/game_rules.dart';
import '../../data/game_snapshot.dart';
import '../../data/models.dart';
import 'map_layers.dart';

const _playerZoom = 17.2;

/// Main game screen (FR1): OSM map with campus buildings, nearby dwarfs and the player.
class MapScreen extends StatefulWidget {
  const MapScreen({super.key});

  @override
  State<MapScreen> createState() => _MapScreenState();
}

class _MapScreenState extends State<MapScreen> {
  final _controller = MapController();

  @override
  Widget build(BuildContext context) => GameBuilder(
    builder: (context, game) {
      final inRange = game.dwarfInRange;
      final top = MediaQuery.paddingOf(context).top;
      return Stack(
        children: [
          Positioned.fill(
            child: FlutterMap(
              mapController: _controller,
              options: MapOptions(
                initialCenter: game.playerPosition,
                initialZoom: _playerZoom,
                minZoom: 13,
                maxZoom: 19,
                interactionOptions: const InteractionOptions(flags: InteractiveFlag.all & ~InteractiveFlag.rotate),
                onTap: (_, point) {
                  final building = game.buildingAt(point);
                  if (building != null) context.go(buildingLocation(building.code));
                },
              ),
              children: [
                osmTileLayer(),
                PolygonLayer(polygons: buildingPolygons(game)),
                MarkerLayer(markers: buildingLabels(game)),
                CircleLayer(
                  circles: [
                    CircleMarker(
                      point: game.playerPosition,
                      radius: GameRules.collectRadius,
                      useRadiusInMeter: true,
                      color: AppColors.myMajor.withValues(alpha: 0.08),
                      borderColor: AppColors.myMajor,
                      borderStrokeWidth: 1.5,
                    ),
                  ],
                ),
                MarkerLayer(
                  markers: [
                    for (final view in game.nearbyDwarves)
                      Marker(
                        point: view.dwarf.location,
                        width: 44,
                        height: 44,
                        child: DwarfPin(
                          view: view,
                          highlighted: view == inRange,
                          onTap: () => context.push(dwarfLocation(view.dwarf.id)),
                        ),
                      ),
                    Marker(point: game.playerPosition, width: 26, height: 26, child: const PlayerDot()),
                  ],
                ),
              ],
            ),
          ),
          Positioned(
            top: top + 8,
            left: 12,
            right: 12,
            child: _TopBar(game: game),
          ),
          Positioned(top: top + 74, left: 12, child: const _Legend()),
          Positioned(
            top: top + 74,
            right: 14,
            child: _LocateButton(onTap: () => _controller.move(game.playerPosition, _playerZoom)),
          ),
          Positioned(
            left: 12,
            right: 12,
            bottom: 12,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                const OsmAttribution(),
                if (inRange != null) ...[const SizedBox(height: 8), _InRangeCard(view: inRange)],
              ],
            ),
          ),
        ],
      );
    },
  );
}

/// Player's major and counters (FR1.8).
class _TopBar extends StatelessWidget {
  const _TopBar({required this.game});

  final GameSnapshot game;

  @override
  Widget build(BuildContext context) {
    final dwarves = game.availableCount;
    final buildings = game.buildingsOf(game.myMajorId);
    return AppCard(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
      child: Row(
        children: [
          const ColorDot(AppColors.myMajor, size: 12),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  game.myMajor.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700),
                ),
                const Text('Twój kierunek', style: TextStyle(fontSize: 11, color: AppColors.muted)),
              ],
            ),
          ),
          _Counter(
            value: dwarves,
            label: plural(dwarves, 'krasnal', 'krasnale', 'krasnali'),
            color: AppColors.goldText,
          ),
          _Counter(
            value: buildings,
            label: plural(buildings, 'budynek', 'budynki', 'budynków'),
            color: AppColors.myMajor,
          ),
        ],
      ),
    );
  }
}

class _Counter extends StatelessWidget {
  const _Counter({required this.value, required this.label, required this.color});

  final int value;
  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 10),
    decoration: const BoxDecoration(
      border: Border(left: BorderSide(color: AppColors.line)),
    ),
    child: Column(
      children: [
        Text(
          '$value',
          style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800, color: color),
        ),
        Text(
          label,
          style: const TextStyle(fontSize: 10.5, color: AppColors.muted, fontWeight: FontWeight.w500),
        ),
      ],
    ),
  );
}

/// Colour legend (FR1.4).
class _Legend extends StatelessWidget {
  const _Legend();

  @override
  Widget build(BuildContext context) => const AppCard(
    padding: EdgeInsets.symmetric(horizontal: 10, vertical: 8),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _LegendRow(
          swatch: _Swatch(fill: Color(0x662F6FED), border: AppColors.myMajor),
          label: 'Twój kierunek',
        ),
        SizedBox(height: 5),
        _LegendRow(
          swatch: _Swatch(fill: null, border: AppColors.free),
          label: 'Inne kierunki',
        ),
        SizedBox(height: 5),
        _LegendRow(
          swatch: _Swatch(fill: Color(0x4D9CA3AF), border: AppColors.free, dashed: true),
          label: 'Wolne',
        ),
      ],
    ),
  );
}

class _LegendRow extends StatelessWidget {
  const _LegendRow({required this.swatch, required this.label});

  final Widget swatch;
  final String label;

  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      swatch,
      const SizedBox(width: 6),
      Text(label, style: const TextStyle(fontSize: 10.5, fontWeight: FontWeight.w600)),
    ],
  );
}

/// [fill] == null draws the multicolour swatch of "other majors".
class _Swatch extends StatelessWidget {
  const _Swatch({required this.fill, required this.border, this.dashed = false});

  final Color? fill;
  final Color border;
  final bool dashed;

  @override
  Widget build(BuildContext context) => CustomPaint(
    size: const Size.square(11),
    painter: _SwatchPainter(fill: fill, border: border, dashed: dashed),
  );
}

class _SwatchPainter extends CustomPainter {
  const _SwatchPainter({required this.fill, required this.border, required this.dashed});

  final Color? fill;
  final Color border;
  final bool dashed;

  static const _otherMajors = [Color(0x99F07B22), Color(0x992E9E5B), Color(0x998B5CF6)];

  @override
  void paint(Canvas canvas, Size size) {
    final rect = RRect.fromRectAndRadius(Offset.zero & size, const Radius.circular(3));
    canvas.save();
    canvas.clipRRect(rect);
    if (fill case final color?) {
      canvas.drawRect(Offset.zero & size, Paint()..color = color);
    } else {
      final stripe = size.width / _otherMajors.length;
      for (var i = 0; i < _otherMajors.length; i++) {
        canvas.drawRect(Rect.fromLTWH(i * stripe, 0, stripe, size.height), Paint()..color = _otherMajors[i]);
      }
    }
    canvas.restore();
    final stroke = Paint()
      ..color = border
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5;
    if (!dashed) {
      canvas.drawRRect(rect.deflate(0.75), stroke);
      return;
    }
    for (final side in [
      (Offset.zero, Offset(size.width, 0)),
      (Offset(size.width, 0), Offset(size.width, size.height)),
      (Offset(size.width, size.height), Offset(0, size.height)),
      (Offset(0, size.height), Offset.zero),
    ]) {
      final (from, to) = side;
      for (var t = 0.0; t < 1; t += 0.5) {
        canvas.drawLine(Offset.lerp(from, to, t)!, Offset.lerp(from, to, t + 0.28)!, stroke);
      }
    }
  }

  @override
  bool shouldRepaint(_SwatchPainter oldDelegate) => false;
}

class _LocateButton extends StatelessWidget {
  const _LocateButton({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    label: 'Pokaż moją pozycję',
    child: Material(
      color: Colors.white,
      shape: const CircleBorder(),
      elevation: 1,
      child: InkWell(
        customBorder: const CircleBorder(),
        onTap: onTap,
        child: const SizedBox.square(dimension: 46, child: Icon(Icons.my_location, color: AppColors.myMajor)),
      ),
    ),
  );
}

/// Card shown when an uncollected dwarf is within the collecting range (FR1.9).
class _InRangeCard extends StatelessWidget {
  const _InRangeCard({required this.view});

  final DwarfView view;

  @override
  Widget build(BuildContext context) => GestureDetector(
    onTap: () => context.push(dwarfLocation(view.dwarf.id)),
    child: Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: const [BoxShadow(color: Color(0x26000000), blurRadius: 20, offset: Offset(0, 6))],
      ),
      child: Row(
        children: [
          Container(
            width: 52,
            height: 52,
            decoration: BoxDecoration(color: AppColors.goldSoft, borderRadius: BorderRadius.circular(14)),
            alignment: Alignment.center,
            child: const DwarfAvatar(size: 40),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                StatusChip('W zasięgu · ${view.distance.round()} m', dot: true),
                const SizedBox(height: 3),
                Text(
                  view.dwarf.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
                ),
                Text(view.nearBuilding == null ? 'Wrocław' : 'przy budynku ${view.nearBuilding}', style: AppText.label),
              ],
            ),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              minimumSize: const Size(0, 42),
              padding: const EdgeInsets.symmetric(horizontal: 18),
            ),
            onPressed: () => showDemoMessage(context, collectDemoMessage),
            child: const Text('Zbierz'),
          ),
        ],
      ),
    ),
  );
}

const collectDemoMessage = 'Wersja demonstracyjna: zbieranie krasnali zadziała po połączeniu z serwerem.';
