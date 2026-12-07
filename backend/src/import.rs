//! Import of the Overpass GeoJSON dumps into PostGIS (FR8.3). Re-running the import
//! updates rows whose data changed and leaves the others untouched.

use std::fmt;
use std::path::Path;

use anyhow::{Context, Result};
use serde::Deserialize;
use serde_json::{Map, Value};
use sqlx::PgPool;

#[derive(Debug, Deserialize)]
pub struct FeatureCollection {
    pub features: Vec<Feature>,
}

#[derive(Debug, Deserialize)]
pub struct Feature {
    #[serde(default)]
    pub properties: Map<String, Value>,
    pub geometry: Option<Value>,
}

pub fn read_collection(path: &Path) -> Result<FeatureCollection> {
    let text =
        std::fs::read_to_string(path).with_context(|| format!("cannot read {}", path.display()))?;
    serde_json::from_str(&text)
        .with_context(|| format!("{} is not a GeoJSON FeatureCollection", path.display()))
}

/// OSM element taken from the Overpass Turbo "@id" property, e.g. "node/123".
#[derive(Debug, Clone, PartialEq, Eq)]
pub struct OsmRef {
    pub kind: String,
    pub id: i64,
}

impl OsmRef {
    pub fn parse(value: &str) -> Option<Self> {
        let (kind, id) = value.split_once('/')?;
        if !matches!(kind, "node" | "way" | "relation") {
            return None;
        }
        Some(Self {
            kind: kind.to_owned(),
            id: id.parse().ok()?,
        })
    }
}

impl fmt::Display for OsmRef {
    fn fmt(&self, f: &mut fmt::Formatter<'_>) -> fmt::Result {
        write!(f, "{}/{}", self.kind, self.id)
    }
}

#[derive(Debug, Clone, PartialEq)]
pub struct DwarfRecord {
    pub osm: OsmRef,
    pub name: String,
    pub lon: f64,
    pub lat: f64,
    pub tags: Value,
}

#[derive(Debug, Clone, PartialEq)]
pub struct BuildingRecord {
    pub osm: OsmRef,
    pub code: String,
    pub name: Option<String>,
    pub geometry: Value,
    pub tags: Value,
}

#[derive(Debug, Default, Clone, Copy, PartialEq, Eq)]
pub struct ImportStats {
    pub inserted: u64,
    pub updated: u64,
    pub unchanged: u64,
}

fn osm_ref(properties: &Map<String, Value>) -> Option<OsmRef> {
    properties.get("@id")?.as_str().and_then(OsmRef::parse)
}

/// OSM tags without the Overpass Turbo meta properties ("@id", "@relations", ...).
fn osm_tags(properties: &Map<String, Value>) -> Map<String, Value> {
    properties
        .iter()
        .filter(|(key, _)| !key.starts_with('@'))
        .map(|(key, value)| (key.clone(), value.clone()))
        .collect()
}

pub fn dwarf_record(feature: &Feature) -> Option<DwarfRecord> {
    let geometry = feature.geometry.as_ref()?;
    if geometry.get("type")?.as_str()? != "Point" {
        return None;
    }
    let coordinates = geometry.get("coordinates")?.as_array()?;
    let (lon, lat) = (
        coordinates.first()?.as_f64()?,
        coordinates.get(1)?.as_f64()?,
    );
    let name = feature.properties.get("name")?.as_str()?.trim();
    if name.is_empty() || !(-180.0..=180.0).contains(&lon) || !(-90.0..=90.0).contains(&lat) {
        return None;
    }
    Some(DwarfRecord {
        osm: osm_ref(&feature.properties)?,
        name: name.to_owned(),
        lon,
        lat,
        tags: Value::Object(osm_tags(&feature.properties)),
    })
}

pub fn building_record(feature: &Feature) -> Option<BuildingRecord> {
    let geometry = feature.geometry.as_ref()?;
    if !matches!(geometry.get("type")?.as_str()?, "Polygon" | "MultiPolygon") {
        return None;
    }
    let tags = osm_tags(&feature.properties);
    let (code, name) = building_code_and_name(&tags)?;
    Some(BuildingRecord {
        osm: osm_ref(&feature.properties)?,
        code,
        name,
        geometry: geometry.clone(),
        tags: Value::Object(tags),
    })
}

/// Records parsed from a dump and the number of features that were skipped.
pub fn dwarf_records(collection: &FeatureCollection) -> (Vec<DwarfRecord>, usize) {
    let records: Vec<_> = collection
        .features
        .iter()
        .filter_map(dwarf_record)
        .collect();
    let skipped = collection.features.len() - records.len();
    (records, skipped)
}

pub fn building_records(collection: &FeatureCollection) -> (Vec<BuildingRecord>, usize) {
    let records: Vec<_> = collection
        .features
        .iter()
        .filter_map(building_record)
        .collect();
    let skipped = collection.features.len() - records.len();
    (records, skipped)
}

/// Normalises a PWr building code: "A1" -> "A-1", "C-13" -> "C-13", "D-8a" -> "D-8a".
pub fn normalize_code(raw: &str) -> Option<String> {
    let raw = raw.trim();
    let letters: String = raw.chars().take_while(char::is_ascii_uppercase).collect();
    let rest = &raw[letters.len()..];
    let rest = rest.strip_prefix('-').unwrap_or(rest);
    let digits: String = rest.chars().take_while(char::is_ascii_digit).collect();
    let suffix = &rest[digits.len()..];
    let suffix_ok =
        suffix.is_empty() || (suffix.len() == 1 && suffix.chars().all(|c| c.is_ascii_lowercase()));
    let valid = (1..=2).contains(&letters.len()) && (1..=2).contains(&digits.len()) && suffix_ok;
    valid.then(|| format!("{letters}-{digits}{suffix}"))
}

fn joined_codes(raw: &str, separators: &[char]) -> Option<String> {
    let codes = raw
        .split(separators)
        .map(normalize_code)
        .collect::<Option<Vec<_>>>()?;
    Some(codes.join("/"))
}

/// Building code and display name from OSM tags. The code comes from `ref`
/// ("A-2", "A1", "C3;C4") or from the start of `name` ("C-7", "C-3/C-4",
/// "A-1 / Budynek główny"); the rest of the name becomes the display name.
pub fn building_code_and_name(tags: &Map<String, Value>) -> Option<(String, Option<String>)> {
    let name = tags
        .get("name")
        .and_then(Value::as_str)
        .unwrap_or("")
        .trim();
    let first_word = name.split_whitespace().next().unwrap_or("");
    let name_code = joined_codes(first_word, &['/']);
    let display = match name_code {
        Some(_) => {
            name[first_word.len()..].trim_start_matches(|c: char| c == '/' || c.is_whitespace())
        }
        None => name,
    };
    let code = tags
        .get("ref")
        .and_then(Value::as_str)
        .and_then(|value| joined_codes(value, &[';', '/']))
        .or(name_code)?;
    let display = (!display.is_empty() && display != code).then(|| display.to_owned());
    Some((code, display))
}

pub async fn import_dwarves(pool: &PgPool, records: &[DwarfRecord]) -> Result<ImportStats> {
    let mut tx = pool.begin().await?;
    let mut stats = ImportStats::default();
    for record in records {
        let row: Option<(bool,)> = sqlx::query_as(
            "INSERT INTO dwarves (osm_type, osm_id, name, location, osm_tags)
             VALUES ($1, $2, $3, ST_SetSRID(ST_MakePoint($4, $5), 4326)::geography, $6::jsonb)
             ON CONFLICT (osm_type, osm_id) DO UPDATE
                SET name = EXCLUDED.name, location = EXCLUDED.location,
                    osm_tags = EXCLUDED.osm_tags, imported_at = now()
                WHERE dwarves.name IS DISTINCT FROM EXCLUDED.name
                   OR ST_AsEWKB(dwarves.location::geometry) IS DISTINCT FROM ST_AsEWKB(EXCLUDED.location::geometry)
                   OR dwarves.osm_tags IS DISTINCT FROM EXCLUDED.osm_tags
             RETURNING (xmax = 0)",
        )
        .bind(&record.osm.kind)
        .bind(record.osm.id)
        .bind(&record.name)
        .bind(record.lon)
        .bind(record.lat)
        .bind(record.tags.to_string())
        .fetch_optional(&mut *tx)
        .await
        .with_context(|| format!("cannot import dwarf {}", record.osm))?;
        match row {
            Some((true,)) => stats.inserted += 1,
            Some((false,)) => stats.updated += 1,
            None => stats.unchanged += 1,
        }
    }
    tx.commit().await?;
    Ok(stats)
}

/// Parts of one building (the same code) are merged into a single MultiPolygon.
pub async fn import_buildings(pool: &PgPool, records: &[BuildingRecord]) -> Result<ImportStats> {
    let mut tx = pool.begin().await?;
    sqlx::query(
        "CREATE TEMP TABLE staging_buildings (osm_ref TEXT, code TEXT, name TEXT, geom GEOMETRY, tags JSONB)
         ON COMMIT DROP",
    )
    .execute(&mut *tx)
    .await?;
    for record in records {
        sqlx::query(
            "INSERT INTO staging_buildings
             VALUES ($1, $2, $3,
                     ST_CollectionExtract(ST_MakeValid(ST_SetSRID(ST_GeomFromGeoJSON($4), 4326)), 3),
                     $5::jsonb)",
        )
        .bind(record.osm.to_string())
        .bind(&record.code)
        .bind(&record.name)
        .bind(record.geometry.to_string())
        .bind(record.tags.to_string())
        .execute(&mut *tx)
        .await
        .with_context(|| format!("invalid geometry of building {} ({})", record.code, record.osm))?;
    }
    let changed: Vec<(bool,)> = sqlx::query_as(
        "INSERT INTO buildings (code, name, osm_refs, geom, osm_tags)
         SELECT code,
                (array_agg(name ORDER BY osm_ref) FILTER (WHERE name IS NOT NULL))[1],
                array_agg(osm_ref ORDER BY osm_ref),
                ST_Multi(ST_Union(geom))::geography,
                (array_agg(tags ORDER BY osm_ref))[1]
         FROM staging_buildings
         GROUP BY code
         ON CONFLICT (code) DO UPDATE
            SET name = EXCLUDED.name, osm_refs = EXCLUDED.osm_refs, geom = EXCLUDED.geom,
                osm_tags = EXCLUDED.osm_tags, imported_at = now()
            WHERE buildings.name IS DISTINCT FROM EXCLUDED.name
               OR buildings.osm_refs IS DISTINCT FROM EXCLUDED.osm_refs
               OR ST_AsEWKB(buildings.geom::geometry) IS DISTINCT FROM ST_AsEWKB(EXCLUDED.geom::geometry)
               OR buildings.osm_tags IS DISTINCT FROM EXCLUDED.osm_tags
         RETURNING (xmax = 0)",
    )
    .fetch_all(&mut *tx)
    .await?;
    let codes: i64 = sqlx::query_scalar("SELECT count(DISTINCT code) FROM staging_buildings")
        .fetch_one(&mut *tx)
        .await?;
    tx.commit().await?;

    let inserted = changed.iter().filter(|(inserted,)| *inserted).count() as u64;
    let updated = changed.len() as u64 - inserted;
    Ok(ImportStats {
        inserted,
        updated,
        unchanged: codes as u64 - inserted - updated,
    })
}

#[cfg(test)]
mod tests {
    use serde_json::json;

    use super::*;

    fn tags(value: Value) -> Map<String, Value> {
        value.as_object().cloned().unwrap()
    }

    #[test]
    fn normalizes_building_codes() {
        assert_eq!(normalize_code("A1").as_deref(), Some("A-1"));
        assert_eq!(normalize_code("C-13").as_deref(), Some("C-13"));
        assert_eq!(normalize_code("D-8a").as_deref(), Some("D-8a"));
        for invalid in ["c-1", "ABC-1", "A-123", "A-1ab", "Strefa", ""] {
            assert_eq!(normalize_code(invalid), None, "{invalid}");
        }
    }

    #[test]
    fn takes_building_code_from_ref_or_name() {
        let cases = [
            (json!({"ref": "A-2", "name": "A-2"}), "A-2", None),
            (
                json!({"ref": "A1", "name": "A-1 / Budynek główny"}),
                "A-1",
                Some("Budynek główny"),
            ),
            (json!({"ref": "C3;C4", "name": "C-3/C-4"}), "C-3/C-4", None),
            (json!({"name": "C-7"}), "C-7", None),
            (
                json!({"ref": "C-18", "name": "Strefa Kultury Studenckiej"}),
                "C-18",
                Some("Strefa Kultury Studenckiej"),
            ),
        ];
        for (input, code, name) in cases {
            let expected = Some((code.to_owned(), name.map(str::to_owned)));
            assert_eq!(building_code_and_name(&tags(input)), expected, "{code}");
        }
        assert_eq!(
            building_code_and_name(&tags(json!({"name": "Hala sportowa"}))),
            None
        );
    }

    #[test]
    fn parses_dwarf_features() {
        let feature: Feature = serde_json::from_value(json!({
            "type": "Feature",
            "properties": {"@id": "node/373491427", "name": "Wykształciuch", "artwork_type": "dwarf"},
            "geometry": {"type": "Point", "coordinates": [17.0604602, 51.1073165]}
        }))
        .unwrap();
        let record = dwarf_record(&feature).unwrap();
        assert_eq!(
            record.osm,
            OsmRef {
                kind: "node".into(),
                id: 373_491_427
            }
        );
        assert_eq!(record.name, "Wykształciuch");
        assert_eq!((record.lon, record.lat), (17.0604602, 51.1073165));
        assert_eq!(
            record.tags,
            json!({"name": "Wykształciuch", "artwork_type": "dwarf"})
        );

        let unnamed: Feature = serde_json::from_value(json!({
            "properties": {"@id": "node/1"},
            "geometry": {"type": "Point", "coordinates": [17.0, 51.1]}
        }))
        .unwrap();
        assert_eq!(dwarf_record(&unnamed), None);
    }

    #[test]
    fn parses_osm_refs() {
        assert_eq!(
            OsmRef::parse("way/42"),
            Some(OsmRef {
                kind: "way".into(),
                id: 42
            })
        );
        assert_eq!(OsmRef::parse("area/42"), None);
        assert_eq!(OsmRef::parse("node/x"), None);
    }
}
