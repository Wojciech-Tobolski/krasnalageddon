use axum::Json;
use axum::extract::State;
use axum::http::StatusCode;
use serde::Serialize;

use super::AppState;

#[derive(Serialize)]
pub struct Health {
    status: &'static str,
    database: &'static str,
    #[serde(skip_serializing_if = "Option::is_none")]
    data: Option<DataCounts>,
}

#[derive(Serialize, sqlx::FromRow)]
pub struct DataCounts {
    majors: i64,
    dwarves: i64,
    buildings: i64,
}

/// Liveness and database check (NFR4.5); the counts show whether the import ran.
pub async fn health(State(state): State<AppState>) -> (StatusCode, Json<Health>) {
    let counts = sqlx::query_as::<_, DataCounts>(
        "SELECT (SELECT count(*) FROM majors) AS majors,
                (SELECT count(*) FROM dwarves) AS dwarves,
                (SELECT count(*) FROM buildings) AS buildings",
    )
    .fetch_one(&state.pool)
    .await;

    match counts {
        Ok(counts) => (
            StatusCode::OK,
            Json(Health {
                status: "ok",
                database: "ok",
                data: Some(counts),
            }),
        ),
        Err(error) => {
            tracing::error!(%error, "health check failed");
            (
                StatusCode::SERVICE_UNAVAILABLE,
                Json(Health {
                    status: "error",
                    database: "unavailable",
                    data: None,
                }),
            )
        }
    }
}
