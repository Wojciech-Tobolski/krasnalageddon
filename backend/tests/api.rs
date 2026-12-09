//! Router unit tests (no database needed) and full PostGIS integration tests
//! (run with `DATABASE_URL=... cargo test --test api -- --ignored`).

use axum::body::Body;
use axum::http::{Method, Request, StatusCode};
use http_body_util::BodyExt;
use krasnale_backend::config::GameConfig;
use krasnale_backend::routes;
use serde_json::{Value, json};
use sqlx::postgres::PgPoolOptions;
use tower::ServiceExt;
use uuid::Uuid;

fn lazy_router() -> axum::Router {
    let pool = PgPoolOptions::new()
        .connect_lazy("postgres://krasnale:unused@127.0.0.1:5432/krasnale")
        .unwrap();
    routes::router(pool, GameConfig::default())
}

async fn send(
    app: &axum::Router,
    method: Method,
    uri: &str,
    player_id: Option<&str>,
    body: Option<Value>,
) -> (StatusCode, Value) {
    let mut builder = Request::builder().method(method).uri(uri);
    if let Some(id) = player_id {
        builder = builder.header("x-player-id", id);
    }
    let request = match body {
        Some(payload) => builder
            .header("content-type", "application/json")
            .body(Body::from(payload.to_string()))
            .unwrap(),
        None => builder.body(Body::empty()).unwrap(),
    };

    let response = app.clone().oneshot(request).await.unwrap();
    let status = response.status();
    let bytes = response.into_body().collect().await.unwrap().to_bytes();
    let json = serde_json::from_slice(&bytes).unwrap_or_else(|err| {
        panic!(
            "expected JSON response for {uri} (status {status}), got {:?}: {err}",
            String::from_utf8_lossy(&bytes)
        )
    });
    (status, json)
}

#[tokio::test]
async fn config_returns_default_game_parameters() {
    let app = lazy_router();
    let (status, body) = send(&app, Method::GET, "/api/v1/config", None, None).await;
    assert_eq!(status, StatusCode::OK);
    assert_eq!(body["collect_radius_m"], 30.0);
    assert_eq!(body["nearby_radius_m"], 500.0);
    assert_eq!(body["building_tolerance_m"], 10.0);
    assert_eq!(body["position_send_interval_seconds"], 10);
    assert_eq!(body["position_send_min_distance_m"], 10.0);
    assert_eq!(body["dwarves_refresh_distance_m"], 100.0);
    assert_eq!(body["buildings_refresh_interval_seconds"], 60);
}

#[tokio::test]
async fn rejects_missing_or_malformed_player_header() {
    let app = lazy_router();

    for uri in ["/api/v1/me", "/api/v1/dwarves?lat=51.1&lon=17.0"] {
        let (status, body) = send(&app, Method::GET, uri, None, None).await;
        assert_eq!(status, StatusCode::UNAUTHORIZED);
        assert_eq!(body["error"], "missing_player_id");

        let (status, body) = send(&app, Method::GET, uri, Some("not-a-uuid"), None).await;
        assert_eq!(status, StatusCode::BAD_REQUEST);
        assert_eq!(body["error"], "invalid_player_id");
    }
}

#[tokio::test]
async fn formats_json_and_path_errors_uniformly() {
    let app = lazy_router();

    let (status, body) = send(
        &app,
        Method::POST,
        "/api/v1/players",
        None,
        Some(json!({"id": "not-a-uuid", "major_id": 1})),
    )
    .await;
    assert_eq!(status, StatusCode::UNPROCESSABLE_ENTITY);
    assert_eq!(body["error"], "invalid_json");

    let (status, body) = send(&app, Method::GET, "/api/v1/buildings/abc", None, None).await;
    assert_eq!(status, StatusCode::BAD_REQUEST);
    assert_eq!(body["error"], "invalid_path_param");
}

#[tokio::test]
#[ignore = "requires a running PostGIS database with imported data (DATABASE_URL)"]
async fn full_api_flow_against_postgis() {
    dotenvy::dotenv().ok();
    let database_url =
        std::env::var("DATABASE_URL").expect("DATABASE_URL must be set for integration tests");
    let pool = krasnale_backend::db::connect(&database_url).await.unwrap();
    krasnale_backend::db::migrate(&pool).await.unwrap();
    let app = routes::router(pool.clone(), GameConfig::default());

    let player_id = Uuid::new_v4();
    let player_header = player_id.to_string();

    // 1. Health & majors.
    let (status, health) = send(&app, Method::GET, "/health", None, None).await;
    assert_eq!(status, StatusCode::OK);
    assert_eq!(health["status"], "ok");
    assert_eq!(health["data"]["majors"], 6);
    assert!(health["data"]["dwarves"].as_i64().unwrap() >= 700);
    assert_eq!(health["data"]["buildings"], 50);

    let (status, majors) = send(&app, Method::GET, "/api/v1/majors", None, None).await;
    assert_eq!(status, StatusCode::OK);
    assert_eq!(majors["majors"].as_array().unwrap().len(), 6);

    // 2. Unregistered player gets 401.
    let (status, err) = send(&app, Method::GET, "/api/v1/me", Some(&player_header), None).await;
    assert_eq!(status, StatusCode::UNAUTHORIZED);
    assert_eq!(err["error"], "player_not_found");

    // 3. Register player: invalid major -> 422, valid -> 201, repeat same -> 200, different -> 409.
    let (status, err) = send(
        &app,
        Method::POST,
        "/api/v1/players",
        None,
        Some(json!({"id": player_id, "major_id": 999})),
    )
    .await;
    assert_eq!(status, StatusCode::UNPROCESSABLE_ENTITY);
    assert_eq!(err["error"], "major_not_found");

    let (status, created) = send(
        &app,
        Method::POST,
        "/api/v1/players",
        None,
        Some(json!({"id": player_id, "major_id": 1})),
    )
    .await;
    assert_eq!(status, StatusCode::CREATED);
    assert_eq!(created["major"]["short_name"], "IST");

    let (status, repeated) = send(
        &app,
        Method::POST,
        "/api/v1/players",
        None,
        Some(json!({"id": player_id, "major_id": 1})),
    )
    .await;
    assert_eq!(status, StatusCode::OK);
    assert_eq!(repeated["id"], player_header);

    let (status, conflict) = send(
        &app,
        Method::POST,
        "/api/v1/players",
        None,
        Some(json!({"id": player_id, "major_id": 2})),
    )
    .await;
    assert_eq!(status, StatusCode::CONFLICT);
    assert_eq!(conflict["error"], "major_already_chosen");

    // 4. Profile before and after position report.
    let (status, me) = send(&app, Method::GET, "/api/v1/me", Some(&player_header), None).await;
    assert_eq!(status, StatusCode::OK);
    assert_eq!(me["major_id"], 1);
    assert_eq!(me["available_dwarves"], 0);
    assert!(me["last_seen_at"].is_null());

    // Insert an expired position (30h ago) to verify retention cleanup on POST /positions.
    sqlx::query(
        "INSERT INTO player_positions (player_id, location, accuracy_m, is_mocked, received_at)
         VALUES ($1, ST_SetSRID(ST_MakePoint(17.06014, 51.107383), 4326)::geography, 10.0, false, now() - interval '30 hours')",
    )
    .bind(player_id)
    .execute(&pool)
    .await
    .unwrap();

    let (status, pos) = send(
        &app,
        Method::POST,
        "/api/v1/positions",
        Some(&player_header),
        Some(json!({
            "lat": 51.107383,
            "lon": 17.06014,
            "accuracy_m": 8.5,
            "age_s": 1.0,
            "is_mocked": false
        })),
    )
    .await;
    assert_eq!(status, StatusCode::CREATED);
    assert!(pos["id"].as_i64().unwrap() > 0);

    let pos_count: i64 =
        sqlx::query_scalar("SELECT count(*) FROM player_positions WHERE player_id = $1")
            .bind(player_id)
            .fetch_one(&pool)
            .await
            .unwrap();
    assert_eq!(pos_count, 1, "expired position should have been purged");

    let (status, me_after) =
        send(&app, Method::GET, "/api/v1/me", Some(&player_header), None).await;
    assert_eq!(status, StatusCode::OK);
    assert!(!me_after["last_seen_at"].is_null());

    // Invalid coordinates on POST /positions.
    let (status, bad_pos) = send(
        &app,
        Method::POST,
        "/api/v1/positions",
        Some(&player_header),
        Some(json!({"lat": 120.0, "lon": 17.0, "accuracy_m": 5.0})),
    )
    .await;
    assert_eq!(status, StatusCode::BAD_REQUEST);
    assert_eq!(bad_pos["error"], "invalid_coordinates");

    // 5. Nearby dwarfs around C-13 (51.107383, 17.06014): 23 dwarfs, Wykształciuch closest (~24 m).
    let (status, nearby) = send(
        &app,
        Method::GET,
        "/api/v1/dwarves?lat=51.107383&lon=17.06014",
        Some(&player_header),
        None,
    )
    .await;
    assert_eq!(status, StatusCode::OK);
    assert_eq!(nearby["radius_m"], 500.0);
    let dwarves = nearby["dwarves"].as_array().unwrap();
    assert_eq!(dwarves.len(), 23);
    assert_eq!(dwarves[0]["name"], "Wykształciuch");
    assert_eq!(dwarves[0]["near_building"], "C-13");
    assert_eq!(dwarves[0]["collected"], false);
    assert_eq!(dwarves[0]["in_range"], true);
    let dwarf_id = dwarves[0]["id"].as_i64().unwrap();

    // 6. Dwarf details (with and without coordinates, plus 404).
    let (status, details) = send(
        &app,
        Method::GET,
        &format!("/api/v1/dwarves/{dwarf_id}?lat=51.107383&lon=17.06014"),
        Some(&player_header),
        None,
    )
    .await;
    assert_eq!(status, StatusCode::OK);
    assert_eq!(details["name"], "Wykształciuch");
    assert_eq!(details["collect_radius_m"], 30.0);
    assert!(details["distance_m"].as_f64().unwrap() < 30.0);

    let (status, details_no_pos) = send(
        &app,
        Method::GET,
        &format!("/api/v1/dwarves/{dwarf_id}"),
        Some(&player_header),
        None,
    )
    .await;
    assert_eq!(status, StatusCode::OK);
    assert!(details_no_pos["distance_m"].is_null());

    let (status, missing_dwarf) = send(
        &app,
        Method::GET,
        "/api/v1/dwarves/9999999",
        Some(&player_header),
        None,
    )
    .await;
    assert_eq!(status, StatusCode::NOT_FOUND);
    assert_eq!(missing_dwarf["error"], "dwarf_not_found");

    // 7. Buildings list and details.
    let (status, buildings_res) = send(&app, Method::GET, "/api/v1/buildings", None, None).await;
    assert_eq!(status, StatusCode::OK);
    let buildings = buildings_res["buildings"].as_array().unwrap();
    assert_eq!(buildings.len(), 50);
    let c13 = buildings.iter().find(|b| b["code"] == "C-13").unwrap();
    assert_eq!(c13["geometry"]["type"], "MultiPolygon");
    let c13_id = c13["id"].as_i64().unwrap();

    let (status, b_details) = send(
        &app,
        Method::GET,
        &format!("/api/v1/buildings/{c13_id}"),
        None,
        None,
    )
    .await;
    assert_eq!(status, StatusCode::OK);
    assert_eq!(b_details["code"], "C-13");
    assert_eq!(b_details["total_dwarves"], 0);

    let (status, missing_building) =
        send(&app, Method::GET, "/api/v1/buildings/9999999", None, None).await;
    assert_eq!(status, StatusCode::NOT_FOUND);
    assert_eq!(missing_building["error"], "building_not_found");

    // Clean up test player (cascades to player_positions and player_dwarves).
    sqlx::query("DELETE FROM players WHERE id = $1")
        .bind(player_id)
        .execute(&pool)
        .await
        .unwrap();
}
