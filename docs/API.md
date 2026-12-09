# Specyfikacja API – Krasnale PWr

Dokumentacja interfejsu REST API serwera gry *Krasnale PWr* (`backend/`, Rust + Axum + PostgreSQL/PostGIS), stan na Sprint 3.

## 1. Konwencje ogólne

- **Prefiks:** wszystkie endpointy gry działają pod `/api/v1`; wyjątkiem jest endpoint diagnostyczny `GET /health` bez prefiksu (NFR1.3, NFR4.5).
- **Adres lokalny:** `http://localhost:8080` (z emulatora Androida: `http://10.0.2.2:8080`).
- **Format danych:** JSON (`Content-Type: application/json`), kodowanie UTF-8.
- **Współrzędne:** układ WGS84 (EPSG:4326). W JSON zawsze pola `lat` (szerokość geograficzna, `[-90, 90]`) i `lon` (długość geograficzna, `[-180, 180]`); w obiektach GeoJSON (`geometry`) zgodnie ze standardem RFC 7946 kolejność współrzędnych to `[lon, lat]`. Odległości w metrach serwer oblicza w PostGIS na typie `geography`.
- **Znaczniki czasu:** RFC 3339 / ISO-8601 w strefie UTC (np. `2026-12-08T15:00:00Z`).
- **Jedno źródło prawdy:** parametry gry (zasięg zbierania, promień wyszukiwania, retencja pozycji itp.) pochodzą z konfiguracji serwera (`backend/src/config.rs`, zmienne `GAME_*` w `.env.example`).

## 2. Identyfikacja gracza

W Sprintach 3–4 gracz jest identyfikowany nagłówkiem HTTP:

```http
X-Player-Id: <UUID>
```

gdzie `<UUID>` to identyfikator UUID v4 wygenerowany na urządzeniu i wcześniej zarejestrowany przez `POST /api/v1/players`. Od Sprintu 5 zastąpi go nagłówek `Authorization: Bearer <token>` (FR4.6, FR4.7).

- Brak nagłówka w wymagających go endpointach zwraca `401 Unauthorized` (`missing_player_id`).
- Niepoprawny format UUID zwraca `400 Bad Request` (`invalid_player_id`).
- Niezarejestrowany UUID zwraca `401 Unauthorized` (`player_not_found`) – aplikacja powinna wtedy wrócić do wyboru kierunku (FR4.8).

## 3. Format błędów

Wszystkie błędy API (w tym niepoprawny JSON, brakujące parametry zapytania czy błędne parametry ścieżki) zwracają jednolity obiekt JSON (NFR4.6):

```json
{
  "error": "invalid_coordinates",
  "message": "Szerokość geograficzna (lat) musi mieścić się w zakresie [-90, 90]."
}
```

| Kod HTTP | `error` | Znaczenie |
|---|---|---|
| `400` | `invalid_player_id` | Nagłówek `X-Player-Id` nie jest poprawnym UUID |
| `400` | `invalid_coordinates` | Współrzędne `lat`/`lon` poza zakresem, niefinitywne lub podane niekompletnie |
| `400` | `invalid_json` | Błąd składni JSON w ciele żądania |
| `400` | `invalid_content_type` | Brak nagłówka `Content-Type: application/json` |
| `400` | `invalid_query` | Brakujące lub niepoprawne parametry zapytania |
| `400` | `invalid_path_param` | Niepoprawny typ parametru ścieżki (np. nienumeryczne `{id}`) |
| `401` | `missing_player_id` | Brak wymaganego nagłówka `X-Player-Id` |
| `401` | `player_not_found` | Gracz o podanym UUID nie istnieje w bazie |
| `404` | `dwarf_not_found` | Krasnal o podanym `id` nie istnieje |
| `404` | `building_not_found` | Budynek o podanym `id` nie istnieje |
| `409` | `major_already_chosen` | Próba ponownej rejestracji UUID z innym kierunkiem studiów (FR4.5) |
| `422` | `major_not_found` | Podany `major_id` nie istnieje w słowniku kierunków |
| `422` | `invalid_accuracy` | Ujemna lub niefinitywna wartość `accuracy_m` |
| `422` | `invalid_age` | Ujemna lub niefinitywna wartość `age_s` |
| `422` | `invalid_json` | Poprawna składnia JSON, ale niezgodne typy lub brak wymaganych pól |
| `500` | `internal_error` | Nieoczekiwany błąd wewnętrzny serwera |

## 4. Przegląd endpointów (Sprint 3)

| Metoda i ścieżka | `X-Player-Id` | Opis | Wymagania |
|---|---|---|---|
| `GET /health` | nie | Stan serwera, połączenie z bazą i liczba obiektów | NFR4.5 |
| `GET /api/v1/config` | nie | Parametry gry potrzebne aplikacji mobilnej | FR1, FR2, FR7 |
| `GET /api/v1/majors` | nie | Lista kierunków studiów z kolorem i liczbą graczy | FR4.2 |
| `POST /api/v1/players` | nie | Rejestracja anonimowego gracza (UUID i kierunek) | FR4.4, FR4.5 |
| `GET /api/v1/me` | tak | Profil gracza i liczniki do górnego paska mapy | FR1.8 |
| `POST /api/v1/positions` | tak | Zgłoszenie pozycji GPS i retencja historii | FR7.2, FR7.3 |
| `GET /api/v1/dwarves?lat=&lon=` | tak | Krasnale w promieniu wyszukiwania (500 m) ze statusem zebrania | FR1.6 |
| `GET /api/v1/dwarves/{id}` | tak | Szczegóły krasnala (opcjonalnie odległość dla `?lat=&lon=`) | FR2.1 |
| `GET /api/v1/buildings` | nie | Obrysy GeoJSON wszystkich budynków PWr i stan kontroli | FR1.2, FR1.3 |
| `GET /api/v1/buildings/{id}` | nie | Szczegóły budynku i liczba krasnali według kierunków | FR3.1, FR3.2 |

Endpointy logiki gry (`POST /api/v1/dwarves/{id}/collect`, `POST /api/v1/buildings/{id}/dwarves`) powstają w Sprincie 4, a `GET /api/v1/inventory` i `GET /api/v1/stats` w Sprincie 5.

---

## 5. Szczegóły endpointów

### `GET /health`

Sprawdza połączenie z PostgreSQL i zwraca liczbę zaimportowanych rekordów.

**Odpowiedź `200 OK`:**

```json
{
  "status": "ok",
  "database": "ok",
  "data": {
    "majors": 6,
    "dwarves": 700,
    "buildings": 50
  }
}
```

Przy niedostępnej bazie zwraca `503 Service Unavailable` z `{"status": "error", "database": "unavailable"}`.

---

### `GET /api/v1/config`

Zwraca parametry gry potrzebne aplikacji mobilnej (wartości domyślne z `docs/WYMAGANIA.md`, sekcja 4.1).

**Odpowiedź `200 OK`:**

```json
{
  "collect_radius_m": 30.0,
  "nearby_radius_m": 500.0,
  "building_tolerance_m": 10.0,
  "max_accuracy_m": 50.0,
  "max_position_age_seconds": 30,
  "position_send_interval_seconds": 10,
  "position_send_min_distance_m": 10.0,
  "dwarves_refresh_distance_m": 100.0,
  "buildings_refresh_interval_seconds": 60
}
```

---

### `GET /api/v1/majors`

Zwraca słownik kierunków studiów wraz z liczbą zarejestrowanych graczy, posortowany malejąco według liczby graczy (przy remisie rosnąco po `id`).

**Odpowiedź `200 OK`:**

```json
{
  "majors": [
    {
      "id": 1,
      "name": "Informatyka stosowana",
      "short_name": "IST",
      "color": "#DB2777",
      "players": 14
    },
    {
      "id": 2,
      "name": "Automatyka i robotyka",
      "short_name": "AIR",
      "color": "#F07B22",
      "players": 9
    }
  ]
}
```

---

### `POST /api/v1/players`

Rejestruje anonimowego gracza dla podanego identyfikatora UUID i kierunku studiów.

- Nowy UUID: tworzy rekord w `players` i zwraca `201 Created`.
- Istniejący UUID z tym samym `major_id`: zwraca idempotentnie `200 OK` z danymi gracza.
- Istniejący UUID z innym `major_id`: zwraca `409 Conflict` (`major_already_chosen`) – wyboru kierunku nie można zmienić (FR4.5).

**Żądanie:**

```json
{
  "id": "3f9a2b1c-0000-4000-8000-00000000c21e",
  "major_id": 1
}
```

**Odpowiedź `201 Created` (lub `200 OK`):**

```json
{
  "id": "3f9a2b1c-0000-4000-8000-00000000c21e",
  "major_id": 1,
  "major": {
    "id": 1,
    "name": "Informatyka stosowana",
    "short_name": "IST",
    "color": "#DB2777"
  },
  "created_at": "2026-12-08T15:00:00Z"
}
```

**Błędy:** `400` (`invalid_json`, `invalid_content_type`), `409` (`major_already_chosen`), `422` (`major_not_found`, `invalid_json`).

---

### `GET /api/v1/me`

Zwraca profil gracza oraz liczniki potrzebne na górnym pasku mapy (liczba dostępnych krasnali i liczba budynków kontrolowanych przez kierunek gracza).

**Nagłówki:** `X-Player-Id: <UUID>`

**Odpowiedź `200 OK`:**

```json
{
  "id": "3f9a2b1c-0000-4000-8000-00000000c21e",
  "major_id": 1,
  "major": {
    "id": 1,
    "name": "Informatyka stosowana",
    "short_name": "IST",
    "color": "#DB2777"
  },
  "available_dwarves": 0,
  "placed_dwarves": 0,
  "collected_dwarves": 0,
  "controlled_buildings": 0,
  "created_at": "2026-12-08T15:00:00Z",
  "last_seen_at": "2026-12-08T15:05:12Z"
}
```

**Błędy:** `400` (`invalid_player_id`), `401` (`missing_player_id`, `player_not_found`).

---

### `POST /api/v1/positions`

Zapisuje bieżący odczyt GPS gracza w tabeli `player_positions` (`ST_MakePoint(lon, lat)` w `geography`), aktualizuje `players.last_seen_at` i usuwa wpisy gracza starsze niż okres retencji (`GAME_POSITION_RETENTION_HOURS`, domyślnie 24 h).

**Nagłówki:** `X-Player-Id: <UUID>`

**Żądanie:**

```json
{
  "lat": 51.107383,
  "lon": 17.06014,
  "accuracy_m": 8.5,
  "age_s": 1.2,
  "is_mocked": false
}
```

Pola `age_s` (domyślnie `0.0`) oraz `is_mocked` (domyślnie `false`) są opcjonalne. Czas zdarzenia `received_at` wyznacza wyłącznie serwer (NFR2.3).

**Odpowiedź `201 Created`:**

```json
{
  "id": 42,
  "received_at": "2026-12-08T15:05:12Z"
}
```

**Błędy:** `400` (`invalid_player_id`, `invalid_coordinates`, `invalid_json`), `401` (`missing_player_id`, `player_not_found`), `422` (`invalid_accuracy`, `invalid_age`, `invalid_json`).

---

### `GET /api/v1/dwarves?lat=&lon=`

Zwraca krasnale znajdujące się w promieniu `nearby_radius_m` (domyślnie 500 m) od punktu `(lat, lon)`, posortowane od najbliższego. Zapytanie wykorzystuje `ST_DWithin` na typie `geography` i indeks GiST `dwarves_location_gix`.

**Nagłówki:** `X-Player-Id: <UUID>`

**Parametry zapytania:**
- `lat` (wymagany, liczba zmiennoprzecinkowa `[-90, 90]`)
- `lon` (wymagany, liczba zmiennoprzecinkowa `[-180, 180]`)

**Odpowiedź `200 OK`:**

```json
{
  "radius_m": 500.0,
  "dwarves": [
    {
      "id": 123,
      "name": "Wykształciuch",
      "lat": 51.1073165,
      "lon": 17.0604602,
      "distance_m": 23.62,
      "collected": false,
      "in_range": true,
      "placed_in_building_code": null,
      "artist": null,
      "near_building": "C-13",
      "collectors": 0
    }
  ]
}
```

Pole `in_range` jest informacją pomocniczą (`!collected && distance_m <= collect_radius_m`); o faktycznym zebraniu decyduje wyłącznie serwer w Sprincie 4. Pole `near_building` wskazuje kod najbliższego budynku kampusu w promieniu `GAME_NEAR_BUILDING_RADIUS_M` (domyślnie 100 m) lub `null`.

**Błędy:** `400` (`invalid_player_id`, `invalid_query`, `invalid_coordinates`), `401` (`missing_player_id`, `player_not_found`).

---

### `GET /api/v1/dwarves/{id}`

Zwraca szczegółowe informacje o wskazanym krasnalu. Jeśli podano parę parametrów `?lat=&lon=`, serwer oblicza bieżącą odległość `distance_m` i flagę `in_range`.

**Nagłówki:** `X-Player-Id: <UUID>`

**Parametry ścieżki:** `id` – numeryczny identyfikator krasnala w bazie.

**Parametry zapytania (opcjonalne, podawane wyłącznie razem):**
- `lat` (`[-90, 90]`)
- `lon` (`[-180, 180]`)

**Odpowiedź `200 OK`:**

```json
{
  "id": 123,
  "osm_type": "node",
  "osm_id": 373491427,
  "name": "Wykształciuch",
  "lat": 51.1073165,
  "lon": 17.0604602,
  "distance_m": 23.62,
  "collect_radius_m": 30.0,
  "collected": false,
  "in_range": true,
  "placed_in_building_code": null,
  "artist": null,
  "description": null,
  "near_building": "C-13",
  "collectors": 0
}
```

**Błędy:** `400` (`invalid_player_id`, `invalid_path_param`, `invalid_query`, `invalid_coordinates`), `401` (`missing_player_id`, `player_not_found`), `404` (`dwarf_not_found`).

---

### `GET /api/v1/buildings`

Zwraca wszystkie 50 budynków kampusu PWr posortowanych alfabetycznie według kodu, wraz z geometrią GeoJSON (`MultiPolygon`), kierunkiem kontrolującym oraz liczbą umieszczonych krasnali według kierunków.

**Odpowiedź `200 OK`:**

```json
{
  "buildings": [
    {
      "id": 15,
      "code": "C-13",
      "name": "Zintegrowane Centrum Studenckie",
      "geometry": {
        "type": "MultiPolygon",
        "coordinates": [[[[17.0598, 51.1071], [17.0605, 51.1071]]]]
      },
      "controlling_major_id": null,
      "controlling_major": null,
      "controlled_since": null,
      "counts": []
    }
  ]
}
```

Gdy budynek jest kontrolowany, `controlling_major` zawiera `{id, name, short_name, color}`, a `counts` listę obiektów `{"major_id": 2, "dwarves": 6}`.

---

### `GET /api/v1/buildings/{id}`

Zwraca szczegóły jednego budynku i pełny rozkład umieszczonych krasnali według kierunków, posortowany malejąco po liczbie krasnali (przy remisie aktualny właściciel znajduje się na pierwszej pozycji).

**Parametry ścieżki:** `id` – numeryczny identyfikator budynku w bazie.

**Odpowiedź `200 OK`:**

```json
{
  "id": 15,
  "code": "C-13",
  "name": "Zintegrowane Centrum Studenckie",
  "geometry": {
    "type": "MultiPolygon",
    "coordinates": [[[[17.0598, 51.1071], [17.0605, 51.1071]]]]
  },
  "controlling_major_id": 2,
  "controlling_major": {
    "id": 2,
    "name": "Automatyka i robotyka",
    "short_name": "AIR",
    "color": "#F07B22"
  },
  "controlled_since": "2026-12-08T15:10:00Z",
  "total_dwarves": 10,
  "counts": [
    {
      "major_id": 2,
      "name": "Automatyka i robotyka",
      "short_name": "AIR",
      "color": "#F07B22",
      "dwarves": 6
    },
    {
      "major_id": 1,
      "name": "Informatyka stosowana",
      "short_name": "IST",
      "color": "#DB2777",
      "dwarves": 4
    }
  ]
}
```

**Błędy:** `400` (`invalid_path_param`), `404` (`building_not_found`).
