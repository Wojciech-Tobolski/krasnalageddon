# AGENTS.md – krasnalageddon

Zasady dla agentów AI pracujących w tym repozytorium. Przeczytaj przed każdym zadaniem i aktualizuj, gdy zmieniają się ustalenia (status sprintów, decyzje, architektura).

## 1. Projekt

- **Temat:** Gra przestrzenna o zbieraniu krasnali i podbijaniu PWR-u.
- **Nazwa aplikacji (z makiet):** Krasnale PWr, hasło „Zbieraj krasnale. Przejmuj budynki.”
- **Przedmiot:** Mobilne systemy informatyczne – Projekt; Politechnika Wrocławska, Wydział Informatyki i Telekomunikacji, Informatyka stosowana, studia II stopnia.
- **Autorzy:** Adam Krzywicki (nr albumu 272523), Wojciech Tobolski (nr albumu 259357).
- **Prowadzący:** dr inż. Zbigniew Telec.

Mobilna gra terenowa na Androida. Gracz chodzi po Wrocławiu i zbiera krasnale, podchodząc do nich na 30 m. Zebrane krasnale umieszcza w budynkach kampusu PWr; budynek kontroluje kierunek studiów z największą liczbą umieszczonych krasnali. Gra jest anonimowa – urządzenie generuje UUID, a gracz wybiera tylko kierunek. Pełne wymagania i reguły gry: `docs/WYMAGANIA.md`.

### Materiały źródłowe (nie modyfikuj)

| Plik | Zawartość |
|---|---|
| `wymagania/plan_projektu.md` | harmonogram kursu, tygodnie 1–15 |
| `raporty/MSI_RAPORT_0.pdf` | raport ze Sprintu 0 (14.10.2026): temat, źródła danych, FR1–FR6, wymagania niefunkcjonalne, stos, plan sprintów, podział pracy, ryzyka |
| `raporty/MSI_RAPORT_1.pdf` | raport ze Sprintu 1: diagram architektury, link do repozytorium, makiety 6 ekranów, mapa nawigacji |
| `raporty/raport_sprint1_overleaf.zip` | źródła raportu ze Sprintu 1: `raport_sprint1.tex`, `img/01_kierunek.png`…`img/06_statystyki.png`, `zrodlo_makiet/makiety.html` (makiety w HTML/CSS, źródło palety kolorów) |

- Raport ze Sprintu 0 nie ma źródła `.tex` w repozytorium – PDF jest wydrukiem z przeglądarki.
- Oddany PDF Sprintu 1 powstał z nieco innej wersji źródła niż ta w archiwum (m.in. „Autor:” zamiast „Autorzy:”, „Struktura Aplikacji”, brak podziału strony przed „Makiety UI”). Konwencje z sekcji 5 opierają się na źródle z archiwum.

### Repozytoria

- **Cały projekt – kod aplikacji, serwer, dokumentacja i raporty – powstaje w tym repozytorium** (decyzja z 6.12.2026): <https://github.com/Wojciech-Tobolski/krasnalageddon>.
- Raport ze Sprintu 1 podawał jako repozytorium kodu <https://github.com/Aiffelowy/msi-krasnale>. Jest tam tylko szkielet `backend/` z `cargo new` (Rust edition 2024, „Hello, world!”) i nie korzystamy z niego. Raport ze Sprintu 2 podaje nowy adres repozytorium.

## 2. Zasady pracy

- Z użytkownikiem rozmawiaj po polsku. Dokumentacja, raporty i teksty w interfejsie – po polsku; identyfikatory i komentarze w kodzie – po angielsku.
- Przed większą zmianą (nowy sprint, nowy moduł, zmiana architektury) przedstaw plan do akceptacji.
- Logika gry działa wyłącznie na serwerze. Aplikacja wysyła żądanie z bieżącą pozycją i wyświetla stan zwrócony przez serwer; to serwer decyduje o zebraniu krasnala, umieszczeniu go i przejęciu budynku. Sprawdzenia w aplikacji służą tylko wygodzie (np. nieaktywny przycisk).
- Numeracja wymagań jest stała: FR1–FR6 pochodzą z raportu ze Sprintu 0, FR7–FR8 dodano później. Nowe wymagania dostają kolejne numery – nie przenumerowuj. Zmiany zakresu wprowadzaj najpierw w `docs/WYMAGANIA.md`.
- Parametry gry (zasięg 30 m, promień 500 m, progi anty-cheat) trzymaj w jednym miejscu konfiguracji serwera.
- Współrzędne w WGS84 (EPSG:4326). W JSON pola `lat` i `lon`; w PostGIS kolejność jest odwrotna: `ST_MakePoint(lon, lat)`. Odległości w metrach licz na typie `geography`.
- Flutter: tylko paczki obsługujące jednocześnie Androida i iOS (decyzja użytkownika z 7.12.2026 – produktem jest APK, ale aplikacja ma się dać uruchomić na iPhonie).
- Flutter 3.50 wydzielił Material do paczki `material_ui`: importuj `package:material_ui/material_ui.dart`, nie przestarzałe `package:flutter/material.dart` (to dwie osobne kopie klas – mieszanie psuje motyw i `Material`). Z tego powodu nie używamy widżetów atrybucji z `flutter_map`, tylko własnego `OsmAttribution`.
- Rust: zapytania przez `sqlx::query`/`query_as` (bez makr `query!`), więc kompilacja nie wymaga działającej bazy. Migracje są osadzane makrem `sqlx::migrate!("../database/migrations")`.
- Commity: krótkie, po polsku, w trybie rozkazującym, z prefiksem obszaru – `app:`, `backend:`, `data:`, `docs:`, `raport:` (np. `app: dodaj ekran inwentarza`). Koniec sprintu oznaczaj tagiem `sprint-N`.
- Nie commituj sekretów (`.env`) ani artefaktów budowania (`build/`, `.dart_tool/`, `target/`, pliki pomocnicze LaTeX: `*.aux`, `*.log`, `*.toc`, `*.out`).
- Po zakończeniu sprintu zaktualizuj status w sekcji 3, dodaj tag i przygotuj raport według sekcji 5.

### Środowisko (stan na 7.12.2026)

- Windows i PowerShell. Repozytorium leży w OneDrive, w ścieżce ze spacjami – zawsze cytuj ścieżki. Katalogi budowania w OneDrive spowalniają synchronizację i mogą blokować pliki; dla Rusta ustaw `CARGO_TARGET_DIR` poza OneDrive.
- Jeśli w nowej powłoce nie ma `flutter` ani `cargo`, odśwież `PATH`: `$env:Path = [Environment]::GetEnvironmentVariable('Path','Machine') + ';' + [Environment]::GetEnvironmentVariable('Path','User')`.
- Flutter 3.50.2 (Dart 3.14.2) w `C:\develop\flutter`; Android SDK w `%LOCALAPPDATA%\Android\sdk` (platforma 36, emulator, obraz Androida 13). `adb` i `emulator` nie są w `PATH` – wołaj je pełną ścieżką z SDK. Emulator, budowanie APK i zrzuty ekranu – podsekcja niżej.
- Rust 1.100, ale bez linkera MSVC (w Visual Studio brakuje pakietu „Desktop development with C++”), więc lokalne `cargo build/clippy/test` nie działa. Sprawdzaj serwer w kontenerze:

  ```powershell
  docker run --rm -v "<repo>:/work" -v krasnale-cargo-registry:/usr/local/cargo/registry -v krasnale-cargo-target:/target -e CARGO_TARGET_DIR=/target -w /work/backend rust:1-bookworm sh -c "rustup component add clippy rustfmt >/dev/null 2>&1; cargo fmt --check && cargo clippy --all-targets --locked -- -D warnings && cargo test --locked"
  ```

- Docker Desktop 29 (`docker compose`), MiKTeX 25.12 (`pdflatex`, `pdfinfo`, `pdftoppm`; `latexmk` nie działa – brak Perla), Python 3.13 z Pillow, Java 17, GitHub CLI (`gh`).
- Overpass API bywa przeciążone (502/504) – `database/overpass/fetch_overpass.py` próbuje kilku serwerów po kolei.

#### Emulator i sprawdzanie aplikacji

- Emulator: AVD `Medium_Phone_API_36` (Android 16, 1080×2400, x86_64), uruchamiany przez użytkownika z *Device Manager* w Android Studio. Agent korzysta z działającego urządzenia (`adb devices`, zwykle `emulator-5554`) i nie tworzy ani nie restartuje emulatorów.
- Build wymaga NDK 28.2.13676358, platformy 35 i CMake 3.22.1 (zainstalowane). AGP doinstalowuje brakujące składniki sam, ale na Windowsie bywa to zawodne (NDK i platforma 35 nie przeszły) – wtedy instaluj ręcznie, z nazwą pakietu w cudzysłowie (inaczej `cmd` rozetnie ją na `;`): `cmd /c 'echo y| "%LOCALAPPDATA%\Android\sdk\cmdline-tools\latest\bin\sdkmanager.bat" --install "platforms;android-35" 2>&1'`. `sdkmanager` przekazuje teraz polecenia do Android CLI (`android.exe sdk`).
- OneDrive zamienia pliki i katalogi w `mobile\build` na swoje obiekty (reparse point, katalogi tylko do odczytu), więc ponowny build Gradle przerywa błędem `Unable to delete directory` albo `Cannot snapshot ... not a regular file`. Przed każdym buildem APK (także `flutter run`) usuń `mobile\build`; pełny build trwa tu ok. 12 min.
- Sprawdzenie aplikacji (w Sprincie 2 działa na danych przykładowych, bez serwera), w katalogu `mobile`; przy pracy nad kodem wygodniej `flutter run -d emulator-5554` (hot reload):

  ```powershell
  $adb = "$env:LOCALAPPDATA\Android\sdk\platform-tools\adb.exe"
  Remove-Item build -Recurse -Force -ErrorAction SilentlyContinue
  flutter build apk --debug                                   # build\app\outputs\flutter-apk\app-debug.apk
  & $adb install -r build\app\outputs\flutter-apk\app-debug.apk
  & $adb shell am start -n pl.edu.pwr.krasnale/.MainActivity   # uruchomienie
  & $adb shell pm clear pl.edu.pwr.krasnale                    # reset: znów wybór kierunku
  ```

- Serwer: `Copy-Item .env.example .env` (ustaw `POSTGRES_PASSWORD`), `docker compose up -d --build`, `docker compose run --rm importer`; stan: `curl.exe http://localhost:8080/health` (w Windows PowerShell samo `curl` to alias `Invoke-WebRequest`).
- Zrzuty do raportu: `$env:ANDROID_SERIAL = 'emulator-5554'; python raporty/narzedzia/zrzuty_ekranow.py raporty/sprintN/img mobile/build/app/outputs/flutter-apk/app-debug.apk` – instaluje APK, czyści dane, włącza tryb demo paska stanu i zapisuje `01_kierunek.png`…`06_statystyki.png`. Każdy zrzut obejrzyj (wczytane kafelki OSM, brak okien systemowych).

## 3. Harmonogram i status

Plan łączy harmonogram kursu (`wymagania/plan_projektu.md`) z planem zespołu z raportu ze Sprintu 0.

**Tempo (decyzja z 6.12.2026):** według kalendarza kończy się ok. 9. tydzień kursu, a kodu jeszcze nie ma. Sprinty 2–4 nadrabiamy w przyspieszonym tempie, ale po kolei i bez łączenia: każdy kończy się osobnym raportem i tagiem `sprint-N`.

| Sprint | Tyg. | Zakres wg kursu | Zakres w projekcie | Status |
|---|---|---|---|---|
| 0 | 2 | wybór tematu, opis funkcjonalności, wstępna architektura | temat, FR1–FR6, stos, plan, ryzyka | oddany (14.10.2026) |
| 1 | 3–4 | makiety UI, struktura aplikacji, repozytorium Git | diagram architektury, makiety 6 ekranów, mapa nawigacji | oddany; „struktura bazy GIS” z planu zespołu przeszła do Sprintu 2 |
| 2 | 5–6 | podstawowy interfejs, nawigacja, model danych | aplikacja Flutter (motyw, nawigacja, 6 ekranów na danych przykładowych, mapa OSM z obrysami 50 budynków); schemat PostGIS w migracjach; zapytania Overpass, zrzuty (700 krasnali, 50 budynków) i importer; serwer z `/health` w `docker compose` | zrobiony (7.12.2026): `raporty/MSI_RAPORT_2.pdf`, `raporty/raport_sprint2_overleaf.zip` |
| 3 | 7–8 | backend, komunikacja API | serwer Axum (REST `/api/v1`), zapytania przestrzenne, rejestracja gracza (UUID i kierunek), zapis pozycji GPS z retencją, `docs/API.md`; komunikacja po stronie aplikacji Flutter (GPS, klient HTTP) poza zakresem części serwerowej | backend gotowy (8.12.2026): `docs/API.md`, `raporty/MSI_RAPORT_3.pdf`, `raporty/raport_sprint3_overleaf.zip`; integracja klienta Flutter do zrobienia po stronie aplikacji |
| 4 | 9–10 | logika biznesowa, integracja frontend–backend | zbieranie krasnali, umieszczanie w budynkach, reguły przejęcia, walidacja przeskoków, tryb deweloperski, testy reguł | do zrobienia |
| 5 | 11–12 | autoryzacja użytkownika, rozwój funkcjonalności | token dostępu dla UUID, ostateczny wybór kierunku, inwentarz i statystyki na prawdziwych danych | do zrobienia |
| 6 | 13–14 | optymalizacja, UX/UI, testy i stabilizacja | klasteryzacja, pamięć podręczna, obsługa braku sieci i GPS, limity żądań, testy, plik APK | do zrobienia |
| – | 14–15 | prezentacja | demo aplikacji, omówienie architektury | – |

Podział odpowiedzialności (raport ze Sprintu 0): **Adam Krzywicki** – architektura bazy danych, backend, import danych krasnali; **Wojciech Tobolski** – aplikacja na Androida, zabezpieczenia anty-cheat, infrastruktura; **razem** – dokumentacja, testy, prezentacja.

## 4. Architektura

```text
Odbiornik GPS ──► Aplikacja mobilna (Flutter, Android) ◄── kafelki OpenStreetMap
                              │   ▲
          pozycja GPS, akcje  │   │  stan gry, krasnale             (REST/JSON)
                              ▼   │
                     Serwer API (Rust, Axum)
                              │   ▲
       zapytania przestrzenne │   │  wyniki (lokacje)
                              ▼   │
                     PostgreSQL + PostGIS ◄── zrzut z Overpass Turbo (krasnale, budynki)
```

### Stos technologiczny

| Warstwa | Technologia (z raportów) | Biblioteki |
|---|---|---|
| Aplikacja | Flutter 3.50 (Dart 3.14), Android 8.0+ | w użyciu: `material_ui`, `flutter_map` 8.4 i `latlong2` (mapa OSM), `go_router` 18 (nawigacja), `flutter_riverpod` 3 (stan), `shared_preferences` (UUID, kierunek), `uuid`, `url_launcher`; planowane: `geolocator` (Sprint 3), `dio` (Sprint 3), `flutter_secure_storage` (Sprint 5), wtyczka klasteryzacji do `flutter_map` (Sprint 6). Bez generatorów kodu (`build_runner`). |
| Serwer | Rust (edition 2024), Axum | w użyciu: `axum` 0.8, `tokio`, `tower-http` (logowanie żądań), `sqlx` 0.8 (PostgreSQL, migracje), `serde`, `serde_json`, `uuid`, `chrono`, `tracing`, `anyhow`, `dotenvy` |
| Baza | PostgreSQL + PostGIS | obraz Docker `postgis/postgis:17-3.5`, indeksy GiST |
| Dane | OpenStreetMap, Overpass Turbo | zapytania Overpass QL i zrzuty GeoJSON w repozytorium |
| Raporty | LaTeX | pdfLaTeX: MiKTeX lokalnie lub Overleaf |

### Struktura repozytorium

Stan po Sprincie 2 (podział katalogów najwyższego poziomu ustalił użytkownik 7.12.2026). Pliki oznaczone „planowane” jeszcze nie istnieją.

```text
krasnalageddon/
├── AGENTS.md, README.md
├── docker-compose.yml          # db (PostGIS), backend, importer (profil "tools")
├── .env.example                # skopiuj do .env (ignorowany przez Git)
├── backend/                    # serwer Rust + Axum (crate krasnale-backend)
│   ├── Dockerfile              # kontekst: katalog główny repozytorium
│   ├── build.rs                # przebudowa po zmianie migracji
│   ├── src/
│   │   ├── main.rs             # binarka "server"
│   │   ├── bin/import.rs       # binarka "import" (FR8.3)
│   │   ├── lib.rs, config.rs, db.rs, auth.rs, error.rs, validation.rs
│   │   ├── import.rs           # odczyt GeoJSON, normalizacja kodów, upsert do PostGIS
│   │   └── routes/             # mod.rs, health, config, majors, players, positions, dwarves, buildings
│   └── tests/                  # data_dumps.rs, api.rs (unit/router + PostGIS integration)
├── database/
│   ├── migrations/             # 0001_schema.sql, 0002_majors.sql (sqlx)
│   ├── overpass/               # krasnale.overpassql, budynki_pwr.overpassql, fetch_overpass.py
│   └── data/                   # krasnale.geojson (700), budynki_pwr.geojson (50)
├── mobile/                     # aplikacja Flutter (Android + iOS), pakiet "krasnale", id pl.edu.pwr.krasnale
│   ├── assets/data/            # kopie zrzutów GeoJSON (do Sprintu 3)
│   ├── assets/fonts/inter/     # font Inter (OFL)
│   ├── lib/
│   │   ├── main.dart, app.dart
│   │   ├── core/               # theme.dart (AppColors), router.dart, geo.dart, plural.dart, widgets/
│   │   ├── data/               # models, geojson (parsowanie + kody), sample_data, game_snapshot,
│   │   │                       # game_repository, session (UUID), providers (Riverpod)
│   │   └── features/           # onboarding/, shell/, map/, dwarf/, building/, inventory/, stats/
│   └── test/                   # geojson_test, game_test, onboarding_test
├── docs/                       # WYMAGANIA.md, API.md
├── raporty/                    # MSI_RAPORT_N.pdf, raport_sprintN_overleaf.zip, sprintN/ (źródła)
│   └── narzedzia/              # zrzuty_ekranow.py (zrzuty ekranów z emulatora do raportów)
└── wymagania/                  # materiały od prowadzącego
```

### Dane przykładowe w aplikacji (Sprint 2)

- Aplikacja nie łączy się jeszcze z serwerem. `SampleGameRepository` czyta zrzuty OSM z `assets/data/`, więc obrysy budynków oraz nazwy i położenie krasnali są prawdziwe. Przykładowe są: pozycja gracza (wewnątrz C-13, 24 m od krasnala Wykształciuch), inwentarz (12 krasnali: 7 dostępnych, 5 w budynkach) i kontrola 33 z 50 budynków (`lib/data/sample_data.dart`).
- Dane przykładowe są zapisane dla gracza Informatyki stosowanej; dla innego kierunku role tych dwóch kierunków się zamieniają, więc liczby pozostają spójne.
- Normalizacja kodów budynków jest zduplikowana w `mobile/lib/data/geojson.dart` i `backend/src/import.rs` (te same przypadki testowe). Po Sprincie 3 aplikacja dostaje budynki z API, a kopia w Darcie i `assets/data/` do usunięcia.
- Przyciski *Zbierz* i *Umieść krasnala* pokazują komunikat wersji demonstracyjnej – ich logika powstaje po stronie serwera w Sprincie 4.

### Nawigacja (raport ze Sprintu 1)

- Pierwsze uruchomienie otwiera *Wybór kierunku*, a po dołączeniu – *Mapę*. Kolejne uruchomienia otwierają od razu *Mapę*.
- Dolny pasek z zakładkami *Mapa*, *Inwentarz*, *Statystyki* (`StatefulShellRoute` w `go_router`, zakładki zachowują stan).
- Dotknięcie krasnala na mapie otwiera *Szczegóły krasnala* – pełny ekran bez dolnego paska.
- Dotknięcie budynku na mapie otwiera *Budynek* – z dolnym paskiem i aktywną zakładką *Mapa*. Ekran należy do gałęzi zakładki *Mapa* także wtedy, gdy otwiera się go z *Inwentarza* (krasnal umieszczony w budynku).

### Model danych (`database/migrations/0001_schema.sql`)

| Tabela | Najważniejsze kolumny |
|---|---|
| `majors` | `id`, `name`, `short_name`, `color` (`#RRGGBB`) |
| `players` | `id` (UUID z urządzenia), `major_id`, `token_hash` (od Sprintu 5), `blocked_until`, `created_at`, `last_seen_at` |
| `dwarves` | `id`, `osm_type` + `osm_id` (unikalne razem), `name`, `location geography(Point, 4326)`, `osm_tags jsonb` |
| `buildings` | `id`, `code` (unikalny, np. C-13), `name`, `osm_refs text[]`, `geom geography(MultiPolygon, 4326)`, `osm_tags jsonb`, `controlling_major_id`, `controlled_since` |
| `player_dwarves` | `player_id`, `dwarf_id`, `collected_at`, `building_id` (NULL – krasnal dostępny), `placed_at`; klucz główny (`player_id`, `dwarf_id`) |
| `player_positions` | `player_id`, `location geography(Point, 4326)`, `accuracy_m`, `is_mocked`, `received_at` |
| widok `building_major_counts` | `building_id`, `major_id`, `dwarves` – liczba krasnali kierunku w budynku |

- `buildings.controlling_major_id` jest zapisywane, a nie liczone w locie, bo przy remisie kontrolę zachowuje dotychczasowy kierunek.
- Budynek identyfikuje kod PWr: importer łączy części o tym samym kodzie (`ST_Union`), a kody normalizuje z `ref`/`name` („A1” → „A-1”, „C3;C4” → „C-3/C-4”, „A-1 / Budynek główny” → kod A-1 + nazwa).
- Import jest idempotentny (`ON CONFLICT … DO UPDATE … WHERE … IS DISTINCT FROM`): ponowne uruchomienie na tych samych zrzutach nic nie zmienia.

### API (szkic – szczegóły w `docs/API.md` od Sprintu 3)

Prefiks `/api/v1`, JSON.

| Metoda i ścieżka | Opis | FR |
|---|---|---|
| `GET /health` | stan serwera (bez prefiksu) | – |
| `GET /config` | parametry gry potrzebne aplikacji (np. zasięg zbierania) | FR1, FR2 |
| `GET /majors` | kierunki z kolorem i liczbą graczy | FR4 |
| `POST /players` | rejestracja: UUID i kierunek (od Sprintu 5 zwraca token) | FR4 |
| `GET /me` | profil i liczniki gracza do górnego paska | FR1 |
| `POST /positions` | zgłoszenie pozycji | FR7 |
| `GET /dwarves?lat=&lon=` | krasnale w promieniu 500 m z flagą „zebrany” | FR1 |
| `GET /dwarves/{id}` | szczegóły krasnala | FR2 |
| `POST /dwarves/{id}/collect` | zebranie krasnala (z pozycją) | FR2 |
| `GET /buildings` | obrysy (GeoJSON) i kontrola budynków | FR1, FR3 |
| `GET /buildings/{id}` | szczegóły i liczba krasnali według kierunków | FR3 |
| `POST /buildings/{id}/dwarves` | umieszczenie krasnala (z pozycją) | FR3 |
| `GET /inventory` | inwentarz gracza | FR5 |
| `GET /stats` | udział kierunków, ranking, wkład gracza | FR6 |

- Identyfikacja gracza: w Sprintach 3–4 nagłówek `X-Player-Id: <UUID>`, od Sprintu 5 `Authorization: Bearer <token>`.
- Błędy: `{"error": "too_far", "message": "..."}` z kodami HTTP 400, 401, 403, 404, 409, 422, 429.

### Kolory (z `zrodlo_makiet/makiety.html`)

| Rola | Kolor |
|---|---|
| akcent: przyciski, aktywna zakładka | `#D7263D`, tło aktywnej zakładki `#FBE3E6` |
| tekst / tekst drugorzędny | `#1F2430` / `#6B7280` |
| tło / karty / linie | `#F6F5F2` / `#FFFFFF` / `#E5E7EB` |
| kierunek gracza (zawsze) | `#2F6FED` |
| inne kierunki na makietach | `#F07B22` Automatyka i robotyka, `#2E9E5B` Budownictwo, `#8B5CF6` Architektura |
| budynek wolny (przerywana krawędź), krasnal zebrany | `#9CA3AF` |
| krasnal do zebrania (obwódka pinezki) | `#F2A900` |
| status pozytywny („W zasięgu”, „dostępny”) | tekst `#1E8E4A` na tle `#E7F6EC` |

Font: Inter. Wypełnienie budynku to kolor kierunku z przezroczystością ok. 28%. Na makietach Informatyka stosowana jest niebieska, bo to kierunek gracza; jej własny kolor jest do ustalenia.

### Uwagi techniczne

- Axum 0.8: parametry ścieżki zapisuje się jako `/{id}`, nie `/:id`.
- Makra `sqlx::query!` sprawdzają zapytania przy kompilacji i wymagają bazy albo trybu offline (`cargo sqlx prepare`, katalog `.sqlx/` w repozytorium) – ważne przy budowaniu w Dockerze.
- Android blokuje nieszyfrowany HTTP; w wersji debug zezwól na ruch do `10.0.2.2` (network security config).
- Zmiana lokalizacji w emulatorze to dla serwera przeskok – do testów i prezentacji potrzebny jest tryb deweloperski (NFR9.5).
- `flutter_map`: ustaw `userAgentPackageName` w `TileLayer` i pokaż atrybucję OSM (NFR10).

## 5. Konwencje LaTeX (raporty)

### 5.1 Pliki i kompilacja

- Nowy raport: `raporty/sprintN/raport_sprintN.tex`, obrazy w `raporty/sprintN/img/` jako `NN_nazwa.png` (dwie cyfry, nazwa bez polskich znaków, np. `02_mapa.png`). Gotowy PDF: `raporty/MSI_RAPORT_N.pdf`.
- Kompilacja pdfLaTeX, dwa przebiegi (spis treści), w katalogu raportu:

  ```powershell
  pdflatex -interaction=nonstopmode -halt-on-error raport_sprintN.tex
  pdflatex -interaction=nonstopmode -halt-on-error raport_sprintN.tex
  ```

  Źródło ze Sprintu 1 kompiluje się tak lokalnie bez błędów (6 stron). Ostrzeżenie `destination with the same identifier (name{page.1})` wynika ze strony tytułowej i jest nieszkodliwe.
- Źródło musi się kompilować także na Overleaf: ścieżki względne, bez `-shell-escape`, bez dodatkowych fontów.
- Raport ma 4–6 stron i opisuje wyniki sprintu – bez wstępów i podsumowań na siłę.

### 5.2 Preambuła

Kopiuj bez zmian, zmieniając tylko `\title`. Nowe pakiety dopisuj przed `hyperref`.

```latex
\documentclass[12pt,a4paper]{article}
\usepackage[utf8]{inputenc}
\usepackage[T1]{fontenc}
\usepackage[polish]{babel}
\usepackage{graphicx}
\usepackage{tabularx}
\usepackage{hyperref}
\usepackage{geometry}
\usepackage{booktabs}
\usepackage{float}
\usepackage{subcaption}
\usepackage{tikz}
\usetikzlibrary{positioning, arrows.meta, shapes.geometric}
\geometry{a4paper, margin=2.5cm}

\title{Raport ze Sprintu N: zakres sprintu}
\author{Adam Krzywicki, Wojciech Tobolski}
```

### 5.3 Strona tytułowa

Kopiuj bez zmian, zmieniając tylko wiersz z tytułem raportu.

```latex
\begin{titlepage}
    \centering
    {\large \textbf{Politechnika Wrocławska}}\\[0.2cm]
    {\large Wydział Informatyki i Telekomunikacji}\\[0.2cm]
    {\large Informatyka stosowana, studia II stopnia}\\[0.5cm]

    {\large Mobilne systemy informatyczne - Projekt}\\[1.5cm]

    {\Large \textbf{Raport ze Sprintu N: Zakres sprintu}}\\[1.5cm]

    {\LARGE \textbf{Gra przestrzenna o zbieraniu krasnali i podbijaniu PWR-u}}\\[2cm]

    \begin{flushleft}
        \textbf{Autorzy:}\\
        Adam Krzywicki \hspace{1cm} Nr albumu: 272523\\
        Wojciech Tobolski \hspace{0.7cm} Nr albumu: 259357\\
    \end{flushleft}

    \vspace{2cm}

    \begin{flushleft}
        \textbf{Prowadzący:}\\
        dr inż. Zbigniew Telec
    \end{flushleft}

    \vfill
    Wrocław, \today
\end{titlepage}
```

- Tytuł raportu: `Raport ze Sprintu N: <zakres z harmonogramu kursu>`, wielką literą po dwukropku (jak w Sprincie 1). Tytuł projektu się nie zmienia.
- Nagłówek autorów: `Autorzy:` (jak w źródle; oddane PDF-y mają „Autor:”).
- `\today` zmienia datę przy każdej kompilacji – w wersji oddawanej wpisz datę oddania na sztywno, np. `Wrocław, 20 grudnia 2026`.

### 5.4 Struktura

- Po stronie tytułowej: `% --- Spis treści ---`, `\tableofcontents`, `\newpage`, a potem sekcje.
- Numerowane `\section` i `\subsection`; tytuły zdaniowe („Struktura aplikacji”, nie „Struktura Aplikacji”).
- Dotychczasowe sekcje. Sprint 0: Temat projektu; Źródła danych; Opis funkcjonalności (Wymagania funkcjonalne, Użytkownicy, Wymagania niefunkcjonalne); Wstępna architektura; Plan sprintów (Podział pracy); Ryzyka. Sprint 1: Struktura aplikacji (Architektura systemu, Repozytorium Git); Makiety UI (Mapa nawigacji, Ekrany aplikacji).
- Do wymagań odwołuj się w nawiasie: „(FR3)”, „(FR1, FR2)”; zakresy zapisuj `FR1--FR6`.
- Pogrubiony nagłówek akapitu przed listą: `\noindent\textbf{Główne technologie i przepływ danych:}`.

### 5.5 Tabele

```latex
\begin{table}[H]
\centering
\caption{Powiązanie ekranów z wymaganiami funkcjonalnymi}
\begin{tabularx}{\textwidth}{l X l}
\toprule
\textbf{Ekran} & \textbf{Zakres} & \textbf{Wymagania} \\
\midrule
Mapa & pozycja gracza, budynki kampusu, krasnale w okolicy & FR1, FR2 \\
\bottomrule
\end{tabularx}
\end{table}
```

- Zawsze `table[H]` i `\centering`; podpis **nad** tabelą, bez kropki na końcu.
- `tabularx` na `\textwidth`, kolumna `X` na dłuższy tekst, kolumny liczbowe wyśrodkowane (`c`, jak w planie sprintów); tylko linie `booktabs`, bez pionowych.
- Nagłówki pogrubione; komórki małą literą, bez kropek; priorytety: wysoki / średni / niski.

### 5.6 Rysunki i zrzuty ekranów

```latex
\begin{figure}[H]
\centering
\begin{subfigure}[t]{0.32\textwidth}
  \centering
  \includegraphics[width=\linewidth]{img/01_kierunek.png}
  \caption{Wybór kierunku}
\end{subfigure}\hfill
\begin{subfigure}[t]{0.32\textwidth}
  \centering
  \includegraphics[width=\linewidth]{img/02_mapa.png}
  \caption{Mapa (ekran główny)}
\end{subfigure}\hfill
\begin{subfigure}[t]{0.32\textwidth}
  \centering
  \includegraphics[width=\linewidth]{img/03_krasnal.png}
  \caption{Szczegóły krasnala}
\end{subfigure}
\caption{Makiety ekranów: wybór kierunku, mapa i krasnal.}
\end{figure}
```

- `figure[H]`; podpis **pod** rysunkiem, zakończony kropką; podpisy `subfigure` bez kropki.
- Zrzuty ekranów telefonu po trzy w rzędzie (`0.32\textwidth` i `\hfill`), w ramce telefonu jak na makietach.
- Pod rysunkiem z ekranami – lista `description` z opisem każdego ekranu i wymaganiami w etykiecie: `\item[Mapa (FR1, FR2).] Główny ekran gry...`.

### 5.7 Diagramy TikZ

- Czarno-białe, z bibliotekami `positioning`, `arrows.meta`, `shapes.geometric`; etykiety strzałek z `font=\scriptsize`. Nowe diagramy wstawiaj w `figure[H]` z podpisem (diagram architektury w Sprincie 1 był w `center` bez podpisu).
- Style z diagramu architektury:

  ```latex
  box/.style={draw, rectangle, minimum width=3.2cm, minimum height=1.5cm, align=center, rounded corners=2pt},
  db/.style={draw, cylinder, shape border rotate=90, aspect=0.2, minimum width=3.2cm, minimum height=2.2cm, align=center},
  ext/.style={draw, ellipse, minimum width=3cm, minimum height=1cm, align=center, dashed},
  arr/.style={-{Stealth}, thick}
  ```

- Style z mapy nawigacji:

  ```latex
  scr/.style={draw, rounded corners=3pt, minimum width=2.6cm, minimum height=1cm, align=center, font=\small},
  tab/.style={scr, fill=gray!12},
  arr/.style={-{Stealth}, thick},
  darr/.style={{Stealth}-{Stealth}, thick, dashed}
  ```

- Komunikacja w obie strony to dwie strzałki między kotwicami, np. `(app.30) -- (backend.150)` i `(backend.210) -- (app.330)`.

### 5.8 Typografia i styl

- Półpauza ze spacjami jako myślnik: `budynki wolne -- szare`; zakresy bez spacji: `FR1--FR6`, `3--4`.
- Twarda spacja przed numerem: `Sprintu~0`, `Sprincie~4`.
- Napisy z interfejsu kursywą: `\emph{Zbierz}`, `\emph{Wszystkie / Dostępne / W budynkach}`.
- W wypunktowaniach pogrubiony wyróżnik z dwukropkiem: `\item \textbf{Backend:} Przetwarza żądania...`.
- Linki przez `\url{...}`; domyślne ramki linków z `hyperref` zostają, jak w oddanych raportach.
- Polskie cudzysłowy: `,,tekst''`.
- Styl rzeczowy, w 1. osobie liczby mnogiej lub bezosobowy („Zakładamy, że…”); wartości przykładowe opisuj jako przykładowe.
- Nie powielaj błędów z poprzednich raportów: „niefunkcjolane” (Sprint 0), „Struktura Aplikacji” (Sprint 1).

### 5.9 Planowana zawartość kolejnych raportów

| Raport | Proponowane sekcje |
|---|---|
| Sprint 2 | repozytorium (nowy adres i struktura katalogów); struktura projektu aplikacji; nawigacja i ekrany (zrzuty); model danych (diagram ER w TikZ); import danych (zapytania Overpass, liczba krasnali i budynków) |
| Sprint 3 | architektura serwera; API (tabela endpointów); zapytania przestrzenne; odczyt i wysyłanie pozycji |
| Sprint 4 | reguły gry; zbieranie i przejmowanie (diagram sekwencji); walidacja przeskoków; testy reguł |
| Sprint 5 | autoryzacja (diagram przepływu); inwentarz i statystyki (zrzuty) |
| Sprint 6 | optymalizacje; testy i ich wyniki; znane ograniczenia; instrukcja uruchomienia |

## 6. Otwarte decyzje

Kwestie dotyczące wymagań (zasady przejęcia, kierunki i kolory, zakres budynków, autoryzacja, progi anty-cheat, hosting) – `docs/WYMAGANIA.md`, sekcja 10.
