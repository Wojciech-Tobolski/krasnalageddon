# krasnalageddon

Krasnale PWr – mobilna gra terenowa o zbieraniu wrocławskich krasnali i przejmowaniu budynków kampusu Politechniki Wrocławskiej. Projekt z przedmiotu *Mobilne systemy informatyczne*.

| Katalog | Zawartość |
|---|---|
| `mobile/` | aplikacja Flutter (Android; biblioteki zgodne również z iOS) |
| `backend/` | serwer Rust/Axum i program importujący dane |
| `database/` | migracje SQL, zapytania Overpass QL, zrzuty GeoJSON z OpenStreetMap |
| `docs/` | wymagania funkcjonalne i niefunkcjonalne (`WYMAGANIA.md`) |
| `raporty/` | raporty ze sprintów (LaTeX, PDF) |

## Baza danych i serwer

```powershell
Copy-Item .env.example .env        # ustaw własne POSTGRES_PASSWORD
docker compose up -d --build       # PostGIS + serwer na http://localhost:8080
docker compose run --rm importer   # wczytanie krasnali i budynków do bazy
curl http://localhost:8080/health  # stan bazy i liczba zaimportowanych obiektów
```

Dane z OpenStreetMap można odświeżyć poleceniem `python database/overpass/fetch_overpass.py`, a następnie ponownie uruchomić importer.

## Aplikacja mobilna

```powershell
cd mobile
flutter run                   # emulator lub telefon z Androidem 8.0+
flutter build apk --release   # build/app/outputs/flutter-apk/app-release.apk
```

## Testy

- Aplikacja: `flutter analyze` i `flutter test` w katalogu `mobile/`.
- Serwer: `cargo fmt --check`, `cargo clippy --all-targets -- -D warnings` i `cargo test` w katalogu `backend/`. Na Windowsie kompilacja wymaga Visual Studio z pakietem „Desktop development with C++”. Bez niego testy można uruchomić w kontenerze:

  ```powershell
  docker run --rm -v "${PWD}:/work" -w /work/backend rust:1-bookworm cargo test
  ```
