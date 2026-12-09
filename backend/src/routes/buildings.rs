use std::collections::HashMap;

use axum::Json;
use axum::extract::State;
use chrono::{DateTime, Utc};
use serde::Serialize;
use serde_json::Value;

use crate::error::{ApiError, PathParam};

use super::AppState;
use super::majors::MajorSummary;

#[derive(Serialize)]
pub struct BuildingsResponse {
    pub buildings: Vec<BuildingListItem>,
}

#[derive(Serialize)]
pub struct BuildingListItem {
    pub id: i32,
    pub code: String,
    pub name: Option<String>,
    pub geometry: Value,
    pub controlling_major_id: Option<i16>,
    pub controlling_major: Option<MajorSummary>,
    pub controlled_since: Option<DateTime<Utc>>,
    pub counts: Vec<BuildingMajorCount>,
}

#[derive(Serialize)]
pub struct BuildingMajorCount {
    pub major_id: i16,
    pub dwarves: i32,
}

#[derive(sqlx::FromRow)]
struct BuildingRow {
    id: i32,
    code: String,
    name: Option<String>,
    geometry: Value,
    controlling_major_id: Option<i16>,
    controlled_since: Option<DateTime<Utc>>,
    controlling_major_name: Option<String>,
    controlling_major_short_name: Option<String>,
    controlling_major_color: Option<String>,
}

impl BuildingRow {
    fn controlling_major(&self) -> Option<MajorSummary> {
        Some(MajorSummary {
            id: self.controlling_major_id?,
            name: self.controlling_major_name.clone()?,
            short_name: self.controlling_major_short_name.clone()?,
            color: self.controlling_major_color.clone()?,
        })
    }
}

#[derive(sqlx::FromRow)]
struct BuildingCountRow {
    building_id: i32,
    major_id: i16,
    dwarves: i32,
}

/// Lists all campus buildings with GeoJSON outlines and current control state (FR1.2, FR1.3).
pub async fn list_buildings(
    State(state): State<AppState>,
) -> Result<Json<BuildingsResponse>, ApiError> {
    let rows = sqlx::query_as::<_, BuildingRow>(
        "SELECT b.id,
                b.code,
                b.name,
                ST_AsGeoJSON(b.geom::geometry)::jsonb AS geometry,
                b.controlling_major_id,
                b.controlled_since,
                m.name AS controlling_major_name,
                m.short_name AS controlling_major_short_name,
                m.color AS controlling_major_color
         FROM buildings b
         LEFT JOIN majors m ON m.id = b.controlling_major_id
         ORDER BY b.code ASC",
    )
    .fetch_all(&state.pool)
    .await?;

    let count_rows = sqlx::query_as::<_, BuildingCountRow>(
        "SELECT building_id, major_id, dwarves
         FROM building_major_counts
         ORDER BY building_id ASC, dwarves DESC, major_id ASC",
    )
    .fetch_all(&state.pool)
    .await?;

    let mut counts_by_building: HashMap<i32, Vec<BuildingMajorCount>> = HashMap::new();
    for count in count_rows {
        counts_by_building
            .entry(count.building_id)
            .or_default()
            .push(BuildingMajorCount {
                major_id: count.major_id,
                dwarves: count.dwarves,
            });
    }

    let buildings = rows
        .into_iter()
        .map(|row| {
            let controlling_major = row.controlling_major();
            let counts = counts_by_building.remove(&row.id).unwrap_or_default();
            BuildingListItem {
                id: row.id,
                code: row.code,
                name: row.name,
                geometry: row.geometry,
                controlling_major_id: row.controlling_major_id,
                controlling_major,
                controlled_since: row.controlled_since,
                counts,
            }
        })
        .collect();

    Ok(Json(BuildingsResponse { buildings }))
}

#[derive(Serialize)]
pub struct BuildingDetailsResponse {
    pub id: i32,
    pub code: String,
    pub name: Option<String>,
    pub geometry: Value,
    pub controlling_major_id: Option<i16>,
    pub controlling_major: Option<MajorSummary>,
    pub controlled_since: Option<DateTime<Utc>>,
    pub total_dwarves: i64,
    pub counts: Vec<BuildingMajorBreakdown>,
}

#[derive(Serialize, sqlx::FromRow)]
pub struct BuildingMajorBreakdown {
    pub major_id: i16,
    pub name: String,
    pub short_name: String,
    pub color: String,
    pub dwarves: i32,
}

/// Returns details of a single building and placed dwarf counts per major (FR3.1, FR3.2).
pub async fn get_building(
    State(state): State<AppState>,
    PathParam(building_id): PathParam<i32>,
) -> Result<Json<BuildingDetailsResponse>, ApiError> {
    let row = sqlx::query_as::<_, BuildingRow>(
        "SELECT b.id,
                b.code,
                b.name,
                ST_AsGeoJSON(b.geom::geometry)::jsonb AS geometry,
                b.controlling_major_id,
                b.controlled_since,
                m.name AS controlling_major_name,
                m.short_name AS controlling_major_short_name,
                m.color AS controlling_major_color
         FROM buildings b
         LEFT JOIN majors m ON m.id = b.controlling_major_id
         WHERE b.id = $1",
    )
    .bind(building_id)
    .fetch_optional(&state.pool)
    .await?;

    let Some(row) = row else {
        return Err(ApiError::not_found(
            "building_not_found",
            "Nie znaleziono budynku o podanym identyfikatorze.",
        ));
    };

    let counts = sqlx::query_as::<_, BuildingMajorBreakdown>(
        "SELECT bmc.major_id,
                m.name,
                m.short_name,
                m.color,
                bmc.dwarves
         FROM building_major_counts bmc
         JOIN majors m ON m.id = bmc.major_id
         WHERE bmc.building_id = $1
         ORDER BY bmc.dwarves DESC,
                  (bmc.major_id IS NOT DISTINCT FROM $2) DESC,
                  bmc.major_id ASC",
    )
    .bind(row.id)
    .bind(row.controlling_major_id)
    .fetch_all(&state.pool)
    .await?;

    let total_dwarves: i64 = counts.iter().map(|entry| i64::from(entry.dwarves)).sum();
    let controlling_major = row.controlling_major();

    Ok(Json(BuildingDetailsResponse {
        id: row.id,
        code: row.code,
        name: row.name,
        geometry: row.geometry,
        controlling_major_id: row.controlling_major_id,
        controlling_major,
        controlled_since: row.controlled_since,
        total_dwarves,
        counts,
    }))
}
