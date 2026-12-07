import 'dart:math' as math;

import 'package:latlong2/latlong.dart';

const _distance = Distance(roundResult: false);
const _metersPerDegree = 111320.0;

double metersBetween(LatLng a, LatLng b) => _distance.as(LengthUnit.Meter, a, b);

/// Local equirectangular projection in metres - accurate enough within a campus.
math.Point<double> _project(LatLng p, double refLatitude) =>
    math.Point(p.longitude * _metersPerDegree * math.cos(refLatitude * math.pi / 180), p.latitude * _metersPerDegree);

bool ringContains(List<LatLng> ring, LatLng point) {
  var inside = false;
  for (var i = 0, j = ring.length - 1; i < ring.length; j = i++) {
    final a = ring[i], b = ring[j];
    final crosses = (a.latitude > point.latitude) != (b.latitude > point.latitude);
    if (crosses &&
        point.longitude <
            (b.longitude - a.longitude) * (point.latitude - a.latitude) / (b.latitude - a.latitude) + a.longitude) {
      inside = !inside;
    }
  }
  return inside;
}

double distanceToRing(List<LatLng> ring, LatLng point) {
  final p = _project(point, point.latitude);
  var best = double.infinity;
  for (var i = 0; i < ring.length - 1; i++) {
    final a = _project(ring[i], point.latitude), b = _project(ring[i + 1], point.latitude);
    final d = b - a;
    final lengthSquared = d.x * d.x + d.y * d.y;
    final t = lengthSquared == 0 ? 0.0 : (((p.x - a.x) * d.x + (p.y - a.y) * d.y) / lengthSquared).clamp(0.0, 1.0);
    best = math.min(best, p.distanceTo(math.Point(a.x + t * d.x, a.y + t * d.y)));
  }
  return best;
}

/// Area in square metres (shoelace formula on the local projection).
double ringArea(List<LatLng> ring) {
  final ref = ring.first.latitude;
  var sum = 0.0;
  for (var i = 0; i < ring.length - 1; i++) {
    final a = _project(ring[i], ref), b = _project(ring[i + 1], ref);
    sum += a.x * b.y - b.x * a.y;
  }
  return sum.abs() / 2;
}

LatLng ringCentroid(List<LatLng> ring) {
  var area = 0.0, lat = 0.0, lon = 0.0;
  for (var i = 0; i < ring.length - 1; i++) {
    final a = ring[i], b = ring[i + 1];
    final cross = a.longitude * b.latitude - b.longitude * a.latitude;
    area += cross;
    lon += (a.longitude + b.longitude) * cross;
    lat += (a.latitude + b.latitude) * cross;
  }
  if (area == 0) return ring.first;
  return LatLng(lat / (3 * area), lon / (3 * area));
}
