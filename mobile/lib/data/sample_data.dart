import 'dart:ui' show Color;

import 'package:latlong2/latlong.dart';

import '../core/geo.dart';
import 'game_rules.dart';
import 'game_snapshot.dart';
import 'models.dart';

/// Sample game state shown until the app talks to the server (Sprint 3).
/// Dwarfs and buildings are real (OSM dumps); positions of the player,
/// the inventory and the control of buildings are made up.
///
/// The state is written for a player of [_authorMajorId]. For a player of any
/// other major the two majors swap roles, so the numbers stay consistent.
abstract final class SampleData {
  static const _authorMajorId = 1;

  /// Inside building C-13, 24 m from the "Wykształciuch" dwarf.
  static const playerPosition = LatLng(51.107383, 17.06014);

  /// Same dictionary as database/migrations/0002_majors.sql.
  static const majors = [
    Major(id: 1, name: 'Informatyka stosowana', shortName: 'IST', color: Color(0xFFDB2777), players: 214),
    Major(id: 2, name: 'Automatyka i robotyka', shortName: 'AIR', color: Color(0xFFF07B22), players: 187),
    Major(id: 3, name: 'Budownictwo', shortName: 'BUD', color: Color(0xFF2E9E5B), players: 156),
    Major(id: 4, name: 'Architektura', shortName: 'ARCH', color: Color(0xFF8B5CF6), players: 98),
    Major(id: 5, name: 'Teleinformatyka', shortName: 'TEL', color: Color(0xFF0D9488), players: 61),
    Major(id: 6, name: 'Mechanika i budowa maszyn', shortName: 'MBM', color: Color(0xFFA16207), players: 47),
  ];

  /// Collected and still available (OSM node ids): Budowlaniec, Chemik II, Chemik,
  /// Schodek, Lappek, Polidenciak, Glukozjusz Herba Cukrzycki.
  static const _available = [13263802277, 10544188374, 3376343549, 13899253555, 4970888179, 4975863767, 10251597928];

  /// Collected and placed: WIZek, Skrytek, BEAnka, Szczepcio, Parasolniki.
  static const _placed = {
    7357307838: 'A-1',
    13947913130: 'C-13',
    4968235659: 'C-13',
    14288094627: 'B-1',
    393460988: 'C-6',
  };

  /// Building code -> (controlling major, dwarfs placed per major). Other buildings are free.
  static const _control = <String, (int, Map<int, int>)>{
    'A-1': (1, {1: 7, 2: 3}),
    'C-6': (1, {1: 5, 5: 2}),
    'B-1': (1, {1: 4, 6: 3}),
    'C-1': (1, {1: 6, 5: 4}),
    'C-2': (1, {1: 3}),
    'C-16': (1, {1: 5, 2: 2}),
    'C-3/C-4': (1, {1: 4, 5: 3}),
    'A-5': (1, {1: 3, 3: 1}),
    'D-20': (1, {1: 4, 3: 3}),
    'C-13': (2, {2: 6, 1: 4, 3: 1}),
    'B-4': (2, {2: 5, 6: 4}),
    'B-5': (2, {2: 4}),
    'B-6': (2, {2: 3, 6: 2}),
    'C-5': (2, {2: 5, 1: 2}),
    'C-11': (2, {2: 3}),
    'A-9': (2, {2: 4, 1: 1}),
    'C-7': (2, {2: 2}),
    'D-1': (3, {3: 6, 1: 2}),
    'D-2': (3, {3: 4}),
    'D-3': (3, {3: 3, 4: 1}),
    'D-21': (3, {3: 5, 2: 2}),
    'C-18': (3, {3: 3, 1: 3}),
    'C-19': (3, {3: 2}),
    'H-3': (3, {3: 3, 4: 2}),
    'H-14': (4, {4: 5, 3: 2}),
    'H-5': (4, {4: 4}),
    'H-6': (4, {4: 3, 1: 1}),
    'A-2': (4, {4: 2}),
    'C-14': (5, {5: 4, 1: 3}),
    'C-15': (5, {5: 3}),
    'C-20': (5, {5: 2, 2: 1}),
    'B-7': (6, {6: 4, 2: 2}),
    'B-9': (6, {6: 3}),
  };

  static const _nearBuildingRadius = 100.0;

  static GameSnapshot snapshot({
    required int myMajorId,
    required List<Building> buildings,
    required List<Dwarf> dwarves,
  }) {
    int swap(int id) => id == _authorMajorId ? myMajorId : (id == myMajorId ? _authorMajorId : id);

    String? nearBuilding(LatLng point) {
      Building? best;
      var bestDistance = _nearBuildingRadius;
      for (final building in buildings) {
        final d = building.distanceTo(point);
        if (d <= bestDistance) (best, bestDistance) = (building, d);
      }
      return best?.code;
    }

    DwarfView view(Dwarf dwarf) {
      final placedIn = _placed[dwarf.id];
      return DwarfView(
        dwarf: dwarf,
        distance: metersBetween(playerPosition, dwarf.location),
        collected: placedIn != null || _available.contains(dwarf.id),
        collectors: 3 + dwarf.id % 58,
        placedIn: placedIn,
        nearBuilding: nearBuilding(dwarf.location),
      );
    }

    final byId = {for (final dwarf in dwarves) dwarf.id: dwarf};
    final nearby = [
      for (final dwarf in dwarves)
        if (metersBetween(playerPosition, dwarf.location) <= GameRules.nearbyRadius) view(dwarf),
    ]..sort((a, b) => a.distance.compareTo(b.distance));

    return GameSnapshot(
      majors: majors,
      myMajorId: myMajorId,
      playerPosition: playerPosition,
      buildings: buildings,
      controls: {
        for (final MapEntry(key: code, value: (owner, counts)) in _control.entries)
          code: BuildingControl(
            code: code,
            controllerId: swap(owner),
            counts: {for (final e in counts.entries) swap(e.key): e.value},
          ),
      },
      nearbyDwarves: nearby,
      inventory: [
        for (final id in [..._available, ..._placed.keys])
          if (byId[id] case final dwarf?) view(dwarf),
      ],
    );
  }
}
