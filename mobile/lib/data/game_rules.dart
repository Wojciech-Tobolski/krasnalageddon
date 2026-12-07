/// Game parameters from docs/WYMAGANIA.md (section 4.1). The server owns them;
/// from Sprint 3 the app reads them from the API instead of these constants.
abstract final class GameRules {
  static const double collectRadius = 30;
  static const double nearbyRadius = 500;
  static const double buildingTolerance = 10;
}
