import 'dart:math' as math;
import 'dart:ui' show Color;

import 'package:latlong2/latlong.dart';

import '../core/geo.dart';
import 'game_rules.dart';

class Major {
  const Major({
    required this.id,
    required this.name,
    required this.shortName,
    required this.color,
    required this.players,
  });

  final int id;
  final String name;
  final String shortName;

  /// Own colour of the major; the player's major is always drawn in blue instead.
  final Color color;
  final int players;
}

class BuildingPart {
  const BuildingPart(this.outline, this.holes);

  final List<LatLng> outline;
  final List<List<LatLng>> holes;

  bool contains(LatLng point) => ringContains(outline, point) && !holes.any((hole) => ringContains(hole, point));
}

class Building {
  Building({required this.code, required this.name, required this.parts});

  /// PWr building code, e.g. "C-13" (normalised the same way as by the importer).
  final String code;
  final String? name;
  final List<BuildingPart> parts;

  late final List<LatLng> points = [for (final part in parts) ...part.outline];

  late final double area = parts.fold(
    0,
    (sum, part) => sum + ringArea(part.outline) - part.holes.fold(0.0, (h, ring) => h + ringArea(ring)),
  );

  late final LatLng labelPoint = ringCentroid(
    parts.reduce((a, b) => ringArea(a.outline) >= ringArea(b.outline) ? a : b).outline,
  );

  bool contains(LatLng point) => parts.any((part) => part.contains(point));

  double distanceTo(LatLng point) =>
      contains(point) ? 0 : parts.map((part) => distanceToRing(part.outline, point)).reduce(math.min);
}

class Dwarf {
  const Dwarf({required this.id, required this.name, required this.location, this.artist});

  /// OSM node id until the app reads dwarfs from the server.
  final int id;
  final String name;
  final LatLng location;
  final String? artist;
}

/// A dwarf as seen by the current player.
class DwarfView {
  const DwarfView({
    required this.dwarf,
    required this.distance,
    required this.collected,
    required this.collectors,
    this.placedIn,
    this.nearBuilding,
  });

  final Dwarf dwarf;

  /// Metres from the player.
  final double distance;
  final bool collected;
  final int collectors;

  /// Code of the building the player placed this dwarf in.
  final String? placedIn;

  /// Code of the closest campus building, if the dwarf stands next to one.
  final String? nearBuilding;

  bool get isAvailable => collected && placedIn == null;
  bool get isPlaced => placedIn != null;
  bool get inRange => !collected && distance <= GameRules.collectRadius;
}

class BuildingControl {
  const BuildingControl({required this.code, this.controllerId, this.counts = const {}});

  final String code;
  final int? controllerId;

  /// Dwarfs placed in the building per major id.
  final Map<int, int> counts;

  bool get isFree => controllerId == null;
  int countOf(int majorId) => counts[majorId] ?? 0;
  int get leaderCount => counts.values.fold(0, math.max);

  /// Dwarfs [majorId] still has to place to take the building over
  /// (docs/WYMAGANIA.md, 4.2: more than the leader, a tie keeps the owner).
  int neededToCapture(int majorId) => controllerId == majorId ? 0 : leaderCount - countOf(majorId) + 1;

  /// Lead of the controlling major over its strongest rival.
  int get lead {
    final owner = controllerId;
    if (owner == null) return 0;
    final rival = counts.entries.where((e) => e.key != owner).fold(0, (m, e) => math.max(m, e.value));
    return countOf(owner) - rival;
  }
}

class RankingEntry {
  const RankingEntry({required this.major, required this.buildings, required this.dwarves});

  final Major major;
  final int buildings;
  final int dwarves;
}
