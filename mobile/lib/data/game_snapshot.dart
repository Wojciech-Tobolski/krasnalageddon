import 'dart:ui' show Color;

import 'package:latlong2/latlong.dart';

import '../core/theme.dart';
import 'game_rules.dart';
import 'models.dart';

/// Everything the screens show about the game, from the current player's point of view.
class GameSnapshot {
  GameSnapshot({
    required this.majors,
    required this.myMajorId,
    required this.playerPosition,
    required this.buildings,
    required this.controls,
    required this.nearbyDwarves,
    required this.inventory,
  });

  final List<Major> majors;
  final int myMajorId;
  final LatLng playerPosition;
  final List<Building> buildings;

  /// Control state per building code; buildings missing here are free.
  final Map<String, BuildingControl> controls;

  /// Dwarfs within [GameRules.nearbyRadius] of the player, closest first.
  final List<DwarfView> nearbyDwarves;

  /// Dwarfs collected by the player: available first, then placed ones.
  final List<DwarfView> inventory;

  Major get myMajor => major(myMajorId);
  Major major(int id) => majors.firstWhere((m) => m.id == id);

  /// The player's own major is always blue (NFR6.2).
  Color colorOf(int majorId) => majorId == myMajorId ? AppColors.myMajor : major(majorId).color;

  BuildingControl controlOf(String code) => controls[code] ?? BuildingControl(code: code);

  Building? building(String code) {
    for (final building in buildings) {
      if (building.code == code) return building;
    }
    return null;
  }

  Building? buildingAt(LatLng point) {
    for (final building in buildings) {
      if (building.contains(point)) return building;
    }
    return null;
  }

  bool isInside(Building building) => building.distanceTo(playerPosition) <= GameRules.buildingTolerance;

  DwarfView? dwarf(int id) {
    for (final view in [...nearbyDwarves, ...inventory]) {
      if (view.dwarf.id == id) return view;
    }
    return null;
  }

  DwarfView? get dwarfInRange {
    for (final view in nearbyDwarves) {
      if (view.inRange) return view;
    }
    return null;
  }

  int get availableCount => inventory.where((d) => d.isAvailable).length;
  int get placedCount => inventory.where((d) => d.isPlaced).length;

  int buildingsOf(int majorId) => controls.values.where((c) => c.controllerId == majorId).length;
  int dwarvesPlacedBy(int majorId) => controls.values.fold(0, (sum, c) => sum + c.countOf(majorId));
  int get freeBuildings => buildings.length - controls.values.where((c) => !c.isFree).length;

  /// Majors ordered by controlled buildings, then by placed dwarfs (FR6.2).
  List<RankingEntry> get ranking {
    final entries = [
      for (final major in majors)
        RankingEntry(major: major, buildings: buildingsOf(major.id), dwarves: dwarvesPlacedBy(major.id)),
    ].where((e) => e.buildings > 0 || e.dwarves > 0 || e.major.id == myMajorId).toList();
    entries.sort((a, b) {
      final byBuildings = b.buildings.compareTo(a.buildings);
      return byBuildings != 0 ? byBuildings : b.dwarves.compareTo(a.dwarves);
    });
    return entries;
  }
}
