import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:krasnale/core/plural.dart';
import 'package:krasnale/core/theme.dart';
import 'package:krasnale/data/game_snapshot.dart';
import 'package:krasnale/data/geojson.dart';
import 'package:krasnale/data/models.dart';
import 'package:krasnale/data/sample_data.dart';

GameSnapshot sampleFor(int majorId) => SampleData.snapshot(
  myMajorId: majorId,
  buildings: parseBuildings(File('assets/data/budynki_pwr.geojson').readAsStringSync()),
  dwarves: parseDwarves(File('assets/data/krasnale.geojson').readAsStringSync()),
);

void main() {
  group('capture rules (docs/WYMAGANIA.md, 4.2)', () {
    const contested = BuildingControl(code: 'C-13', controllerId: 2, counts: {2: 6, 1: 4, 3: 1});

    test('a major needs one dwarf more than the leader', () {
      expect(contested.neededToCapture(1), 3);
      expect(contested.neededToCapture(3), 6);
      expect(contested.neededToCapture(2), 0);
    });

    test('a free building needs a single dwarf', () {
      expect(const BuildingControl(code: 'A-3').neededToCapture(1), 1);
    });

    test('on a tie the owner keeps the building', () {
      const tie = BuildingControl(code: 'C-18', controllerId: 3, counts: {3: 3, 1: 3});
      expect(tie.neededToCapture(1), 1);
      expect(tie.lead, 0);
    });

    test('the lead is measured against the strongest rival', () {
      expect(contested.lead, 2);
    });
  });

  test('Polish plural forms', () {
    String dwarves(int n) => '$n ${plural(n, 'krasnal', 'krasnale', 'krasnali')}';
    expect([1, 2, 4, 5, 12, 14, 22, 25, 57].map(dwarves), [
      '1 krasnal',
      '2 krasnale',
      '4 krasnale',
      '5 krasnali',
      '12 krasnali',
      '14 krasnali',
      '22 krasnale',
      '25 krasnali',
      '57 krasnali',
    ]);
  });

  group('sample game state', () {
    test('matches the counters of the mock-ups', () {
      final game = sampleFor(1);
      expect(game.availableCount, 7);
      expect(game.placedCount, 5);
      expect(game.inventory, hasLength(12));
      expect(game.nearbyDwarves, hasLength(23));
      expect(game.dwarfInRange?.dwarf.name, 'Wykształciuch');
      expect(game.dwarfInRange!.distance, closeTo(24, 1));
      expect(game.buildingsOf(1), 9);
      expect(game.freeBuildings, 17);
    });

    test('the player\'s own placements count for their major', () {
      final game = sampleFor(1);
      for (final view in game.inventory.where((d) => d.isPlaced)) {
        expect(game.controlOf(view.placedIn!).countOf(1), greaterThan(0), reason: view.placedIn);
      }
    });

    test('roles swap for a player of another major', () {
      final game = sampleFor(3);
      expect(game.ranking.first.major.id, 3);
      expect(game.buildingsOf(3), 9);
      expect(game.buildingsOf(1), 7);
      expect(game.colorOf(3), AppColors.myMajor);
      expect(game.controlOf('C-13').neededToCapture(3), 3);
    });
  });
}
