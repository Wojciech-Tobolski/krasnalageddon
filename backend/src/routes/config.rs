use axum::Json;
use axum::extract::State;
use serde::Serialize;

use super::AppState;

/// Game parameters exposed to the mobile client (FR1, FR2, FR7; docs/WYMAGANIA.md 4.1).
#[derive(Serialize)]
pub struct PublicGameConfig {
    pub collect_radius_m: f64,
    pub nearby_radius_m: f64,
    pub building_tolerance_m: f64,
    pub max_accuracy_m: f64,
    pub max_position_age_seconds: u64,
    pub position_send_interval_seconds: u64,
    pub position_send_min_distance_m: f64,
    pub dwarves_refresh_distance_m: f64,
    pub buildings_refresh_interval_seconds: u64,
}

pub async fn get_config(State(state): State<AppState>) -> Json<PublicGameConfig> {
    let g = &state.game;
    Json(PublicGameConfig {
        collect_radius_m: g.collect_radius_m,
        nearby_radius_m: g.nearby_radius_m,
        building_tolerance_m: g.building_tolerance_m,
        max_accuracy_m: g.max_accuracy_m,
        max_position_age_seconds: g.max_position_age_seconds,
        position_send_interval_seconds: g.position_send_interval_seconds,
        position_send_min_distance_m: g.position_send_min_distance_m,
        dwarves_refresh_distance_m: g.dwarves_refresh_distance_m,
        buildings_refresh_interval_seconds: g.buildings_refresh_interval_seconds,
    })
}
