import 'package:material_ui/material_ui.dart';
import '../../l10n/app_localizations.dart';
import '../../l10n/app_localizations_es.dart';

/// Resolves the initial app locale from the device settings:
/// `'es'` when the device language is Spanish, otherwise `'en'` as the
/// default international language.
String detectDeviceLocaleCode({
  Locale? localeOverride,
  bool fallbackToEsInTests = true,
}) {
  if (fallbackToEsInTests &&
      localeOverride == null &&
      WidgetsBinding.instance.runtimeType.toString().contains('Test')) {
    return 'es';
  }
  final Locale effective =
      localeOverride ?? WidgetsBinding.instance.platformDispatcher.locale;
  return effective.languageCode.toLowerCase() == 'es' ? 'es' : 'en';
}

/// Convenience accessor for [AppLocalizations] with safe Spanish fallback
/// for isolated unit/widget tests that do not mount localization delegates.
extension KestaL10nX on BuildContext {
  AppLocalizations get l10n =>
      AppLocalizations.of(this) ?? AppLocalizationsEs();
}

/// Returns the localized category label for any canonical or legacy slug.
String localizedCategoryLabel(String? slug, AppLocalizations l10n) {
  final String normalized = (slug ?? '').trim().toLowerCase();
  return switch (normalized) {
    'global' => l10n.budgetsGlobalLabel,
    'supermarket' => l10n.catSupermarket,
    'restaurant' => l10n.catRestaurant,
    'shopping' => l10n.catShopping,
    'fuel' || 'transport' => l10n.catFuel,
    'health' => l10n.catHealth,
    'services' => l10n.catServices,
    _ => l10n.catOther,
  };
}

/// Returns the compact localized category label for chips and onboarding pills.
String localizedShortCategoryLabel(String? slug, AppLocalizations l10n) {
  final String normalized = (slug ?? '').trim().toLowerCase();
  return switch (normalized) {
    'global' => l10n.budgetsGlobalLabel,
    'supermarket' => l10n.catShortSupermarket,
    'restaurant' => l10n.catShortRestaurant,
    'shopping' => l10n.catShortShopping,
    'fuel' || 'transport' => l10n.catShortFuel,
    'health' => l10n.catShortHealth,
    'services' => l10n.catShortServices,
    _ => l10n.catShortOther,
  };
}
