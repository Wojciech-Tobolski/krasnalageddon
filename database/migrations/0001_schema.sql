-- Data model of the game. Coordinates use WGS84 (EPSG:4326); distances in metres
-- are computed on the geography type, spatial queries go through GiST indexes.
CREATE EXTENSION IF NOT EXISTS postgis;

CREATE TABLE majors (
    id         SMALLINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    name       TEXT NOT NULL UNIQUE,
    short_name TEXT NOT NULL UNIQUE,
    color      TEXT NOT NULL CHECK (color ~ '^#[0-9A-F]{6}$')
);

-- Anonymous player: the UUID is generated on the device.
CREATE TABLE players (
    id            UUID PRIMARY KEY,
    major_id      SMALLINT NOT NULL REFERENCES majors (id),
    token_hash    BYTEA UNIQUE,
    blocked_until TIMESTAMPTZ,
    created_at    TIMESTAMPTZ NOT NULL DEFAULT now(),
    last_seen_at  TIMESTAMPTZ
);
CREATE INDEX players_major_idx ON players (major_id);

-- Dwarfs imported from the Overpass dump (database/data/krasnale.geojson).
CREATE TABLE dwarves (
    id          INTEGER GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    osm_type    TEXT NOT NULL CHECK (osm_type IN ('node', 'way', 'relation')),
    osm_id      BIGINT NOT NULL,
    name        TEXT NOT NULL,
    location    GEOGRAPHY(Point, 4326) NOT NULL,
    osm_tags    JSONB NOT NULL DEFAULT '{}',
    imported_at TIMESTAMPTZ NOT NULL DEFAULT now(),
    UNIQUE (osm_type, osm_id)
);
CREATE INDEX dwarves_location_gix ON dwarves USING GIST (location);

-- Campus buildings keyed by their PWr code; OSM parts sharing a code are merged.
-- controlling_major_id is stored because on a tie the previous owner keeps the building.
CREATE TABLE buildings (
    id                   INTEGER GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    code                 TEXT NOT NULL UNIQUE,
    name                 TEXT,
    osm_refs             TEXT[] NOT NULL,
    geom                 GEOGRAPHY(MultiPolygon, 4326) NOT NULL,
    osm_tags             JSONB NOT NULL DEFAULT '{}',
    controlling_major_id SMALLINT REFERENCES majors (id),
    controlled_since     TIMESTAMPTZ,
    imported_at          TIMESTAMPTZ NOT NULL DEFAULT now(),
    CHECK ((controlling_major_id IS NULL) = (controlled_since IS NULL))
);
CREATE INDEX buildings_geom_gix ON buildings USING GIST (geom);

-- Inventory: a collected dwarf is available until it is placed in a building.
CREATE TABLE player_dwarves (
    player_id    UUID NOT NULL REFERENCES players (id) ON DELETE CASCADE,
    dwarf_id     INTEGER NOT NULL REFERENCES dwarves (id),
    collected_at TIMESTAMPTZ NOT NULL DEFAULT now(),
    building_id  INTEGER REFERENCES buildings (id),
    placed_at    TIMESTAMPTZ,
    PRIMARY KEY (player_id, dwarf_id),
    CHECK ((building_id IS NULL) = (placed_at IS NULL))
);
CREATE INDEX player_dwarves_dwarf_idx ON player_dwarves (dwarf_id);
CREATE INDEX player_dwarves_building_idx ON player_dwarves (building_id) WHERE building_id IS NOT NULL;

-- Position history used only to validate movement; rows expire after the retention period.
CREATE TABLE player_positions (
    id          BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    player_id   UUID NOT NULL REFERENCES players (id) ON DELETE CASCADE,
    location    GEOGRAPHY(Point, 4326) NOT NULL,
    accuracy_m  REAL NOT NULL CHECK (accuracy_m >= 0),
    is_mocked   BOOLEAN NOT NULL DEFAULT false,
    received_at TIMESTAMPTZ NOT NULL DEFAULT now()
);
CREATE INDEX player_positions_player_idx ON player_positions (player_id, received_at DESC);

-- Dwarfs placed in each building per major - the input of the capture rules.
CREATE VIEW building_major_counts AS
SELECT pd.building_id, p.major_id, count(*)::INTEGER AS dwarves
FROM player_dwarves pd
JOIN players p ON p.id = pd.player_id
WHERE pd.building_id IS NOT NULL
GROUP BY pd.building_id, p.major_id;
