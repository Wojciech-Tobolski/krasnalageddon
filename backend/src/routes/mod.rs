mod buildings;
mod config;
mod dwarves;
mod health;
mod majors;
mod players;
mod positions;

use std::sync::Arc;

use axum::Router;
use axum::routing::{get, post};
use sqlx::PgPool;
use tower_http::trace::TraceLayer;

use crate::config::GameConfig;

#[derive(Clone)]
pub struct AppState {
    pub pool: PgPool,
    pub game: Arc<GameConfig>,
}

pub fn router(pool: PgPool, game: GameConfig) -> Router {
    let api_v1 = Router::new()
        .route("/config", get(config::get_config))
        .route("/majors", get(majors::list_majors))
        .route("/players", post(players::register_player))
        .route("/me", get(players::get_me))
        .route("/positions", post(positions::record_position))
        .route("/dwarves", get(dwarves::list_nearby_dwarves))
        .route("/dwarves/{id}", get(dwarves::get_dwarf))
        .route("/buildings", get(buildings::list_buildings))
        .route("/buildings/{id}", get(buildings::get_building));

    Router::new()
        .route("/health", get(health::health))
        .nest("/api/v1", api_v1)
        .layer(TraceLayer::new_for_http())
        .with_state(AppState {
            pool,
            game: Arc::new(game),
        })
}
