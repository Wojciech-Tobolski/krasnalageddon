import 'package:flutter/services.dart';

import 'game_snapshot.dart';
import 'geojson.dart';
import 'models.dart';
import 'sample_data.dart';

abstract interface class GameRepository {
  Future<List<Major>> majors();
  Future<GameSnapshot> snapshot({required int myMajorId});
}

/// Sprint 2: OSM dumps bundled with the app and sample game state.
/// Sprint 3 replaces it with a repository talking to the server.
class SampleGameRepository implements GameRepository {
  SampleGameRepository(this._bundle);

  final AssetBundle _bundle;

  @override
  Future<List<Major>> majors() async => SampleData.majors;

  @override
  Future<GameSnapshot> snapshot({required int myMajorId}) async => SampleData.snapshot(
    myMajorId: myMajorId,
    buildings: parseBuildings(await _bundle.loadString('assets/data/budynki_pwr.geojson')),
    dwarves: parseDwarves(await _bundle.loadString('assets/data/krasnale.geojson')),
  );
}
