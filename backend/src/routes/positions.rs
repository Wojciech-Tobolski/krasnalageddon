use axum::Json;
use axum::extract::State;
use axum::http::StatusCode;
use chrono::{DateTime, Utc};
use serde::{Deserialize, Serialize};

use crate::auth::CurrentPlayer;
use crate::error::{ApiError, JsonBody};
use crate::validation::{validate_accuracy, validate_coordinates, validate_position_age};

use super::AppState;

#[derive(Deserialize)]
pub struct RecordPositionRequest {
    pub lat: f64,
    pub lon: f64,
    pub accuracy_m: f32,
    #[serde(default)]
    pub age_s: f64,
    #[serde(default)]
    pub is_mocked: bool,
}

#[derive(Serialize)]
pub struct RecordPositionResponse {
    pub id: i64,
    pub received_at: DateTime<Utc>,
}

/// Records a GPS position in `player_positions`, updates `players.last_seen_at`,
/// and purges entries older than the retention window (FR7.2, FR7.3, NFR5.2).
pub async fn record_position(
    State(state): State<AppState>,
    player: CurrentPlayer,
    JsonBody(body): JsonBody<RecordPositionRequest>,
) -> Result<(StatusCode, Json<RecordPositionResponse>), ApiError> {
    validate_coordinates(body.lat, body.lon)?;
    validate_accuracy(body.accuracy_m)?;
    validate_position_age(body.age_s)?;

    let retention_hours = i32::try_from(state.game.position_retention_hours).unwrap_or(24);
    let mut tx = state.pool.begin().await?;

    let (id, received_at): (i64, DateTime<Utc>) = sqlx::query_as(
        "INSERT INTO player_positions (player_id, location, accuracy_m, is_mocked)
         VALUES ($1, ST_SetSRID(ST_MakePoint($2, $3), 4326)::geography, $4, $5)
         RETURNING id, received_at",
    )
    .bind(player.id)
    .bind(body.lon)
    .bind(body.lat)
    .bind(body.accuracy_m)
    .bind(body.is_mocked)
    .fetch_one(&mut *tx)
    .await?;

    sqlx::query("UPDATE players SET last_seen_at = $2 WHERE id = $1")
        .bind(player.id)
        .bind(received_at)
        .execute(&mut *tx)
        .await?;

    sqlx::query(
        "DELETE FROM player_positions
         WHERE player_id = $1
           AND received_at < $2 - make_interval(hours => $3)",
    )
    .bind(player.id)
    .bind(received_at)
    .bind(retention_hours)
    .execute(&mut *tx)
    .await?;

    tx.commit().await?;

    Ok((
        StatusCode::CREATED,
        Json(RecordPositionResponse { id, received_at }),
    ))
}
