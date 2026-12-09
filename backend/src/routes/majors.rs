use axum::Json;
use axum::extract::State;
use serde::Serialize;

use crate::error::ApiError;

use super::AppState;

#[derive(Debug, Clone, Serialize, sqlx::FromRow)]
pub struct MajorSummary {
    pub id: i16,
    pub name: String,
    pub short_name: String,
    pub color: String,
}

#[derive(Serialize, sqlx::FromRow)]
pub struct MajorItem {
    pub id: i16,
    pub name: String,
    pub short_name: String,
    pub color: String,
    pub players: i64,
}

#[derive(Serialize)]
pub struct MajorsResponse {
    pub majors: Vec<MajorItem>,
}

/// Lists all majors with their colour and registered player count (FR4.2).
pub async fn list_majors(State(state): State<AppState>) -> Result<Json<MajorsResponse>, ApiError> {
    let majors = sqlx::query_as::<_, MajorItem>(
        "SELECT m.id,
                m.name,
                m.short_name,
                m.color,
                count(p.id)::BIGINT AS players
         FROM majors m
         LEFT JOIN players p ON p.major_id = m.id
         GROUP BY m.id
         ORDER BY players DESC, m.id ASC",
    )
    .fetch_all(&state.pool)
    .await?;

    Ok(Json(MajorsResponse { majors }))
}
