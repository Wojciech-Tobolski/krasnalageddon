use std::net::SocketAddr;

use anyhow::{Context, Result, bail};

const DEFAULT_BIND_ADDR: &str = "0.0.0.0:8080";

#[derive(Debug, Clone)]
pub struct Config {
    pub database_url: String,
    pub bind_addr: SocketAddr,
    pub game: GameConfig,
}

/// Central game parameters (docs/WYMAGANIA.md, section 4.1; NFR8.5).
#[derive(Debug, Clone, PartialEq)]
pub struct GameConfig {
    pub collect_radius_m: f64,
    pub nearby_radius_m: f64,
    pub building_tolerance_m: f64,
    pub near_building_radius_m: f64,
    pub max_accuracy_m: f64,
    pub max_speed_kmh: f64,
    pub cheat_block_seconds: u64,
    pub max_position_age_seconds: u64,
    pub position_send_interval_seconds: u64,
    pub position_send_min_distance_m: f64,
    pub dwarves_refresh_distance_m: f64,
    pub position_retention_hours: u64,
    pub buildings_refresh_interval_seconds: u64,
}

impl Default for GameConfig {
    fn default() -> Self {
        Self {
            collect_radius_m: 30.0,
            nearby_radius_m: 500.0,
            building_tolerance_m: 10.0,
            near_building_radius_m: 100.0,
            max_accuracy_m: 50.0,
            max_speed_kmh: 150.0,
            cheat_block_seconds: 300,
            max_position_age_seconds: 30,
            position_send_interval_seconds: 10,
            position_send_min_distance_m: 10.0,
            dwarves_refresh_distance_m: 100.0,
            position_retention_hours: 24,
            buildings_refresh_interval_seconds: 60,
        }
    }
}

impl GameConfig {
    pub fn from_env() -> Result<Self> {
        Self::from_lookup(|key| std::env::var(key).ok())
    }

    pub fn from_lookup<F>(lookup: F) -> Result<Self>
    where
        F: Fn(&str) -> Option<String>,
    {
        let defaults = Self::default();
        Ok(Self {
            collect_radius_m: parse_positive_f64(
                &lookup,
                "GAME_COLLECT_RADIUS_M",
                defaults.collect_radius_m,
            )?,
            nearby_radius_m: parse_positive_f64(
                &lookup,
                "GAME_NEARBY_RADIUS_M",
                defaults.nearby_radius_m,
            )?,
            building_tolerance_m: parse_positive_f64(
                &lookup,
                "GAME_BUILDING_TOLERANCE_M",
                defaults.building_tolerance_m,
            )?,
            near_building_radius_m: parse_positive_f64(
                &lookup,
                "GAME_NEAR_BUILDING_RADIUS_M",
                defaults.near_building_radius_m,
            )?,
            max_accuracy_m: parse_positive_f64(
                &lookup,
                "GAME_MAX_ACCURACY_M",
                defaults.max_accuracy_m,
            )?,
            max_speed_kmh: parse_positive_f64(
                &lookup,
                "GAME_MAX_SPEED_KMH",
                defaults.max_speed_kmh,
            )?,
            cheat_block_seconds: parse_positive_u64(
                &lookup,
                "GAME_CHEAT_BLOCK_SECONDS",
                defaults.cheat_block_seconds,
            )?,
            max_position_age_seconds: parse_positive_u64(
                &lookup,
                "GAME_MAX_POSITION_AGE_SECONDS",
                defaults.max_position_age_seconds,
            )?,
            position_send_interval_seconds: parse_positive_u64(
                &lookup,
                "GAME_POSITION_SEND_INTERVAL_SECONDS",
                defaults.position_send_interval_seconds,
            )?,
            position_send_min_distance_m: parse_positive_f64(
                &lookup,
                "GAME_POSITION_SEND_MIN_DISTANCE_M",
                defaults.position_send_min_distance_m,
            )?,
            dwarves_refresh_distance_m: parse_positive_f64(
                &lookup,
                "GAME_DWARVES_REFRESH_DISTANCE_M",
                defaults.dwarves_refresh_distance_m,
            )?,
            position_retention_hours: parse_positive_u64(
                &lookup,
                "GAME_POSITION_RETENTION_HOURS",
                defaults.position_retention_hours,
            )?,
            buildings_refresh_interval_seconds: parse_positive_u64(
                &lookup,
                "GAME_BUILDINGS_REFRESH_INTERVAL_SECONDS",
                defaults.buildings_refresh_interval_seconds,
            )?,
        })
    }
}

fn parse_positive_f64<F>(lookup: &F, name: &str, default: f64) -> Result<f64>
where
    F: Fn(&str) -> Option<String>,
{
    let Some(raw) = lookup(name).filter(|value| !value.trim().is_empty()) else {
        return Ok(default);
    };
    let parsed: f64 = raw
        .trim()
        .parse()
        .with_context(|| format!("{name} must be a number: {raw}"))?;
    if !parsed.is_finite() || parsed <= 0.0 {
        bail!("{name} must be a finite positive number: {raw}");
    }
    Ok(parsed)
}

fn parse_positive_u64<F>(lookup: &F, name: &str, default: u64) -> Result<u64>
where
    F: Fn(&str) -> Option<String>,
{
    let Some(raw) = lookup(name).filter(|value| !value.trim().is_empty()) else {
        return Ok(default);
    };
    let parsed: u64 = raw
        .trim()
        .parse()
        .with_context(|| format!("{name} must be a positive integer: {raw}"))?;
    if parsed == 0 {
        bail!("{name} must be greater than zero");
    }
    Ok(parsed)
}

impl Config {
    pub fn from_env() -> Result<Self> {
        let bind_addr = std::env::var("BIND_ADDR").unwrap_or_else(|_| DEFAULT_BIND_ADDR.to_owned());
        Ok(Self {
            database_url: database_url()?,
            bind_addr: bind_addr
                .parse()
                .with_context(|| format!("BIND_ADDR is not a socket address: {bind_addr}"))?,
            game: GameConfig::from_env()?,
        })
    }
}

pub fn database_url() -> Result<String> {
    std::env::var("DATABASE_URL").context("DATABASE_URL is not set (see .env.example)")
}

#[cfg(test)]
mod tests {
    use std::collections::HashMap;

    use super::*;

    #[test]
    fn uses_defaults_when_env_is_empty() {
        let config = GameConfig::from_lookup(|_| None).unwrap();
        assert_eq!(config, GameConfig::default());
        assert_eq!(config.collect_radius_m, 30.0);
        assert_eq!(config.nearby_radius_m, 500.0);
        assert_eq!(config.position_retention_hours, 24);
    }

    #[test]
    fn overrides_selected_parameters() {
        let vars = HashMap::from([
            ("GAME_COLLECT_RADIUS_M", "45.5"),
            ("GAME_NEARBY_RADIUS_M", "750"),
            ("GAME_POSITION_RETENTION_HOURS", "12"),
        ]);
        let config =
            GameConfig::from_lookup(|key| vars.get(key).map(|value| (*value).to_owned())).unwrap();
        assert_eq!(config.collect_radius_m, 45.5);
        assert_eq!(config.nearby_radius_m, 750.0);
        assert_eq!(config.position_retention_hours, 12);
        assert_eq!(config.building_tolerance_m, 10.0);
    }

    #[test]
    fn rejects_non_positive_or_invalid_values() {
        for (key, value) in [
            ("GAME_COLLECT_RADIUS_M", "0"),
            ("GAME_COLLECT_RADIUS_M", "-5"),
            ("GAME_COLLECT_RADIUS_M", "NaN"),
            ("GAME_COLLECT_RADIUS_M", "abc"),
            ("GAME_POSITION_RETENTION_HOURS", "0"),
            ("GAME_POSITION_RETENTION_HOURS", "-1"),
        ] {
            let result = GameConfig::from_lookup(|k| (k == key).then(|| value.to_owned()));
            assert!(result.is_err(), "{key}={value} should fail");
        }
    }
}
