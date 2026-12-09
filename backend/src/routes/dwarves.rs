use axum::Json;
use axum::extract::State;
use serde::{Deserialize, Serialize};

use crate::auth::CurrentPlayer;
use crate::error::{ApiError, PathParam, QueryParams};
use crate::validation::validate_coordinates;

use super::AppState;

#[derive(Deserialize)]
pub struct NearbyQuery {
    pub lat: f64,
    pub lon: f64,
}

#[derive(Deserialize)]
pub struct OptionalLocationQuery {
    pub lat: Option<f64>,
    pub lon: Option<f64>,
}

#[derive(Serialize)]
pub struct NearbyDwarvesResponse {
    pub radius_m: f64,
    pub dwarves: Vec<NearbyDwarf>,
}

#[derive(Serialize)]
pub struct NearbyDwarf {
    pub id: i32,
    pub name: String,
    pub lat: f64,
    pub lon: f64,
    pub distance_m: f64,
    pub collected: bool,
    pub in_range: bool,
    pub placed_in_building_code: Option<String>,
    pub artist: Option<String>,
    pub near_building: Option<String>,
    pub collectors: i64,
}

#[derive(sqlx::FromRow)]
struct NearbyDwarfRow {
    id: i32,
    name: String,
    lat: f64,
    lon: f64,
    distance_m: f64,
    collected: bool,
    placed_in_building_code: Option<String>,
    artist: Option<String>,
    near_building: Option<String>,
    collectors: i64,
}

/// Lists dwarfs within the configured radius (default 500 m) of `(lat, lon)` (FR1.6).
/// Uses `ST_DWithin` on the `geography` column so PostgreSQL uses `dwarves_location_gix`.
pub async fn list_nearby_dwarves(
    State(state): State<AppState>,
    player: CurrentPlayer,
    QueryParams(query): QueryParams<NearbyQuery>,
) -> Result<Json<NearbyDwarvesResponse>, ApiError> {
    validate_coordinates(query.lat, query.lon)?;

    let radius_m = state.game.nearby_radius_m;
    let collect_radius_m = state.game.collect_radius_m;
    let near_building_radius_m = state.game.near_building_radius_m;

    let rows = sqlx::query_as::<_, NearbyDwarfRow>(
        "SELECT d.id,
                d.name,
                ST_Y(d.location::geometry) AS lat,
                ST_X(d.location::geometry) AS lon,
                ST_Distance(
                    d.location,
                    ST_SetSRID(ST_MakePoint($1, $2), 4326)::geography
                ) AS distance_m,
                (pd.dwarf_id IS NOT NULL) AS collected,
                pb.code AS placed_in_building_code,
                d.osm_tags->>'artist_name' AS artist,
                nb.code AS near_building,
                (SELECT count(*)::BIGINT
                 FROM player_dwarves pd2
                 WHERE pd2.dwarf_id = d.id) AS collectors
         FROM dwarves d
         LEFT JOIN player_dwarves pd
             ON pd.dwarf_id = d.id AND pd.player_id = $3
         LEFT JOIN buildings pb
             ON pb.id = pd.building_id
         LEFT JOIN LATERAL (
             SELECT b.code
             FROM buildings b
             WHERE ST_DWithin(b.geom, d.location, $5)
             ORDER BY ST_Distance(b.geom, d.location) ASC
             LIMIT 1
         ) nb ON true
         WHERE ST_DWithin(
             d.location,
             ST_SetSRID(ST_MakePoint($1, $2), 4326)::geography,
             $4
         )
         ORDER BY distance_m ASC, d.id ASC",
    )
    .bind(query.lon)
    .bind(query.lat)
    .bind(player.id)
    .bind(radius_m)
    .bind(near_building_radius_m)
    .fetch_all(&state.pool)
    .await?;

    let dwarves = rows
        .into_iter()
        .map(|row| {
            let in_range = !row.collected && row.distance_m <= collect_radius_m;
            NearbyDwarf {
                id: row.id,
                name: row.name,
                lat: row.lat,
                lon: row.lon,
                distance_m: row.distance_m,
                collected: row.collected,
                in_range,
                placed_in_building_code: row.placed_in_building_code,
                artist: row.artist,
                near_building: row.near_building,
                collectors: row.collectors,
            }
        })
        .collect();

    Ok(Json(NearbyDwarvesResponse { radius_m, dwarves }))
}

#[derive(Serialize)]
pub struct DwarfDetailsResponse {
    pub id: i32,
    pub osm_type: String,
    pub osm_id: i64,
    pub name: String,
    pub lat: f64,
    pub lon: f64,
    pub distance_m: Option<f64>,
    pub collect_radius_m: f64,
    pub collected: bool,
    pub in_range: bool,
    pub placed_in_building_code: Option<String>,
    pub artist: Option<String>,
    pub description: Option<String>,
    pub near_building: Option<String>,
    pub collectors: i64,
}

#[derive(sqlx::FromRow)]
struct DwarfDetailsRow {
    id: i32,
    osm_type: String,
    osm_id: i64,
    name: String,
    lat: f64,
    lon: f64,
    distance_m: Option<f64>,
    collected: bool,
    placed_in_building_code: Option<String>,
    artist: Option<String>,
    description: Option<String>,
    near_building: Option<String>,
    collectors: i64,
}

/// Returns details of a single dwarf, optionally computing distance from `(lat, lon)` (FR2.1).
pub async fn get_dwarf(
    State(state): State<AppState>,
    player: CurrentPlayer,
    PathParam(dwarf_id): PathParam<i32>,
    QueryParams(query): QueryParams<OptionalLocationQuery>,
) -> Result<Json<DwarfDetailsResponse>, ApiError> {
    let coords = match (query.lat, query.lon) {
        (Some(lat), Some(lon)) => {
            validate_coordinates(lat, lon)?;
            Some((lon, lat))
        }
        (None, None) => None,
        _ => {
            return Err(ApiError::bad_request(
                "invalid_coordinates",
                "Parametry lat i lon muszą zostać podane razem.",
            ));
        }
    };

    let (lon, lat) = match coords {
        Some((lon, lat)) => (Some(lon), Some(lat)),
        None => (None, None),
    };

    let collect_radius_m = state.game.collect_radius_m;
    let near_building_radius_m = state.game.near_building_radius_m;

    let row = sqlx::query_as::<_, DwarfDetailsRow>(
        "SELECT d.id,
                d.osm_type,
                d.osm_id,
                d.name,
                ST_Y(d.location::geometry) AS lat,
                ST_X(d.location::geometry) AS lon,
                CASE
                    WHEN $1::DOUBLE PRECISION IS NOT NULL AND $2::DOUBLE PRECISION IS NOT NULL
                    THEN ST_Distance(
                        d.location,
                        ST_SetSRID(ST_MakePoint($1, $2), 4326)::geography
                    )
                END AS distance_m,
                (pd.dwarf_id IS NOT NULL) AS collected,
                pb.code AS placed_in_building_code,
                d.osm_tags->>'artist_name' AS artist,
                COALESCE(d.osm_tags->>'description:pl', d.osm_tags->>'description') AS description,
                nb.code AS near_building,
                (SELECT count(*)::BIGINT
                 FROM player_dwarves pd2
                 WHERE pd2.dwarf_id = d.id) AS collectors
         FROM dwarves d
         LEFT JOIN player_dwarves pd
             ON pd.dwarf_id = d.id AND pd.player_id = $3
         LEFT JOIN buildings pb
             ON pb.id = pd.building_id
         LEFT JOIN LATERAL (
             SELECT b.code
             FROM buildings b
             WHERE ST_DWithin(b.geom, d.location, $5)
             ORDER BY ST_Distance(b.geom, d.location) ASC
             LIMIT 1
         ) nb ON true
         WHERE d.id = $4",
    )
    .bind(lon)
    .bind(lat)
    .bind(player.id)
    .bind(dwarf_id)
    .bind(near_building_radius_m)
    .fetch_optional(&state.pool)
    .await?;

    let Some(row) = row else {
        return Err(ApiError::not_found(
            "dwarf_not_found",
            "Nie znaleziono krasnala o podanym identyfikatorze.",
        ));
    };

    let in_range = !row.collected && row.distance_m.is_some_and(|d| d <= collect_radius_m);

    Ok(Json(DwarfDetailsResponse {
        id: row.id,
        osm_type: row.osm_type,
        osm_id: row.osm_id,
        name: row.name,
        lat: row.lat,
        lon: row.lon,
        distance_m: row.distance_m,
        collect_radius_m,
        collected: row.collected,
        in_range,
        placed_in_building_code: row.placed_in_building_code,
        artist: row.artist,
        description: row.description,
        near_building: row.near_building,
        collectors: row.collectors,
    }))
}
