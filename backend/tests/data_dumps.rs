//! Sanity checks of the committed Overpass dumps; they run without a database.

use std::collections::HashSet;
use std::path::Path;

use krasnale_backend::import;

fn dump(file: &str) -> import::FeatureCollection {
    let path = Path::new(env!("CARGO_MANIFEST_DIR"))
        .join("../database/data")
        .join(file);
    import::read_collection(&path).unwrap()
}

#[test]
fn every_campus_building_has_a_distinct_code() {
    let (records, skipped) = import::building_records(&dump("budynki_pwr.geojson"));
    assert_eq!(skipped, 0);
    let codes: HashSet<_> = records.iter().map(|record| record.code.as_str()).collect();
    assert_eq!(codes.len(), records.len());
    for code in ["A-1", "B-1", "C-3/C-4", "C-13", "D-20", "H-14"] {
        assert!(codes.contains(code), "missing {code}");
    }
}

#[test]
fn every_dwarf_has_a_name_and_lies_in_wroclaw() {
    let (records, skipped) = import::dwarf_records(&dump("krasnale.geojson"));
    assert_eq!(skipped, 0);
    assert!(records.len() > 500);
    assert!(
        records
            .iter()
            .all(|r| (16.7..17.3).contains(&r.lon) && (51.0..51.25).contains(&r.lat))
    );
}
