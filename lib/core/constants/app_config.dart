/// Application flavor configuration.
///
/// Determines which role-specific app is running.
enum AppFlavor { warehouse, cashier, owner }

/// Central application configuration.
///
/// Set [flavor] at app startup before any other initialization.
class AppConfig {
  AppConfig._();

  static late AppFlavor flavor;

  static String get appName {
    switch (flavor) {
      case AppFlavor.warehouse:
        return 'Souq Live Warehouse';
      case AppFlavor.cashier:
        return 'Souq Live Cashier';
      case AppFlavor.owner:
        return 'Souq Live Owner';
    }
  }

  static String get appTitle => 'Souq Live';

  static bool get isWarehouse => flavor == AppFlavor.warehouse;
  static bool get isCashier => flavor == AppFlavor.cashier;
  static bool get isOwner => flavor == AppFlavor.owner;

  /// The role string that must match the user's backend role.
  static String get requiredRole {
    switch (flavor) {
      case AppFlavor.warehouse:
        return 'warehouse';
      case AppFlavor.cashier:
        return 'cashier';
      case AppFlavor.owner:
        return 'owner';
    }
  }
}
