import 'package:flutter_map/flutter_map.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/theme.dart';
import '../../core/widgets/dwarf_avatar.dart';
import '../../data/game_snapshot.dart';
import '../../data/models.dart';

const _minLabelArea = 300.0;

TileLayer osmTileLayer() => TileLayer(
  urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
  userAgentPackageName: 'pl.edu.pwr.krasnale',
  maxNativeZoom: 19,
);

/// Building outlines coloured by control (FR1.3): own major blue, other majors in
/// their colour, free buildings grey with a dashed border.
List<Polygon> buildingPolygons(GameSnapshot game, {String? highlighted}) => [
  for (final building in game.buildings)
    for (final part in building.parts)
      _polygon(part, game.controlOf(building.code).controllerId, game, highlighted: building.code == highlighted),
];

Polygon _polygon(BuildingPart part, int? controllerId, GameSnapshot game, {required bool highlighted}) {
  final color = controllerId == null ? AppColors.free : game.colorOf(controllerId);
  return Polygon(
    points: part.outline,
    holePointsList: part.holes.isEmpty ? null : part.holes,
    color: color.withValues(alpha: controllerId == null ? 0.25 : 0.28),
    borderColor: color,
    borderStrokeWidth: highlighted ? 3.5 : 2,
    pattern: controllerId == null ? StrokePattern.dashed(segments: const [6, 4]) : const StrokePattern.solid(),
  );
}

List<Marker> buildingLabels(GameSnapshot game) => [
  for (final building in game.buildings)
    if (building.area >= _minLabelArea)
      Marker(
        point: building.labelPoint,
        width: 70,
        height: 18,
        child: IgnorePointer(
          child: Center(
            child: Text(
              building.code,
              style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: _labelColor(game, building)),
            ),
          ),
        ),
      ),
];

Color _labelColor(GameSnapshot game, Building building) {
  final controllerId = game.controlOf(building.code).controllerId;
  if (controllerId == null) return AppColors.muted;
  if (controllerId == game.myMajorId) return AppColors.myMajorText;
  return Color.lerp(game.colorOf(controllerId), Colors.black, 0.35)!;
}

/// Gold ring - still to collect, grey ring - already collected (FR1.6).
class DwarfPin extends StatelessWidget {
  const DwarfPin({super.key, required this.view, required this.onTap, this.highlighted = false});

  final DwarfView view;
  final VoidCallback onTap;
  final bool highlighted;

  @override
  Widget build(BuildContext context) {
    final size = highlighted ? 36.0 : 30.0;
    return Semantics(
      button: true,
      label: 'Krasnal ${view.dwarf.name}',
      child: GestureDetector(
        onTap: onTap,
        child: Center(
          child: Container(
            width: size,
            height: size,
            decoration: BoxDecoration(
              color: Colors.white,
              shape: BoxShape.circle,
              border: Border.all(color: view.collected ? AppColors.free : AppColors.gold, width: highlighted ? 3 : 2.5),
              boxShadow: const [BoxShadow(color: Color(0x26000000), blurRadius: 4, offset: Offset(0, 1))],
            ),
            child: Center(
              child: DwarfAvatar(size: size * 0.72, faded: view.collected),
            ),
          ),
        ),
      ),
    );
  }
}

class PlayerDot extends StatelessWidget {
  const PlayerDot({super.key});

  @override
  Widget build(BuildContext context) => Center(
    child: Container(
      width: 22,
      height: 22,
      decoration: const BoxDecoration(
        color: Colors.white,
        shape: BoxShape.circle,
        boxShadow: [BoxShadow(color: Color(0x33000000), blurRadius: 4)],
      ),
      alignment: Alignment.center,
      child: const ColoredCircle(size: 15, color: AppColors.myMajor),
    ),
  );
}

class ColoredCircle extends StatelessWidget {
  const ColoredCircle({super.key, required this.size, required this.color});

  final double size;
  final Color color;

  @override
  Widget build(BuildContext context) => Container(
    width: size,
    height: size,
    decoration: BoxDecoration(color: color, shape: BoxShape.circle),
  );
}
