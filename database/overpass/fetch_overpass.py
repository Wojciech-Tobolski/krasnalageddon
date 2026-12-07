"""Runs the Overpass QL queries from this directory and saves the results as GeoJSON.

The output mimics the GeoJSON export of Overpass Turbo (feature properties are the
OSM tags plus "@id" such as "node/123"), so a file exported by hand from
https://overpass-turbo.eu can replace a generated one.

Usage (from the repository root):
    python database/overpass/fetch_overpass.py              # all *.overpassql files
    python database/overpass/fetch_overpass.py krasnale     # selected queries
"""

from __future__ import annotations

import json
import sys
import time
import urllib.error
import urllib.parse
import urllib.request
from pathlib import Path

QUERY_DIR = Path(__file__).resolve().parent
DATA_DIR = QUERY_DIR.parent / "data"
ENDPOINTS = [
    "https://overpass-api.de/api/interpreter",
    "https://overpass.kumi.systems/api/interpreter",
    "https://overpass.private.coffee/api/interpreter",
]
USER_AGENT = "krasnalageddon/0.2 (student project, Politechnika Wroclawska)"
ROUNDS = 4
TYPE_ORDER = {"node": 0, "way": 1, "relation": 2}

Coord = tuple[float, float]
Ring = list[Coord]


def run_query(query: str) -> dict:
    """POSTs the query to the first Overpass endpoint that answers with valid JSON."""
    body = urllib.parse.urlencode({"data": query}).encode()
    for round_no in range(1, ROUNDS + 1):
        for endpoint in ENDPOINTS:
            request = urllib.request.Request(endpoint, data=body, headers={"User-Agent": USER_AGENT})
            try:
                with urllib.request.urlopen(request, timeout=240) as response:
                    result = json.loads(response.read())
            except (urllib.error.URLError, TimeoutError, ValueError) as error:
                print(f"  {endpoint}: {error}", file=sys.stderr)
                continue
            if "runtime error" in result.get("remark", ""):
                raise RuntimeError(f"Overpass error: {result['remark']}")
            print(f"  {endpoint}: {len(result['elements'])} elements")
            return result
        if round_no < ROUNDS:
            time.sleep(15 * round_no)
    raise RuntimeError("no Overpass endpoint returned a valid answer")


def coords(points: list[dict]) -> Ring:
    return [(round(p["lon"], 7), round(p["lat"], 7)) for p in points]


def join_rings(segments: list[Ring]) -> list[Ring]:
    """Joins open way segments of a multipolygon into closed rings."""
    pending = [list(s) for s in segments if len(s) >= 2]
    rings: list[Ring] = []
    while pending:
        ring = pending.pop(0)
        while ring[0] != ring[-1]:
            for i, seg in enumerate(pending):
                if seg[0] == ring[-1]:
                    ring += seg[1:]
                elif seg[-1] == ring[-1]:
                    ring += seg[-2::-1]
                elif seg[-1] == ring[0]:
                    ring = seg[:-1] + ring
                elif seg[0] == ring[0]:
                    ring = seg[:0:-1] + ring
                else:
                    continue
                pending.pop(i)
                break
            else:
                break
        if ring[0] == ring[-1] and len(ring) >= 4:
            rings.append(ring)
    return rings


def point_in_ring(point: Coord, ring: Ring) -> bool:
    x, y = point
    inside = False
    for (x1, y1), (x2, y2) in zip(ring, ring[1:] + ring[:1]):
        if (y1 > y) != (y2 > y) and x < (x2 - x1) * (y - y1) / (y2 - y1) + x1:
            inside = not inside
    return inside


def relation_geometry(element: dict) -> dict | None:
    members = [m for m in element.get("members", []) if m["type"] == "way" and m.get("geometry")]
    outers = join_rings([coords(m["geometry"]) for m in members if m.get("role") != "inner"])
    inners = join_rings([coords(m["geometry"]) for m in members if m.get("role") == "inner"])
    if not outers:
        return None
    polygons = [[outer] for outer in outers]
    for inner in inners:
        for polygon in polygons:
            if point_in_ring(inner[0], polygon[0]):
                polygon.append(inner)
                break
    if len(polygons) == 1:
        return {"type": "Polygon", "coordinates": polygons[0]}
    return {"type": "MultiPolygon", "coordinates": polygons}


def element_geometry(element: dict) -> dict | None:
    kind = element["type"]
    if kind == "node":
        return {"type": "Point", "coordinates": [round(element["lon"], 7), round(element["lat"], 7)]}
    if kind == "way" and element.get("geometry"):
        ring = coords(element["geometry"])
        if ring[0] == ring[-1] and len(ring) >= 4:
            return {"type": "Polygon", "coordinates": [ring]}
        return {"type": "LineString", "coordinates": ring}
    if kind == "relation":
        return relation_geometry(element)
    return None


def to_geojson(result: dict) -> tuple[dict, int]:
    features = []
    skipped = 0
    for element in sorted(result["elements"], key=lambda e: (TYPE_ORDER[e["type"]], e["id"])):
        geometry = element_geometry(element)
        if geometry is None:
            skipped += 1
            continue
        osm_id = f"{element['type']}/{element['id']}"
        properties = {"@id": osm_id, **element.get("tags", {})}
        features.append({"type": "Feature", "properties": properties, "geometry": geometry, "id": osm_id})
    collection = {
        "type": "FeatureCollection",
        "generator": "database/overpass/fetch_overpass.py (Overpass API)",
        "copyright": "The data included in this document is from www.openstreetmap.org. "
        "The data is made available under ODbL.",
        "timestamp": result.get("osm3s", {}).get("timestamp_osm_base", ""),
        "features": features,
    }
    return collection, skipped


def write_geojson(collection: dict, path: Path) -> None:
    """Writes one feature per line, which keeps the dumps readable and diff-friendly."""
    header = {k: v for k, v in collection.items() if k != "features"}
    lines = [json.dumps(f, ensure_ascii=False, separators=(",", ":")) for f in collection["features"]]
    text = json.dumps(header, ensure_ascii=False)[:-1] + ', "features": [\n' + ",\n".join(lines) + "\n]}\n"
    path.write_text(text, encoding="utf-8")


def main(names: list[str]) -> None:
    queries = sorted(QUERY_DIR.glob("*.overpassql"))
    if names:
        queries = [q for q in queries if q.stem in names]
        missing = set(names) - {q.stem for q in queries}
        if missing:
            raise SystemExit(f"unknown queries: {', '.join(sorted(missing))}")
    DATA_DIR.mkdir(exist_ok=True)
    for query_file in queries:
        print(f"{query_file.name}:")
        result = run_query(query_file.read_text(encoding="utf-8"))
        collection, skipped = to_geojson(result)
        target = DATA_DIR / f"{query_file.stem}.geojson"
        write_geojson(collection, target)
        note = f", {skipped} skipped (no geometry)" if skipped else ""
        print(f"  -> {target.relative_to(QUERY_DIR.parents[1])}: {len(collection['features'])} features{note}")


if __name__ == "__main__":
    main(sys.argv[1:])
