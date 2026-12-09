use axum::Json;
use axum::extract::State;
use axum::http::StatusCode;
use chrono::{DateTime, Utc};
use serde::{Deserialize, Serialize};
use uuid::Uuid;

use crate::auth::CurrentPlayer;
use crate::error::{ApiError, JsonBody};

use super::AppState;
use super::majors::MajorSummary;

#[derive(Deserialize)]
pub struct RegisterPlayerRequest {
    pub id: Uuid,
    pub major_id: i16,
}

#[derive(Serialize)]
pub struct PlayerResponse {
    pub id: Uuid,
    pub major_id: i16,
    pub major: MajorSummary,
    pub created_at: DateTime<Utc>,
}

#[derive(sqlx::FromRow)]
struct PlayerRow {
    id: Uuid,
    major_id: i16,
    created_at: DateTime<Utc>,
    major_name: String,
    major_short_name: String,
    major_color: String,
}

impl From<PlayerRow> for PlayerResponse {
    fn from(row: PlayerRow) -> Self {
        Self {
            id: row.id,
            major_id: row.major_id,
            major: MajorSummary {
                id: row.major_id,
                name: row.major_name,
                short_name: row.major_short_name,
                color: row.major_color,
            },
            created_at: row.created_at,
        }
    }
}

/// Registers an anonymous player (UUID + major). Re-registering the same UUID with the
/// same major is idempotent (200 OK); attempting to change the major returns 409 (FR4.4, FR4.5).
pub async fn register_player(
    State(state): State<AppState>,
    JsonBody(body): JsonBody<RegisterPlayerRequest>,
) -> Result<(StatusCode, Json<PlayerResponse>), ApiError> {
    let major: Option<MajorSummary> =
        sqlx::query_as("SELECT id, name, short_name, color FROM majors WHERE id = $1")
            .bind(body.major_id)
            .fetch_optional(&state.pool)
            .await?;

    let Some(major) = major else {
        return Err(ApiError::unprocessable(
            "major_not_found",
            "Wybrany kierunek studiów nie istnieje.",
        ));
    };

    let inserted: Option<(DateTime<Utc>,)> = sqlx::query_as(
        "INSERT INTO players (id, major_id)
         VALUES ($1, $2)
         ON CONFLICT (id) DO NOTHING
         RETURNING created_at",
    )
    .bind(body.id)
    .bind(body.major_id)
    .fetch_optional(&state.pool)
    .await?;

    if let Some((created_at,)) = inserted {
        return Ok((
            StatusCode::CREATED,
            Json(PlayerResponse {
                id: body.id,
                major_id: body.major_id,
                major,
                created_at,
            }),
        ));
    }

    let existing: PlayerRow = sqlx::query_as(
        "SELECT p.id,
                p.major_id,
                p.created_at,
                m.name AS major_name,
                m.short_name AS major_short_name,
                m.color AS major_color
         FROM players p
         JOIN majors m ON m.id = p.major_id
         WHERE p.id = $1",
    )
    .bind(body.id)
    .fetch_one(&state.pool)
    .await?;

    if existing.major_id != body.major_id {
        return Err(ApiError::conflict(
            "major_already_chosen",
            "Dla tego identyfikatora wybrano już inny kierunek. Kierunku nie można zmienić.",
        ));
    }

    Ok((StatusCode::OK, Json(existing.into())))
}

#[derive(Serialize)]
pub struct MeResponse {
    pub id: Uuid,
    pub major_id: i16,
    pub major: MajorSummary,
    pub available_dwarves: i64,
    pub placed_dwarves: i64,
    pub collected_dwarves: i64,
    pub controlled_buildings: i64,
    pub created_at: DateTime<Utc>,
    pub last_seen_at: Option<DateTime<Utc>>,
}

#[derive(sqlx::FromRow)]
struct MeRow {
    id: Uuid,
    major_id: i16,
    major_name: String,
    major_short_name: String,
    major_color: String,
    available_dwarves: i64,
    placed_dwarves: i64,
    controlled_buildings: i64,
    created_at: DateTime<Utc>,
    last_seen_at: Option<DateTime<Utc>>,
}

/// Returns the player's profile and counters for the top bar of the map (FR1.8).
pub async fn get_me(
    State(state): State<AppState>,
    player: CurrentPlayer,
) -> Result<Json<MeResponse>, ApiError> {
    let row: MeRow = sqlx::query_as(
        "SELECT p.id,
                p.major_id,
                m.name AS major_name,
                m.short_name AS major_short_name,
                m.color AS major_color,
                (SELECT count(*)::BIGINT
                 FROM player_dwarves pd
                 WHERE pd.player_id = p.id AND pd.building_id IS NULL) AS available_dwarves,
                (SELECT count(*)::BIGINT
                 FROM player_dwarves pd
                 WHERE pd.player_id = p.id AND pd.building_id IS NOT NULL) AS placed_dwarves,
                (SELECT count(*)::BIGINT
                 FROM buildings b
                 WHERE b.controlling_major_id = p.major_id) AS controlled_buildings,
                p.created_at,
                p.last_seen_at
         FROM players p
         JOIN majors m ON m.id = p.major_id
         WHERE p.id = $1",
    )
    .bind(player.id)
    .fetch_one(&state.pool)
    .await?;

    Ok(Json(MeResponse {
        id: row.id,
        major_id: row.major_id,
        major: MajorSummary {
            id: row.major_id,
            name: row.major_name,
            short_name: row.major_short_name,
            color: row.major_color,
        },
        available_dwarves: row.available_dwarves,
        placed_dwarves: row.placed_dwarves,
        collected_dwarves: row.available_dwarves + row.placed_dwarves,
        controlled_buildings: row.controlled_buildings,
        created_at: row.created_at,
        last_seen_at: row.last_seen_at,
    }))
}
