import 'dart:convert';

import 'package:latlong2/latlong.dart';

import 'models.dart';

// Until Sprint 3 the app reads the raw Overpass dumps bundled as assets. The rules
// below must match the importer (backend/src/import.rs), which owns the data later.

final _codePattern = RegExp(r'^([A-Z]{1,2})-?(\d{1,2}[a-z]?)$');

/// "A1" -> "A-1", "C-13" -> "C-13", "D-8a" -> "D-8a".
String? normalizeBuildingCode(String raw) {
  final match = _codePattern.firstMatch(raw.trim());
  return match == null ? null : '${match[1]}-${match[2]}';
}

String? _joinedCodes(String raw, Pattern separators) {
  final codes = raw.split(separators).map(normalizeBuildingCode).toList();
  return codes.contains(null) ? null : codes.join('/');
}

/// Building code and display name: the code comes from `ref` ("A-2", "A1", "C3;C4")
/// or from the start of `name` ("C-7", "C-3/C-4", "A-1 / Budynek główny").
(String, String?)? buildingCodeAndName(Map<String, dynamic> tags) {
  final name = (tags['name'] as String? ?? '').trim();
  final firstWord = name.split(RegExp(r'\s+')).first;
  final nameCode = _joinedCodes(firstWord, '/');
  final rest = nameCode == null ? name : name.substring(firstWord.length).replaceFirst(RegExp(r'^[\s/]+'), '');
  final ref = tags['ref'] as String?;
  final code = (ref == null ? null : _joinedCodes(ref, RegExp('[;/]'))) ?? nameCode;
  if (code == null) return null;
  return (code, rest.isEmpty || rest == code ? null : rest);
}

List<Map<String, dynamic>> _features(String geojson) =>
    ((jsonDecode(geojson) as Map<String, dynamic>)['features'] as List).cast<Map<String, dynamic>>();

int? _osmId(Object? ref) => ref is String ? int.tryParse(ref.split('/').last) : null;

LatLng _point(List<dynamic> coordinates) =>
    LatLng((coordinates[1] as num).toDouble(), (coordinates[0] as num).toDouble());

List<LatLng> _ring(List<dynamic> coordinates) => [for (final p in coordinates) _point(p as List)];

List<Dwarf> parseDwarves(String geojson) => [for (final feature in _features(geojson)) ?_dwarf(feature)];

Dwarf? _dwarf(Map<String, dynamic> feature) {
  final properties = feature['properties'] as Map<String, dynamic>;
  final geometry = feature['geometry'] as Map<String, dynamic>?;
  final id = _osmId(properties['@id']);
  final name = (properties['name'] as String?)?.trim();
  if (geometry?['type'] != 'Point' || id == null || name == null || name.isEmpty) return null;
  return Dwarf(
    id: id,
    name: name,
    location: _point(geometry!['coordinates'] as List),
    artist: properties['artist_name'] as String?,
  );
}

/// Parts sharing a code are merged into one building, like in the database.
List<Building> parseBuildings(String geojson) {
  final parts = <String, List<BuildingPart>>{};
  final names = <String, String?>{};
  for (final feature in _features(geojson)) {
    final codeAndName = buildingCodeAndName(feature['properties'] as Map<String, dynamic>);
    final geometry = feature['geometry'] as Map<String, dynamic>?;
    final polygons = switch (geometry?['type']) {
      'Polygon' => [geometry!['coordinates'] as List],
      'MultiPolygon' => (geometry!['coordinates'] as List).cast<List>(),
      _ => const <List>[],
    };
    if (codeAndName == null || polygons.isEmpty) continue;
    final (code, name) = codeAndName;
    parts.putIfAbsent(code, () => []).addAll([
      for (final rings in polygons)
        BuildingPart(_ring(rings.first as List), [for (final hole in rings.skip(1)) _ring(hole as List)]),
    ]);
    names[code] ??= name;
  }
  return [for (final entry in parts.entries) Building(code: entry.key, name: names[entry.key], parts: entry.value)];
}
