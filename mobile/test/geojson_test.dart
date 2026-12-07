import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:krasnale/data/geojson.dart';
import 'package:krasnale/data/sample_data.dart';

void main() {
  group('building codes (same cases as backend/src/import.rs)', () {
    test('are normalised', () {
      expect(normalizeBuildingCode('A1'), 'A-1');
      expect(normalizeBuildingCode('C-13'), 'C-13');
      expect(normalizeBuildingCode('D-8a'), 'D-8a');
      for (final invalid in ['c-1', 'ABC-1', 'A-123', 'A-1ab', 'Strefa', '']) {
        expect(normalizeBuildingCode(invalid), isNull, reason: invalid);
      }
    });

    test('come from ref or from the start of the name', () {
      expect(buildingCodeAndName({'ref': 'A-2', 'name': 'A-2'}), ('A-2', null));
      expect(buildingCodeAndName({'ref': 'A1', 'name': 'A-1 / Budynek główny'}), ('A-1', 'Budynek główny'));
      expect(buildingCodeAndName({'ref': 'C3;C4', 'name': 'C-3/C-4'}), ('C-3/C-4', null));
      expect(buildingCodeAndName({'name': 'C-7'}), ('C-7', null));
      expect(buildingCodeAndName({'ref': 'C-18', 'name': 'Strefa Kultury Studenckiej'}), (
        'C-18',
        'Strefa Kultury Studenckiej',
      ));
      expect(buildingCodeAndName({'name': 'Hala sportowa'}), isNull);
    });
  });

  group('bundled OSM dumps', () {
    final buildings = parseBuildings(File('assets/data/budynki_pwr.geojson').readAsStringSync());
    final dwarves = parseDwarves(File('assets/data/krasnale.geojson').readAsStringSync());

    test('contain the campus buildings with distinct codes', () {
      expect(buildings, hasLength(50));
      expect(buildings.map((b) => b.code).toSet(), hasLength(50));
      final mainBuilding = buildings.firstWhere((b) => b.code == 'A-1');
      expect(mainBuilding.name, 'Budynek główny');
      expect(mainBuilding.parts.single.holes, hasLength(1));
    });

    test('place the sample player inside C-13', () {
      final c13 = buildings.firstWhere((b) => b.code == 'C-13');
      expect(c13.contains(SampleData.playerPosition), isTrue);
      expect(buildings.where((b) => b.contains(SampleData.playerPosition)), hasLength(1));
    });

    test('contain named dwarfs in Wrocław', () {
      expect(dwarves.length, greaterThan(500));
      expect(dwarves.every((d) => d.name.isNotEmpty), isTrue);
      expect(dwarves.map((d) => d.id).toSet(), hasLength(dwarves.length));
    });
  });
}
