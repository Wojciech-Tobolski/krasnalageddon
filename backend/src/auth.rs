use axum::extract::FromRequestParts;
use axum::http::request::Parts;
use uuid::Uuid;

use crate::error::ApiError;
use crate::routes::AppState;

pub const PLAYER_ID_HEADER: &str = "x-player-id";

/// Extracts a player's UUID from the `X-Player-Id` header (Sprints 3-4;
/// Sprint 5 replaces this with `Authorization: Bearer <token>`).
#[derive(Debug, Clone, Copy)]
pub struct PlayerId(pub Uuid);

impl<S> FromRequestParts<S> for PlayerId
where
    S: Send + Sync,
{
    type Rejection = ApiError;

    async fn from_request_parts(parts: &mut Parts, _state: &S) -> Result<Self, Self::Rejection> {
        let Some(raw) = parts.headers.get(PLAYER_ID_HEADER) else {
            return Err(ApiError::unauthorized(
                "missing_player_id",
                "Brak nagłówka X-Player-Id.",
            ));
        };
        let text = raw.to_str().map_err(|_| {
            ApiError::bad_request(
                "invalid_player_id",
                "Nagłówek X-Player-Id zawiera niepoprawne znaki.",
            )
        })?;
        let id = Uuid::parse_str(text.trim()).map_err(|_| {
            ApiError::bad_request(
                "invalid_player_id",
                "Nagłówek X-Player-Id musi zawierać poprawny identyfikator UUID.",
            )
        })?;
        Ok(Self(id))
    }
}

/// Authenticated player verified against the `players` table.
#[derive(Debug, Clone, Copy, sqlx::FromRow)]
pub struct CurrentPlayer {
    pub id: Uuid,
    pub major_id: i16,
}

impl FromRequestParts<AppState> for CurrentPlayer {
    type Rejection = ApiError;

    async fn from_request_parts(
        parts: &mut Parts,
        state: &AppState,
    ) -> Result<Self, Self::Rejection> {
        let PlayerId(player_id) = PlayerId::from_request_parts(parts, state).await?;
        let player: Option<Self> = sqlx::query_as("SELECT id, major_id FROM players WHERE id = $1")
            .bind(player_id)
            .fetch_optional(&state.pool)
            .await?;
        player.ok_or_else(|| {
            ApiError::unauthorized(
                "player_not_found",
                "Gracz o podanym identyfikatorze nie jest zarejestrowany.",
            )
        })
    }
}
