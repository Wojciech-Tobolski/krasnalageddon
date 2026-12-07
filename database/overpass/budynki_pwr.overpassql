/*
  Buildings of the PWr main campus (FR8.2).
  The campus is the set of university areas tagged short_name=PWr
  (Wybrzeże Wyspiańskiego, pl. Grunwaldzki). A building takes part in the game
  when its ref or name carries a PWr building code: "A-2", "A1", "C3;C4",
  "A-1 / Budynek główny", "C-3/C-4". Utility buildings are skipped.
  Codes are normalised by the importer (backend/src/import.rs).

  Run in Overpass Turbo (https://overpass-turbo.eu, Export -> GeoJSON)
  or with: python database/overpass/fetch_overpass.py budynki_pwr
*/
[out:json][timeout:120];
area["amenity"="university"]["name"="Politechnika Wrocławska"]["short_name"="PWr"]->.campus;
(
  way["building"]["ref"~"^[A-Z]{1,2}-?[0-9]{1,2}[a-z]?(;|$)"](area.campus);
  way["building"]["name"~"^[A-Z]{1,2}-[0-9]{1,2}[a-z]?( |/|$)"](area.campus);
  relation["building"]["ref"~"^[A-Z]{1,2}-?[0-9]{1,2}[a-z]?(;|$)"](area.campus);
  relation["building"]["name"~"^[A-Z]{1,2}-[0-9]{1,2}[a-z]?( |/|$)"](area.campus);
)->.coded;
(
  .coded;
  - nwr.coded["building"~"^(service|outbuilding|garage|garages|shed|warehouse)$"];
);
out geom;
