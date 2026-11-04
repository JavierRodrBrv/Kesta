/// Multi-language strings catalog for SmartTickets / Kesta.
/// Supports Spanish ('es') and English ('en').
class AppStrings {
  const AppStrings._();

  static bool isEnglish(String locale) => locale.toLowerCase().startsWith('en');

  // Common & Navigation
  static String home(String locale) => isEnglish(locale) ? 'Home' : 'Inicio';
  static String analytics(String locale) => isEnglish(locale) ? 'Analytics' : 'Estadísticas';
  static String settings(String locale) => isEnglish(locale) ? 'Settings' : 'Ajustes';
  static String scanReceipt(String locale) => isEnglish(locale) ? 'Scan receipt with AI' : 'Escanear ticket con IA';
  static String cancel(String locale) => isEnglish(locale) ? 'Cancel' : 'Cancelar';
  static String close(String locale) => isEnglish(locale) ? 'Close' : 'Cerrar';
  static String save(String locale) => isEnglish(locale) ? 'Save' : 'Guardar';
  static String delete(String locale) => isEnglish(locale) ? 'Delete' : 'Eliminar';
  static String back(String locale) => isEnglish(locale) ? 'Back' : 'Volver';

  // S01 — Auth Screen
  static String signInTitle(String locale) => isEnglish(locale) ? 'Sign In' : 'Iniciar Sesión';
  static String signUpTitle(String locale) => isEnglish(locale) ? 'Create Account' : 'Crear Cuenta';
  static String authSubtitleSignIn(String locale) => isEnglish(locale)
      ? 'Your grocery basket under control: unlimited AI smart scans, store price tracking & instant VAT.'
      : 'Tu cesta bajo control: escaneos inteligentes con IA ilimitados, precios por tienda e IVA al instante.';
  static String authSubtitleSignUp(String locale) => isEnglish(locale)
      ? 'Create your account to save your receipts in the cloud and sync across all your devices.'
      : 'Crea tu cuenta para guardar tus tickets en la nube y sincronizar entre dispositivos.';
  static String continueWithGoogle(String locale) => isEnglish(locale) ? 'Continue with Google' : 'Continuar con Google';
  static String continueWithApple(String locale) => isEnglish(locale) ? 'Continue with Apple' : 'Continuar con Apple';
  static String orWithEmail(String locale) => isEnglish(locale) ? 'or with your email' : 'o con tu correo';
  static String fullNameLabel(String locale) => isEnglish(locale) ? 'Full Name' : 'Nombre completo';
  static String fullNameHint(String locale) => isEnglish(locale) ? 'e.g. Alex Rivera' : 'Ej. Alex Rivera';
  static String emailLabel(String locale) => isEnglish(locale) ? 'Email address' : 'Correo electrónico';
  static String emailHint(String locale) => 'tu@correo.es';
  static String passwordLabel(String locale) => isEnglish(locale) ? 'Password (min. 6 characters)' : 'Contraseña (mín. 6 caracteres)';
  static String confirmPasswordLabel(String locale) => isEnglish(locale) ? 'Confirm Password' : 'Confirmar contraseña';
  static String termsNotice(String locale) => isEnglish(locale)
      ? 'By signing up, you accept Kesta’s Terms of Service and Privacy Policy.'
      : 'Al registrarte aceptas las condiciones de uso y la política de privacidad de Kesta.';
  static String signInButton(String locale) => isEnglish(locale) ? 'Sign In' : 'Iniciar Sesión';
  static String signUpButton(String locale) => isEnglish(locale) ? 'Sign Up for Kesta' : 'Registrarme en Kesta';
  static String switchToSignUp(String locale) => isEnglish(locale)
      ? "Don't have an account? Sign up for free"
      : '¿No tienes cuenta? Regístrate gratis';
  static String switchToSignIn(String locale) => isEnglish(locale)
      ? 'Already have an account? Sign in here'
      : '¿Ya tienes cuenta? Inicia sesión aquí';
  static String passwordsDoNotMatch(String locale) => isEnglish(locale)
      ? 'Passwords do not match.'
      : 'Las contraseñas no coinciden.';
  static String passwordTooShort(String locale) => isEnglish(locale)
      ? 'Password must be at least 6 characters.'
      : 'La contraseña debe tener al menos 6 caracteres.';
  static String invalidCredentials(String locale) => isEnglish(locale)
      ? 'Invalid credentials or unregistered user. Please sign up if you do not have an account.'
      : 'Credenciales incorrectas o usuario no registrado. Regístrate si aún no tienes cuenta.';

  // S02 — Home & Offline Banner
  static String offlineBannerTitle(String locale) => isEnglish(locale)
      ? 'Offline Mode Active'
      : 'Modo sin conexión activo';
  static String offlineBannerSubtitle(String locale) => isEnglish(locale)
      ? 'Receipts are saved locally on this device and will sync when online.'
      : 'Tus tickets se guardan de forma local y se sincronizarán al conectar.';
  static String emptyReceiptsTitle(String locale) => isEnglish(locale)
      ? 'Your basket is empty'
      : 'Tu cesta está vacía';
  static String emptyReceiptsSubtitle(String locale) => isEnglish(locale)
      ? 'Scan your first receipt with the center button to extract your items with AI.'
      : 'Escanea tu primer ticket con el botón central para extraer tus compras con IA.';
  static String allReceipts(String locale) => isEnglish(locale) ? 'All' : 'Todos';
  static String viewAll(String locale) => isEnglish(locale) ? 'View all receipts' : 'Ver todos los tickets';
  static String deleteTicketConfirm(String locale, String merchant) => isEnglish(locale)
      ? 'Are you sure you want to delete the receipt from $merchant?'
      : '¿Seguro que deseas borrar el ticket de $merchant?';

  // S10 — Settings Screen
  static String settingsTitle(String locale) => isEnglish(locale) ? 'Settings & Export' : 'Ajustes y Exportación';
  static String unlimitedBadge(String locale) => 'Freemium';
  static String freemiumBadge(String locale) => 'Freemium';
  static String aiScannerTitle(String locale) => isEnglish(locale) ? 'AI Smart Scanner' : 'Escáner Inteligente con IA';
  static String aiScannerDesc(String locale) => isEnglish(locale)
      ? 'Kesta extracts and catalogs your receipts with computer vision: store, date, item breakdown & VAT details.'
      : 'Kesta extrae y cataloga tus tickets en la nube con visión por computadora: comercio, fecha, desglose de artículos e IVA al detalle.';
  static String unlimitedScannerTitle(String locale) => isEnglish(locale) ? 'Smart scanning with AI' : 'Escaneo inteligente con IA';
  static String unlimitedScannerDesc(String locale) => isEnglish(locale)
      ? 'Receipt extraction powered by computer vision & generative AI'
      : 'Extracción con visión por computadora e IA generativa';
  static String preferencesTitle(String locale) => isEnglish(locale) ? 'Preferences & Network' : 'Preferencias y Red';
  static String themeLabel(String locale) => isEnglish(locale) ? 'Theme' : 'Tema';
  static String themeLight(String locale) => isEnglish(locale) ? 'Light' : 'Claro';
  static String themeDark(String locale) => isEnglish(locale) ? 'Dark' : 'Oscuro';
  static String themeSystem(String locale) => isEnglish(locale) ? 'Auto' : 'Auto';
  static String languageLabel(String locale) => isEnglish(locale) ? 'Language' : 'Idioma';
  static String currencyLabel(String locale) => isEnglish(locale) ? 'Main Currency' : 'Moneda principal';
  static String offlineModeTitle(String locale) => isEnglish(locale)
      ? 'Simulate offline mode (Offline)'
      : 'Simular modo sin conexión (Offline)';
  static String offlineModeDesc(String locale) => isEnglish(locale)
      ? 'Local queries work offline; AI scanner requires internet.'
      : 'Las consultas funcionan offline; el escáner IA requiere internet.';
  static String accountingExportTitle(String locale) => isEnglish(locale)
      ? 'Accounting Export (Freelance / Self-employed)'
      : 'Exportación Contable (Autónomos)';
  static String accountingExportDesc(String locale) => isEnglish(locale)
      ? 'Generates a CSV file with taxable base, VAT breakdown, and totals.'
      : 'Genera un archivo CSV con base imponible, desglose de IVA y totales.';
  static String deductibleOnlyLabel(String locale) => isEnglish(locale)
      ? 'Only tax-deductible receipts'
      : 'Solo tickets marcados como deducibles';
  static String downloadCsvButton(String locale) => isEnglish(locale)
      ? 'Download CSV book with VAT'
      : 'Descargar libro CSV con IVA';
  static String csvReadyTitle(String locale) => isEnglish(locale)
      ? 'CSV Export Ready'
      : 'Exportación CSV lista';
  static String helpAndLegalTitle(String locale) => isEnglish(locale) ? 'Help & Legal' : 'Ayuda y Legal';
  static String privacyTitle(String locale) => isEnglish(locale) ? 'Privacy Policy' : 'Privacidad';
  static String privacySubtitle(String locale) => isEnglish(locale)
      ? 'How your data & receipts are processed'
      : 'Cómo protegemos tus datos y tickets';
  static String eulaTitle(String locale) => 'EULA';
  static String eulaSubtitle(String locale) => isEnglish(locale)
      ? 'End-User License Agreement'
      : 'Términos y condiciones de uso';
  static String contactTitle(String locale) => isEnglish(locale) ? 'Contact Us' : 'Contáctanos';
  static String contactSubtitle(String locale) => isEnglish(locale)
      ? 'Questions, feedback, or support'
      : 'Dudas, sugerencias o soporte';
  static String tutorialTitle(String locale) => isEnglish(locale) ? 'View Tutorial' : 'Ver el tutorial';
  static String tutorialSubtitle(String locale) => isEnglish(locale)
      ? 'Step-by-step walkthrough of features'
      : 'Aprende a usar Kesta paso a paso';
  static String rateAppTitle(String locale) => isEnglish(locale) ? 'Rate the App' : 'Valorar la app';
  static String appVersionLabel(String locale) => 'v1.0.0 (Build 12)';
  static String signOut(String locale) => isEnglish(locale) ? 'Sign Out' : 'Cerrar sesión';
  static String deleteAccountTitle(String locale) => isEnglish(locale) ? 'Delete account and data' : 'Eliminar cuenta y datos';
  static String deleteAccountDialogTitle(String locale) => isEnglish(locale)
      ? 'Permanently delete account'
      : 'Eliminar cuenta permanentemente';
  static String deleteAccountDialogDesc(String locale) => isEnglish(locale)
      ? 'We will immediately delete your account and all receipts both in the cloud and on this device. No trace remains.'
      : 'Borraremos de inmediato tu cuenta y todos tus tickets tanto en la nube como en este teléfono. No queda rastro.';
  static String deleteAccountConfirm(String locale) => isEnglish(locale) ? 'Delete account' : 'Eliminar cuenta';
}
