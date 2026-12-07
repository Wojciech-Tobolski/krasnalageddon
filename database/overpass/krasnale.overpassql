/*
  Wrocław dwarfs (FR8.1): every named figure of the "Wrocławskie krasnale" series.
  In OSM they are nodes tagged tourism=artwork + artwork_type=dwarf
  (+ network=Wrocławskie krasnale). Unnamed figures are skipped - the game needs a name.

  Run in Overpass Turbo (https://overpass-turbo.eu, Export -> GeoJSON)
  or with: python database/overpass/fetch_overpass.py krasnale
*/
[out:json][timeout:120];
area["boundary"="administrative"]["admin_level"="8"]["name"="Wrocław"]->.wroclaw;
node["artwork_type"="dwarf"]["name"](area.wroclaw);
out body;
