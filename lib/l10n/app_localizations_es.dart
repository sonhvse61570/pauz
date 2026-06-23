// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Spanish Castilian (`es`).
class AppLocalizationsEs extends AppLocalizations {
  AppLocalizationsEs([String locale = 'es']) : super(locale);

  @override
  String get appTitle => 'Pauz';

  @override
  String get homeGreetingMorning => 'Buenos días';

  @override
  String get homeGreetingAfternoon => 'Buenas tardes';

  @override
  String get homeGreetingEvening => 'Buenas noches';

  @override
  String get homeFocusToday => 'Concentración de hoy';

  @override
  String get homeInterrupted => 'Interrumpido';

  @override
  String get homeRecent => 'Recientes';

  @override
  String get homeSeeAll => 'Ver todo';

  @override
  String get homeSnapshotNow => 'Capturar ahora';

  @override
  String get homeEmpty =>
      'Aún no hay capturas. Crea la primera antes de levantarte.';

  @override
  String get createTitle => 'Nueva captura';

  @override
  String get createSubtitle => 'Guarda tu contexto antes de levantarte.';

  @override
  String get createTask => '¿En qué estás trabajando?';

  @override
  String get createProgress => '¿Hasta dónde llegaste?';

  @override
  String get createNextStep => 'Siguiente paso';

  @override
  String get createSave => 'Guardar captura';

  @override
  String get createCancel => 'Cancelar';

  @override
  String get createSaveError => 'No se pudo guardar. Inténtalo de nuevo.';

  @override
  String get confirmTitle => 'Captura guardada';

  @override
  String get confirmSubtitle => 'Todo listo. Retoma justo cuando vuelvas.';

  @override
  String get confirmTask => 'Tarea';

  @override
  String get confirmGotTo => 'Llegaste a';

  @override
  String get confirmNextStep => 'Siguiente paso';

  @override
  String get confirmWidgetHint =>
      'Añade el widget de Pauz a tu pantalla de bloqueo para retomar de un vistazo.';

  @override
  String get confirmDone => 'Listo';

  @override
  String get resumeWhereLeftOff => 'Donde lo dejaste';

  @override
  String get resumeNextStep => 'Siguiente paso';

  @override
  String get resumeStart => 'Empezar a trabajar';

  @override
  String resumePausedAgo(Object time) {
    return 'En pausa $time';
  }

  @override
  String get resumeNotFound => 'Captura no encontrada';

  @override
  String get resumeBackHome => 'Volver al inicio';

  @override
  String get timelineTitle => 'Cronología';

  @override
  String get timelineToday => 'Hoy';

  @override
  String get timelineYesterday => 'Ayer';

  @override
  String get timelineAllTags => 'Todas';

  @override
  String get timelineEmpty => 'Aquí no hay nada todavía.';

  @override
  String get navHome => 'Inicio';

  @override
  String get navTimeline => 'Cronología';

  @override
  String get navStats => 'Estadísticas';

  @override
  String get navSettings => 'Ajustes';

  @override
  String get comingSoon => 'Próximamente';

  @override
  String get timeJustNow => 'ahora mismo';

  @override
  String timeMinutesAgo(int count) {
    return 'hace $count min';
  }

  @override
  String timeHoursAgo(int count) {
    return 'hace $count h';
  }

  @override
  String get cardNextPrefix => 'Siguiente · ';

  @override
  String get authContinueGoogle => 'Continuar con Google';

  @override
  String get authContinueApple => 'Continuar con Apple';

  @override
  String get authTagline => 'Pausa el caos.\nRetoma con claridad.';

  @override
  String get authError => 'No se pudo iniciar sesión. Inténtalo de nuevo.';

  @override
  String get settingsSignInToSync => 'Inicia sesión para sincronizar';

  @override
  String settingsSignedInAs(Object name) {
    return 'Sesión iniciada como $name';
  }

  @override
  String get settingsSyncOn => 'Sincronización activada';

  @override
  String get settingsSyncOff => 'Sincronización desactivada';

  @override
  String get settingsSignOut => 'Cerrar sesión';

  @override
  String get reminderTitle => '¿Te acaban de interrumpir?';

  @override
  String get reminderBody =>
      'Captura tu contexto antes de perder la concentración.';

  @override
  String get settingsReminders => 'Recordatorios';

  @override
  String get settingsRemindersSubtitle =>
      'Recuérdame capturar después de una interrupción.';

  @override
  String get settingsRemindersBlocked =>
      'Las notificaciones están bloqueadas en los ajustes del sistema.';

  @override
  String get statsPeriodToday => 'Hoy';

  @override
  String get statsPeriodWeek => 'Semana';

  @override
  String get statsPeriodAll => 'Todo';

  @override
  String get statsFocusTime => 'Tiempo de concentración';

  @override
  String get statsInterrupts => 'Interrupciones';

  @override
  String get statsAvgInterrupt => 'Interrupción media';

  @override
  String get statsByTag => 'Por etiqueta';

  @override
  String get statsEmpty => 'Aún no hay capturas en este periodo.';

  @override
  String get createLinks => 'Enlaces';

  @override
  String get createAddLink => 'Añadir enlace';

  @override
  String get linkLabelHint => 'Etiqueta (opcional)';

  @override
  String get linkUrlHint => 'URL';

  @override
  String get detailLinks => 'Enlaces';

  @override
  String get linkOpenError => 'No se pudo abrir este enlace.';

  @override
  String get projectsTitle => 'Proyectos';

  @override
  String get projectsManage => 'Gestionar proyectos';

  @override
  String get projectsNew => 'Nuevo proyecto';

  @override
  String get projectName => 'Nombre del proyecto';

  @override
  String get projectDelete => 'Eliminar';

  @override
  String get projectDeleteConfirm =>
      '¿Eliminar este proyecto? Sus capturas se conservarán, sin proyecto.';

  @override
  String get projectNone => 'Sin proyecto';

  @override
  String get snapshotProject => 'Proyecto';

  @override
  String get filterByProject => 'Filtrar por proyecto';

  @override
  String get onbSlide1Title => 'Pausa el caos.';

  @override
  String get onbSlide1Body =>
      'Cada interrupción te cuesta unos 23 minutos para volver a concentrarte. Pauz guarda tu lugar para que no lo pierdas.';

  @override
  String get onbSlide2Title => 'Captura en 30 segundos.';

  @override
  String get onbSlide2Body =>
      'Tres campos rápidos: qué estás haciendo, hasta dónde llegaste y el siguiente paso. Esa es tu captura.';

  @override
  String get onbSlide3Title => 'Retoma con claridad.';

  @override
  String get onbSlide3Body =>
      'Toca el widget de la pantalla de bloqueo y vuelve a concentrarte en menos de cinco segundos.';

  @override
  String get onbPermTitle => 'Mantén el rumbo';

  @override
  String get onbPermBody =>
      'Un recordatorio suave tras una interrupción te ayuda a volver. Enviamos como máximo dos al día, nunca spam.';

  @override
  String get onbEnableReminders => 'Activar recordatorios';

  @override
  String get onbMaybeLater => 'Quizás más tarde';

  @override
  String get onbNext => 'Siguiente';

  @override
  String get onbGetStarted => 'Empezar';

  @override
  String get onbSkip => 'Omitir';

  @override
  String get settingsLanguage => 'Idioma';

  @override
  String get languageTitle => 'Idioma';

  @override
  String get settingsTheme => 'Tema';

  @override
  String get themeTitle => 'Tema';

  @override
  String get themeSystem => 'Sistema';

  @override
  String get themeLight => 'Claro';

  @override
  String get themeDark => 'Oscuro';

  @override
  String get statsAiSummaryTitle => 'Resumen de hoy';

  @override
  String get onbConsentTitle => 'Ayuda a mejorar Pauz';

  @override
  String get onbConsentBody =>
      'Comparte estadísticas de uso anónimas para que podamos mejorar Pauz. Nunca recopilamos el contenido de tus capturas. Puedes cambiar esto en cualquier momento en Ajustes.';

  @override
  String get onbConsentAllow => 'Permitir analíticas';

  @override
  String get onbConsentDecline => 'No, gracias';

  @override
  String get settingsAnalytics => 'Compartir analíticas de uso';

  @override
  String get settingsAnalyticsSubtitle =>
      'Solo eventos anónimos — nunca el contenido de tus capturas.';

  @override
  String get settingsSectionPreferences => 'Preferencias';

  @override
  String get settingsSectionData => 'Datos';

  @override
  String get settingsSectionAccount => 'Cuenta';

  @override
  String get settingsExportData => 'Exportar mis datos';

  @override
  String get exportError =>
      'No se pudieron exportar tus datos. Inténtalo de nuevo.';

  @override
  String get settingsDeleteAccount => 'Eliminar cuenta';

  @override
  String get deleteTitle => 'Eliminar cuenta';

  @override
  String get deleteWarning =>
      'Esto elimina permanentemente tu cuenta, todas tus capturas y proyectos. Esta acción no se puede deshacer.';

  @override
  String get deleteConfirmWord => 'DELETE';

  @override
  String get deleteConfirmHint => 'Escribe DELETE para confirmar';

  @override
  String get deleteButton => 'Eliminar mi cuenta';

  @override
  String get deleteError =>
      'No se pudo eliminar tu cuenta. Inténtalo de nuevo.';

  @override
  String get searchHint => 'Buscar snapshots';

  @override
  String get createSaveEdit => 'Guardar cambios';

  @override
  String get editTitle => 'Editar snapshot';

  @override
  String get detailEdit => 'Editar';

  @override
  String get reminderResume => 'Reanudar';

  @override
  String get reminderCapture => 'Capturar';
}
