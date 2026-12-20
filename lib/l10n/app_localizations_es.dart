// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Spanish Castilian (`es`).
class AppLocalizationsEs extends AppLocalizations {
  AppLocalizationsEs([String locale = 'es']) : super(locale);

  @override
  String get appTitle => 'Kesta';

  @override
  String get navHome => 'Inicio';

  @override
  String get navAnalytics => 'Estadísticas';

  @override
  String get navSettings => 'Ajustes';

  @override
  String get navScanReceipt => 'Escanear ticket con IA';

  @override
  String get actionCancel => 'Cancelar';

  @override
  String get actionClose => 'Cerrar';

  @override
  String get actionSave => 'Guardar';

  @override
  String get actionDelete => 'Eliminar';

  @override
  String get actionBack => 'Volver';

  @override
  String get actionRetry => 'Reintentar';

  @override
  String get actionAdd => 'Añadir';

  @override
  String get actionNext => 'Siguiente';

  @override
  String get actionPrevious => 'Anterior';

  @override
  String get actionSend => 'Enviar';

  @override
  String get actionConfirm => 'Confirmar';

  @override
  String get actionEdit => 'Editar';

  @override
  String get catAll => 'Todos';

  @override
  String get catAllFem => 'Todas';

  @override
  String get catSupermarket => 'Supermercado';

  @override
  String get catRestaurant => 'Restaurantes y Cafés';

  @override
  String get catShopping => 'Compras y Hogar';

  @override
  String get catFuel => 'Gasolinera y Transporte';

  @override
  String get catHealth => 'Salud y Farmacia';

  @override
  String get catServices => 'Servicios y Facturas';

  @override
  String get catOther => 'Otros Gastos';

  @override
  String get catShortSupermarket => 'Supermercado';

  @override
  String get catShortRestaurant => 'Restaurantes';

  @override
  String get catShortShopping => 'Compras';

  @override
  String get catShortFuel => 'Gasolinera';

  @override
  String get catShortHealth => 'Salud';

  @override
  String get catShortServices => 'Servicios';

  @override
  String get catShortOther => 'Otros';

  @override
  String get offlineChip => 'Modo Offline';

  @override
  String get offlineSnackbar =>
      'Sin conexión a internet. Tus tickets guardados siguen disponibles en modo offline.';

  @override
  String get onlineRestoredSnackbar =>
      'Conexión restaurada. Sincronizando tus tickets...';

  @override
  String get offlineBannerTitle => 'Modo sin conexión activo';

  @override
  String get offlineBannerSubtitle =>
      'Tus tickets se guardan de forma local y se sincronizarán al conectar.';

  @override
  String get offlineScanError =>
      'Necesitas conexión a internet para escanear tickets con IA. Puedes introducir el ticket manualmente.';

  @override
  String get authSignInTitle => 'Iniciar Sesión';

  @override
  String get authSignUpTitle => 'Crear Cuenta';

  @override
  String get authSubtitleSignIn =>
      'Tu cesta bajo control: escaneos inteligentes con IA ilimitados, precios por tienda e IVA al instante.';

  @override
  String get authSubtitleSignUp =>
      'Crea tu cuenta para guardar tus tickets en la nube y sincronizar entre dispositivos.';

  @override
  String get authContinueWithGoogle => 'Continuar con Google';

  @override
  String get authContinueWithApple => 'Continuar con Apple';

  @override
  String get authOrWithEmail => 'o con tu correo';

  @override
  String get authFullNameLabel => 'Nombre completo';

  @override
  String get authFullNameHint => 'Ej. Alex Rivera';

  @override
  String get authEmailLabel => 'Correo electrónico';

  @override
  String get authEmailHint => 'tu@correo.es';

  @override
  String get authPasswordLabel => 'Contraseña (mín. 6 caracteres)';

  @override
  String get authConfirmPasswordLabel => 'Confirmar contraseña';

  @override
  String get authTermsNotice =>
      'Al registrarte aceptas las condiciones de uso y la política de privacidad de Kesta.';

  @override
  String get authSignInButton => 'Iniciar Sesión';

  @override
  String get authSignUpButton => 'Registrarme en Kesta';

  @override
  String get authSwitchToSignUp => '¿No tienes cuenta? Regístrate gratis';

  @override
  String get authSwitchToSignIn => '¿Ya tienes cuenta? Inicia sesión aquí';

  @override
  String get authPasswordsDoNotMatch => 'Las contraseñas no coinciden.';

  @override
  String get authPasswordTooShort =>
      'La contraseña debe tener al menos 6 caracteres.';

  @override
  String get authInvalidCredentials =>
      'Credenciales incorrectas o usuario no registrado. Regístrate si aún no tienes cuenta.';

  @override
  String get authLoadingVerifying => 'Verificando tu cuenta...';

  @override
  String get authLoadingSyncing => 'Sincronizando tus tickets...';

  @override
  String get authLoadingPreparing => 'Preparando tu espacio...';

  @override
  String get authLoadingSubtitle => 'Conectando de forma segura con Kesta';

  @override
  String get authVerifyEmailTitle => 'Revisa tu bandeja de entrada';

  @override
  String authVerifyEmailBody(String email) {
    return 'Hemos enviado un enlace de confirmación a $email. Ábrelo desde este móvil para confirmar tu cuenta y entrar automáticamente en Kesta.';
  }

  @override
  String get authVerifyEmailHint =>
      'Si no lo ves en un minuto, revisa la carpeta de correo no deseado.';

  @override
  String get authVerifyGoToSignIn => 'Ir a Iniciar Sesión';

  @override
  String get authVerifyResend => 'Reenviar correo de confirmación';

  @override
  String get authVerifyResentSuccess =>
      'Correo de confirmación reenviado. Revisa tu bandeja de entrada.';

  @override
  String get authCallbackInvalidLink =>
      'El enlace de confirmación no es válido o ha caducado. Inicia sesión o solicita uno nuevo.';

  @override
  String get errAuthInvalidOtp =>
      'El código de 6 dígitos no es válido o ha caducado. Revisa tu correo o solicita uno nuevo.';

  @override
  String get errAuthSessionExpired =>
      'Tu sesión ha caducado. Inicia sesión de nuevo para seguir sincronizando tus tickets.';

  @override
  String get authForgotPasswordLink => '¿Olvidaste tu contraseña?';

  @override
  String get authForgotPasswordTitle => 'Recuperar contraseña';

  @override
  String get authForgotPasswordSubtitle =>
      'Introduce tu correo electrónico y te enviaremos un enlace y un código de 6 dígitos para crear una nueva contraseña.';

  @override
  String get authForgotPasswordButton => 'Enviar enlace y código';

  @override
  String get authForgotPasswordBackToSignIn => 'Volver a Iniciar Sesión';

  @override
  String get authVerifyOtpSectionLabel =>
      '¿Abriste el correo en un PC u otro dispositivo? Introduce el código de 6 dígitos:';

  @override
  String get authVerifyOtpButton => 'Verificar código';

  @override
  String get authRecoveryEmailTitle => 'Revisa tu bandeja de entrada';

  @override
  String authRecoveryEmailBody(String email) {
    return 'Si existe una cuenta con $email, hemos enviado un enlace y un código de 6 dígitos. Abre el enlace en este móvil o introduce el código aquí abajo.';
  }

  @override
  String get authResetPasswordTitle => 'Nueva contraseña';

  @override
  String get authResetPasswordSubtitle =>
      'Introduce una nueva contraseña segura para tu cuenta de Kesta.';

  @override
  String get authResetPasswordNewLabel =>
      'Nueva contraseña (mín. 6 caracteres)';

  @override
  String get authResetPasswordConfirmLabel => 'Confirmar nueva contraseña';

  @override
  String get authResetPasswordButton => 'Guardar y entrar';

  @override
  String get errNetworkOffline =>
      'Sin conexión a internet. Comprueba tu red e inténtalo de nuevo.';

  @override
  String get errAuthOffline =>
      'No se puede iniciar sesión ni crear una cuenta porque no hay conexión a internet. Conéctate e inténtalo de nuevo.';

  @override
  String get errAuthGoogleCancelled => 'Inicio de sesión con Google cancelado.';

  @override
  String get errAuthGoogleUnavailable =>
      'No se pudo completar el inicio de sesión con Google. Inténtalo de nuevo más tarde.';

  @override
  String get errAuthInvalidEmail => 'Introduce un correo electrónico válido.';

  @override
  String get errAuthConfirmEmail =>
      'Cuenta creada. Revisa tu correo electrónico para confirmarla antes de iniciar sesión.';

  @override
  String get errAuthEmailAlreadyRegistered =>
      'Este correo ya está registrado en Kesta. Inicia sesión en su lugar.';

  @override
  String get errAuthRateLimited =>
      'Demasiados intentos en poco tiempo. Espera unos segundos e inténtalo de nuevo.';

  @override
  String get errAuthGeneric =>
      'No se pudo iniciar sesión en este momento. Inténtalo de nuevo.';

  @override
  String get errServerTimeout =>
      'La conexión tardó demasiado en responder. Inténtalo de nuevo.';

  @override
  String get errServerUnavailable =>
      'El servicio no está disponible temporalmente. Inténtalo de nuevo en unos momentos.';

  @override
  String get errScanImageUnreadable =>
      'No se ha podido leer el ticket con la nitidez requerida. Acércate a los productos y reintenta.';

  @override
  String get errAccountDeleteFailed =>
      'No se pudo eliminar la cuenta en el servidor. Comprueba tu conexión e inténtalo de nuevo.';

  @override
  String get errMerchantRequired => 'El nombre del comercio es obligatorio.';

  @override
  String get errItemsRequired => 'El ticket debe incluir al menos un producto.';

  @override
  String get errBudgetLimitInvalid => 'El límite mensual debe ser mayor que 0.';

  @override
  String get errReceiptNotFound => 'No se encontró el ticket solicitado.';

  @override
  String get errReceiptDuplicate =>
      'Este ticket ya fue registrado anteriormente.';

  @override
  String get errUnknown =>
      'Ha ocurrido un error inesperado. Inténtalo de nuevo.';

  @override
  String get homeWelcomeBack => 'Bienvenido de nuevo,';

  @override
  String get homeTotalSpentLabel => 'Gasto registrado en tickets';

  @override
  String homeReceiptCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count tickets',
      one: '1 ticket',
    );
    return '$_temp0';
  }

  @override
  String homeProductCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count productos',
      one: '1 producto',
    );
    return '$_temp0';
  }

  @override
  String get homeSearchTooltip => 'Buscar tickets';

  @override
  String get homeSettingsTooltip => 'Ajustes';

  @override
  String get homeEmptyTitle => 'Tu cesta está vacía';

  @override
  String get homeEmptySubtitle =>
      'Escanea tu primer ticket con el botón central para extraer tus compras con IA.';

  @override
  String get homeCategoryEmptyTitle => 'No hay tickets en esta categoría';

  @override
  String get homeViewAllReceipts => 'Ver todos los tickets';

  @override
  String get homeDeleteTicketTitle => 'Eliminar ticket';

  @override
  String homeDeleteTicketConfirm(String merchant) {
    return '¿Seguro que deseas borrar el ticket de $merchant?';
  }

  @override
  String get homeViewDetails => 'Ver detalles del ticket';

  @override
  String get homeDeleteTicketAction => 'Eliminar ticket';

  @override
  String get homeRecentReceipts => 'Tickets recientes';

  @override
  String get addModalTitle => 'Añadir Ticket';

  @override
  String get addModalSubtitle => 'Elige cómo quieres registrar tu compra';

  @override
  String get addModalScanCamera => 'Escanear con cámara';

  @override
  String get addModalScanCameraDesc =>
      'Recorte automático y extracción IA en segundos';

  @override
  String get addModalPickGallery => 'Elegir de la galería';

  @override
  String get addModalPickGalleryDesc =>
      'Importa una foto guardada de tu ticket';

  @override
  String get addModalImportFile => 'Importar PDF o imagen';

  @override
  String get addModalImportFileDesc =>
      'Facturas digitales y tickets electrónicos';

  @override
  String get addModalManualEntry => 'Entrada manual';

  @override
  String get addModalManualEntryDesc =>
      'Crea un ticket en blanco y añade productos';

  @override
  String get aiScanningTitle => 'Leyendo ticket con IA';

  @override
  String get aiScanningSubtitle =>
      'Analizando imagen y detectando productos...';

  @override
  String get aiScanningPdfTitle => 'Extrayendo ticket de PDF';

  @override
  String get aiScanningPdfSubtitle =>
      'Procesando documento PDF y extrayendo líneas...';

  @override
  String get aiScanningTip => 'Esto suele tardar unos segundos';

  @override
  String get aiScanErrorTitle => 'No se pudo leer el ticket';

  @override
  String get aiScanErrorDefault =>
      'No hemos podido extraer los productos con claridad. Intenta acercarte más al ticket con buena luz.';

  @override
  String get aiScanTip1 => 'Estira bien el ticket sobre una superficie oscura';

  @override
  String get aiScanTip2 =>
      'Asegúrate de que los precios y textos estén enfocados';

  @override
  String get aiScanTip3 => 'Evita sombras o reflejos sobre el papel térmico';

  @override
  String get aiScanRetryCamera => 'Reintentar con cámara';

  @override
  String get aiScanRetryGallery => 'Elegir otra foto';

  @override
  String get aiScanManualFallback => 'Introducir manualmente';

  @override
  String get scannerCloseTooltip => 'Cerrar escáner';

  @override
  String get scannerFlashTooltip => 'Alternar flash';

  @override
  String get scannerPlaceDocumentHint => 'Coloca el documento en el visor';

  @override
  String get scannerAutoLabel => 'Automático';

  @override
  String get scannerManualLabel => 'Manual';

  @override
  String get scannerGalleryTooltip => 'Abrir galería';

  @override
  String get scannerCaptureTooltip => 'Capturar ticket';

  @override
  String get scannerManualEntryTooltip => 'Entrada manual';

  @override
  String get scannerProcessError => 'No se pudo procesar la imagen escaneada.';

  @override
  String get scannerCameraError => 'No se pudo acceder a la cámara.';

  @override
  String get scannerGalleryError =>
      'No se pudo abrir la imagen desde la galería.';

  @override
  String get reviewTitle => 'Editar Ticket';

  @override
  String get reviewConfirmTooltip => 'Confirmar y guardar en Kesta';

  @override
  String get reviewNoDraft => 'No hay ningún borrador activo.';

  @override
  String get reviewMerchantLabel => 'Comercio';

  @override
  String get reviewDateLabel => 'Fecha (DD/MM/AAAA)';

  @override
  String get reviewPickDateTooltip => 'Seleccionar fecha';

  @override
  String get reviewCategoryLabel => 'Categoría';

  @override
  String get reviewCategorySheetTitle => 'Seleccionar categoría';

  @override
  String get reviewDeductibleTitle => 'Gasto deducible (IVA / IRPF)';

  @override
  String get reviewDeductibleSubtitle =>
      'Incluir al exportar tickets deducibles a CSV';

  @override
  String get reviewTicketTotalLabel => 'Total del ticket';

  @override
  String get reviewProductsHeader => 'Productos';

  @override
  String get reviewItemNameLabel => 'Nombre';

  @override
  String get reviewItemQtyLabel => 'Cantidad';

  @override
  String get reviewItemUnitPriceLabel => 'Precio unitario';

  @override
  String get reviewItemWeightLabel => 'Peso (kg)';

  @override
  String get reviewItemPricePerKgLabel => 'Precio por kg';

  @override
  String get reviewItemTotalPriceLabel => 'Precio total';

  @override
  String get reviewRecalculate => 'Recalcular';

  @override
  String reviewDeleteItemTooltip(int index) {
    return 'Eliminar producto #$index';
  }

  @override
  String get reviewErrMerchantEmpty => 'Introduce el nombre del comercio.';

  @override
  String get reviewErrDateInvalid => 'Introduce una fecha válida (DD/MM/AAAA).';

  @override
  String get reviewErrNoItems => 'Añade al menos un producto al ticket.';

  @override
  String get reviewErrSaveFailed => 'No se pudo guardar el ticket.';

  @override
  String get detailsTitle => 'Detalles del Ticket';

  @override
  String get detailsNotFound => 'Ticket no encontrado.';

  @override
  String get detailsEditTooltip => 'Editar líneas del ticket';

  @override
  String get detailsDeleteTooltip => 'Eliminar ticket';

  @override
  String get detailsDeductibleBadge => 'Gasto deducible de IVA / IRPF';

  @override
  String get detailsPhotoTitle => 'Ticket físico escaneado';

  @override
  String get detailsPhotoTapHint => 'Toca para ampliar';

  @override
  String get detailsProductsHeader => 'Productos';

  @override
  String get detailsProductsHint =>
      'Toca cualquier producto para comparar su precio entre supermercados';

  @override
  String detailsQuantityLabel(String qty) {
    return 'Cantidad: $qty';
  }

  @override
  String get detailsVatHeader => 'Desglose de IVA';

  @override
  String detailsVatRate(int rate) {
    return 'IVA $rate%';
  }

  @override
  String detailsVatLine(String vat, String net) {
    return 'Cuota: $vat (Base: $net)';
  }

  @override
  String get searchHint => 'Buscar comercio o producto...';

  @override
  String get searchFilterTooltip => 'Filtrar por categoría';

  @override
  String get searchFilterTitle => 'Filtrar por categoría';

  @override
  String get searchEmptyTitle => 'No hay tickets que coincidan';

  @override
  String get searchEmptySubtitle =>
      'Prueba con otro comercio, producto o limpia el filtro activo.';

  @override
  String get searchClearFilter => 'Limpiar filtro';

  @override
  String get analyticsTitle => 'Estadísticas';

  @override
  String get analyticsBudgetsTooltip => 'Configurar presupuestos';

  @override
  String get analyticsPeriodMonth => 'Este mes';

  @override
  String get analyticsPeriodYear => 'Este año';

  @override
  String get analyticsPeriodAll => 'Todo';

  @override
  String get analyticsFullHistory => 'Histórico Completo';

  @override
  String analyticsYearLabel(int year) {
    return 'Año $year';
  }

  @override
  String get analyticsSelectMonthTitle => 'Seleccionar mes';

  @override
  String get analyticsKpiTickets => 'Tickets';

  @override
  String get analyticsKpiTotal => 'Total gastado';

  @override
  String get analyticsKpiAvg => 'Promedio';

  @override
  String get analyticsStoresHeader => 'Tiendas';

  @override
  String get analyticsMostVisited => 'Tienda más visitada';

  @override
  String get analyticsMostExpensive => 'Tienda más cara';

  @override
  String analyticsVisitsCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count visitas',
      one: '1 visita',
    );
    return '$_temp0';
  }

  @override
  String get analyticsByMonthHeader => 'Gastos por mes';

  @override
  String get analyticsByCategoryHeader => 'Gastos por categoría';

  @override
  String get analyticsEmptyTitle => 'Sin datos en este período';

  @override
  String get analyticsEmptySubtitle =>
      'Escanea o añade un ticket para ver el desglose de tus gastos.';

  @override
  String get analyticsBudgetsCardTitle => 'Presupuestos y Alertas';

  @override
  String get analyticsBudgetsCardSubtitle =>
      'Configura límites de gasto por categoría';

  @override
  String get priceHistoryTitle => 'Comparador de Precios';

  @override
  String get priceHistoryEmpty =>
      'No hay historial de precios disponible para este producto.';

  @override
  String get priceHistoryMin => 'Mínimo';

  @override
  String get priceHistoryLast => 'Último';

  @override
  String get priceHistoryMax => 'Máximo';

  @override
  String get priceHistoryAlertTitle => 'Aviso de bajada de precio';

  @override
  String get priceHistoryAlertSubtitle =>
      'Notificar cuando cueste menos en cualquier tienda';

  @override
  String get priceHistoryByStoreHeader => 'Registro por establecimiento';

  @override
  String get priceHistoryNoRecords => 'Todavía no hay compras registradas.';

  @override
  String get budgetsTitle => 'Presupuestos y Alertas';

  @override
  String get budgetsEmptyTitle => 'Sin presupuestos configurados';

  @override
  String get budgetsEmptySubtitle =>
      'Aquí aparecerán tus límites de gasto mensual.';

  @override
  String get budgetsGlobalLabel => 'Presupuesto Mensual Global';

  @override
  String budgetsEditTooltip(String category) {
    return 'Editar límite de $category';
  }

  @override
  String budgetsEditDialogTitle(String category) {
    return 'Límite para $category';
  }

  @override
  String budgetsLimitInputLabel(String currency) {
    return 'Límite mensual ($currency)';
  }

  @override
  String get budgetsLimitInvalidError => 'Introduce un importe mayor que 0.';

  @override
  String budgetsSpentOfLimit(String spent, String limit) {
    return '$spent de $limit';
  }

  @override
  String get budgetsOverBudget => 'Presupuesto excedido';

  @override
  String get budgetsNearLimit => 'Cerca del límite';

  @override
  String get budgetsOnTrack => 'Bajo control';

  @override
  String get settingsTitle => 'Ajustes y Exportación';

  @override
  String get settingsFreemiumBadge => 'Freemium';

  @override
  String get settingsAiScannerTitle => 'Escáner Inteligente con IA';

  @override
  String get settingsAiScannerDesc =>
      'Kesta extrae y cataloga tus tickets en la nube con visión por computadora: comercio, fecha, desglose de artículos e IVA al detalle.';

  @override
  String get settingsUnlimitedScannerTitle => 'Escaneo inteligente con IA';

  @override
  String get settingsUnlimitedScannerDesc =>
      'Extracción con visión por computadora e IA generativa';

  @override
  String get settingsPreferencesTitle => 'Preferencias';

  @override
  String get settingsThemeLabel => 'Tema';

  @override
  String get settingsThemeLight => 'Claro';

  @override
  String get settingsThemeDark => 'Oscuro';

  @override
  String get settingsThemeSystem => 'Auto';

  @override
  String get settingsLanguageLabel => 'Idioma';

  @override
  String get settingsCurrencyLabel => 'Moneda principal';

  @override
  String get settingsAccountingExportTitle =>
      'Exportación Contable (Autónomos)';

  @override
  String get settingsAccountingExportDesc =>
      'Genera un archivo CSV con base imponible, desglose de IVA y totales.';

  @override
  String get settingsDeductibleOnlyLabel =>
      'Solo tickets marcados como deducibles';

  @override
  String get settingsDownloadCsvButton => 'Descargar libro CSV con IVA';

  @override
  String get settingsCsvReadyTitle => 'Exportación CSV lista';

  @override
  String get settingsCsvExportError => 'No se pudo generar la exportación CSV.';

  @override
  String get settingsHelpAndLegalTitle => 'Ayuda y Legal';

  @override
  String get settingsPrivacyTitle => 'Privacidad';

  @override
  String get settingsPrivacySubtitle => 'Cómo protegemos tus datos y tickets';

  @override
  String get settingsEulaTitle => 'EULA';

  @override
  String get settingsEulaSubtitle => 'Términos y condiciones de uso';

  @override
  String get settingsContactTitle => 'Contáctanos';

  @override
  String get settingsContactSubtitle => 'Dudas, sugerencias o soporte';

  @override
  String get settingsTutorialTitle => 'Ver el tutorial';

  @override
  String get settingsTutorialSubtitle => 'Aprende a usar Kesta paso a paso';

  @override
  String get settingsRateAppTitle => 'Valorar la app';

  @override
  String get settingsRateDialogTitle => '¿Te está gustando Kesta?';

  @override
  String get settingsRateDialogDesc =>
      'Tu valoración nos ayuda a seguir mejorando el escáner IA y añadiendo nuevas funciones.';

  @override
  String get settingsRateThanks => '¡Gracias por valorar Kesta!';

  @override
  String get settingsSignOut => 'Cerrar sesión';

  @override
  String get settingsSignOutConfirmTitle => '¿Cerrar sesión?';

  @override
  String get settingsSignOutConfirmDesc =>
      'Tendrás que volver a iniciar sesión para acceder a tus tickets sincronizados.';

  @override
  String get settingsDeleteAccountTitle => 'Eliminar cuenta y datos';

  @override
  String get settingsDeleteAccountDialogTitle =>
      'Eliminar cuenta permanentemente';

  @override
  String get settingsDeleteAccountDialogDesc =>
      'Borraremos de inmediato tu cuenta y todos tus tickets tanto en la nube como en este teléfono. No queda rastro.';

  @override
  String get settingsDeleteAccountConfirm => 'Eliminar cuenta';

  @override
  String get contactModalTitle => 'Contáctanos';

  @override
  String get contactModalDesc =>
      '¿Tienes dudas, sugerencias o has detectado algún problema? Estamos aquí para ayudarte.';

  @override
  String get contactOpenMailApp => 'Abrir app de correo';

  @override
  String get contactMailCopiedFallback =>
      'No se pudo abrir la app de correo. Dirección copiada al portapapeles.';

  @override
  String get tutorialStep1Tag => 'PASO 1 DE 4';

  @override
  String get tutorialStep1Title => 'Escanea cualquier ticket en segundos';

  @override
  String get tutorialStep1Desc =>
      'Apunta con tu cámara o sube una foto/PDF. La IA de Kesta lee comercio, fecha, cada producto, pesos e IVA automáticamente.';

  @override
  String get tutorialStep2Tag => 'PASO 2 DE 4';

  @override
  String get tutorialStep2Title => 'Compara precios entre tiendas';

  @override
  String get tutorialStep2Desc =>
      'Toca cualquier producto dentro de un ticket guardado para ver su evolución histórica y saber dónde está más barato.';

  @override
  String get tutorialStep3Tag => 'PASO 3 DE 4';

  @override
  String get tutorialStep3Title => 'Presupuestos, Estadísticas y CSV con IVA';

  @override
  String get tutorialStep3Desc =>
      'Controla tu gasto mensual por categoría, activa alertas, marca gastos deducibles y exporta libros CSV para contabilidad.';

  @override
  String get tutorialStep4Tag => 'TU PRIMER PASO';

  @override
  String get tutorialStep4Title => '¿Listo para tomar el control?';

  @override
  String get tutorialStep4Desc =>
      'Escanea tu primer ticket ahora o añade uno manualmente para empezar a construir tu historial inteligente.';

  @override
  String get tutorialStartScanning => 'Escanear mi primer ticket';

  @override
  String get onboardingSkip => 'Saltar';

  @override
  String get onboardingGetStarted => 'Empezar';

  @override
  String get onboardingGotIt => 'Entendido';

  @override
  String get onboardingPlayDemo => 'Reproducir';

  @override
  String get onboardingPauseDemo => 'Pausar';

  @override
  String get onboardingSlide1Title => 'Escanea tu ticket en 1 toque';

  @override
  String get onboardingSlide1Desc =>
      'Pulsa el botón central, apunta al ticket y la IA extrae comercio, productos, pesos e IVA.';

  @override
  String get onboardingSlide1Scene1 => '1 · Pulsa escanear';

  @override
  String get onboardingSlide1Scene2 => '2 · IA leyendo ticket';

  @override
  String get onboardingSlide1Scene3 => '3 · ¡Guardado en Kesta!';

  @override
  String get onboardingSlide2Title => 'Filtra tus gastos al instante';

  @override
  String get onboardingSlide2Desc =>
      'Cada ticket tiene su categoría e icono. Toca Gasolinera, Supermercado o Servicios para filtrar al momento.';

  @override
  String get onboardingSlide2Scene1 => '1 · Toca Gasolinera';

  @override
  String get onboardingSlide2Scene2 => '2 · Toca Supermercado';

  @override
  String get onboardingSlide2Scene3 => '3 · Toca Servicios';

  @override
  String get onboardingSlide3Title => 'Descubre dónde está más barato';

  @override
  String get onboardingSlide3Desc =>
      'Toca un producto dentro de tu ticket y compara al segundo su precio por kilo entre tiendas.';

  @override
  String get onboardingSlide3Scene1 => '1 · Toca \"BANANA\"';

  @override
  String get onboardingSlide3Scene2 => '2 · Comparando tiendas';

  @override
  String get onboardingSlide3Scene3 => '3 · -11% más barato en DIA';

  @override
  String get onboardingSlide4Title => 'Presupuestos y CSV con IVA';

  @override
  String get onboardingSlide4Desc =>
      'Marca un ticket como deducible, vigila tus límites mensuales y descarga tu libro contable en CSV.';

  @override
  String get onboardingSlide4Scene1 => '1 · Marca deducible';

  @override
  String get onboardingSlide4Scene2 => '2 · Presupuesto actualizado';

  @override
  String get onboardingSlide4Scene3 => '3 · CSV con IVA listo';

  @override
  String get recurringTitle => 'Gastos Recurrentes';

  @override
  String get recurringTooltip => 'Gastos recurrentes';

  @override
  String get recurringAddTooltip => 'Añadir gasto recurrente';

  @override
  String get recurringAddAction => 'Añadir gasto fijo';

  @override
  String get recurringMonthlyTotalLabel => 'Total mensual fijo';

  @override
  String recurringActiveCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count gastos activos',
      one: '1 gasto activo',
      zero: 'Sin gastos activos',
    );
    return '$_temp0';
  }

  @override
  String get recurringEmptyTitle => 'Sin gastos recurrentes';

  @override
  String get recurringEmptySubtitle =>
      'Añade tus suscripciones, alquiler o facturas fijas para registrarlas cada mes automáticamente.';

  @override
  String recurringDayOfMonthSubtitle(int day) {
    return 'Se registra el día $day de cada mes';
  }

  @override
  String recurringPausedSubtitle(int day) {
    return 'Pausado · Día $day de cada mes';
  }

  @override
  String recurringEditTooltip(String name) {
    return 'Editar $name';
  }

  @override
  String recurringToggleTooltip(String name) {
    return 'Activar o pausar $name';
  }

  @override
  String get recurringCreateDialogTitle => 'Nuevo gasto recurrente';

  @override
  String get recurringEditDialogTitle => 'Editar gasto recurrente';

  @override
  String get recurringNameLabel => 'Nombre del gasto';

  @override
  String get recurringNameHint => 'Ej. Alquiler, Gimnasio, Fibra...';

  @override
  String recurringAmountLabel(String currency) {
    return 'Importe mensual ($currency)';
  }

  @override
  String get recurringDayLabel => 'Día de cobro (1-31)';

  @override
  String get recurringDeductibleLabel => 'Gasto deducible';

  @override
  String get recurringDeductibleSubtitle =>
      'Incluir al exportar tickets deducibles';

  @override
  String get recurringEditNote =>
      'Los cambios aplicarán a partir de este mes sin alterar meses pasados.';

  @override
  String get recurringErrNameEmpty => 'Introduce un nombre para el gasto.';

  @override
  String get recurringErrAmountInvalid => 'Introduce un importe mayor que 0.';

  @override
  String get recurringErrDayInvalid => 'Introduce un día válido entre 1 y 31.';

  @override
  String get recurringSaveError => 'No se pudo guardar el gasto recurrente.';

  @override
  String get recurringBadgeShort => 'Fijo';

  @override
  String get reviewRecurringTitle => 'Gasto recurrente mensual';

  @override
  String reviewRecurringSubtitle(int day) {
    return 'Se registrará automáticamente el día $day de cada mes';
  }

  @override
  String recurringDetailsBadge(int day) {
    return 'Recurrente mensual · Día $day';
  }

  @override
  String get recurringManageAction => 'Gestionar recurrencia';

  @override
  String get updateAvailableTitle => 'Nueva actualización disponible';

  @override
  String updateVersionTransition(String current, String latest) {
    return 'v$current → v$latest';
  }

  @override
  String get updateReleaseNotesLabel => 'Novedades';

  @override
  String get updateDefaultNotes =>
      'Mejoras de rendimiento, estabilidad y nuevas funcionalidades.';

  @override
  String get updateActionNow => 'Actualizar ahora';

  @override
  String get updateActionLater => 'Más tarde';

  @override
  String get updateActionOpenGithub => 'Abrir en GitHub';

  @override
  String get updateActionInstallAgain => 'Instalar APK';

  @override
  String get updateDownloading => 'Descargando actualización...';

  @override
  String get updatePermissionNeeded =>
      'Activa \'Permitir desde esta fuente\' en Ajustes y pulsa \'Instalar APK\' para completar la actualización.';

  @override
  String get updateDownloadError =>
      'No se pudo descargar la actualización. Puedes abrir GitHub para descargarla manualmente.';

  @override
  String get settingsCheckUpdatesTitle => 'Buscar actualizaciones';

  @override
  String get settingsCheckUpdatesSubtitle =>
      'Comprueba si hay una nueva versión en GitHub';

  @override
  String get settingsUpToDateSnackbar =>
      'Ya tienes la última versión de Kesta.';

  @override
  String get settingsUpdateCheckError =>
      'No se pudo comprobar si hay actualizaciones. Revisa tu conexión.';
}
