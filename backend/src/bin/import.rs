//! Loads the Overpass dumps from database/data into PostGIS (FR8.3).
//!
//! Usage: import [--dwarves FILE] [--buildings FILE]

use std::path::{Path, PathBuf};

use anyhow::{Context, Result, bail};
use krasnale_backend::import::{self, ImportStats};
use krasnale_backend::{config, db};

const DWARVES_FILE: &str = "database/data/krasnale.geojson";
const BUILDINGS_FILE: &str = "database/data/budynki_pwr.geojson";

#[tokio::main]
async fn main() -> Result<()> {
    dotenvy::dotenv().ok();
    let (dwarves_path, buildings_path) = parse_args()?;

    let (dwarves, dwarves_skipped) =
        import::dwarf_records(&import::read_collection(&dwarves_path)?);
    let (buildings, buildings_skipped) =
        import::building_records(&import::read_collection(&buildings_path)?);

    let pool = db::connect(&config::database_url()?).await?;
    db::migrate(&pool).await?;
    let stats = import::import_dwarves(&pool, &dwarves).await?;
    report("dwarves", &dwarves_path, stats, dwarves_skipped);
    let stats = import::import_buildings(&pool, &buildings).await?;
    report("buildings", &buildings_path, stats, buildings_skipped);
    Ok(())
}

fn report(label: &str, path: &Path, stats: ImportStats, skipped: usize) {
    println!(
        "{label:<9} {}: {} inserted, {} updated, {} unchanged, {} skipped",
        path.display(),
        stats.inserted,
        stats.updated,
        stats.unchanged,
        skipped
    );
}

fn parse_args() -> Result<(PathBuf, PathBuf)> {
    let mut dwarves = None;
    let mut buildings = None;
    let mut args = std::env::args().skip(1);
    while let Some(arg) = args.next() {
        match arg.as_str() {
            "--dwarves" => {
                dwarves = Some(PathBuf::from(
                    args.next().context("--dwarves needs a file")?,
                ))
            }
            "--buildings" => {
                buildings = Some(PathBuf::from(
                    args.next().context("--buildings needs a file")?,
                ))
            }
            "-h" | "--help" => {
                println!("usage: import [--dwarves FILE] [--buildings FILE]");
                std::process::exit(0);
            }
            other => bail!("unknown argument: {other} (see --help)"),
        }
    }
    let dwarves = match dwarves {
        Some(path) => path,
        None => default_path(DWARVES_FILE)?,
    };
    let buildings = match buildings {
        Some(path) => path,
        None => default_path(BUILDINGS_FILE)?,
    };
    Ok((dwarves, buildings))
}

/// Finds a default dump when the importer runs from the repository root or from backend/.
fn default_path(relative: &str) -> Result<PathBuf> {
    let cwd = std::env::current_dir()?;
    cwd.ancestors()
        .take(2)
        .map(|dir| dir.join(relative))
        .find(|path| path.exists())
        .with_context(|| format!("{relative} not found, pass the file explicitly"))
}
