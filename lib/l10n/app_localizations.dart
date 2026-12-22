import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:material_ui/material_ui.dart' show GlobalMaterialLocalizations;
import 'package:intl/intl.dart' as intl;

import 'app_localizations_ay.dart';
import 'app_localizations_ca.dart';
import 'app_localizations_de.dart';
import 'app_localizations_el.dart';
import 'app_localizations_en.dart';
import 'app_localizations_es.dart';
import 'app_localizations_fr.dart';
import 'app_localizations_gl.dart';
import 'app_localizations_gn.dart';
import 'app_localizations_ht.dart';
import 'app_localizations_it.dart';
import 'app_localizations_nl.dart';
import 'app_localizations_pt.dart';
import 'app_localizations_qu.dart';
import 'app_localizations_ru.dart';
import 'app_localizations_uk.dart';
import 'app_localizations_yua.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'l10n/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale)
    : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations)!;
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegates.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
        delegate,
        ...GlobalMaterialLocalizations.delegates,
      ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[
    Locale('es'),
    Locale('ay'),
    Locale('ca'),
    Locale('de'),
    Locale('el'),
    Locale('en'),
    Locale('fr'),
    Locale('gl'),
    Locale('gn'),
    Locale('ht'),
    Locale('it'),
    Locale('nl'),
    Locale('pt'),
    Locale('qu'),
    Locale('ru'),
    Locale('uk'),
    Locale('yua'),
  ];

  /// No description provided for @navConnections.
  ///
  /// In es, this message translates to:
  /// **'Conexiones'**
  String get navConnections;

  /// No description provided for @navSettings.
  ///
  /// In es, this message translates to:
  /// **'Configuración'**
  String get navSettings;

  /// No description provided for @navSshIdentities.
  ///
  /// In es, this message translates to:
  /// **'Identidades SSH'**
  String get navSshIdentities;

  /// No description provided for @navTrustedServers.
  ///
  /// In es, this message translates to:
  /// **'Servidores de confianza'**
  String get navTrustedServers;

  /// No description provided for @navSshSessions.
  ///
  /// In es, this message translates to:
  /// **'Sesiones SSH'**
  String get navSshSessions;

  /// No description provided for @navFileBrowser.
  ///
  /// In es, this message translates to:
  /// **'Explorador'**
  String get navFileBrowser;

  /// No description provided for @navTransfers.
  ///
  /// In es, this message translates to:
  /// **'Transferencias'**
  String get navTransfers;

  /// No description provided for @navTerminal.
  ///
  /// In es, this message translates to:
  /// **'Terminal'**
  String get navTerminal;

  /// No description provided for @navRemoteEditor.
  ///
  /// In es, this message translates to:
  /// **'Editor remoto'**
  String get navRemoteEditor;

  /// No description provided for @navTunnels.
  ///
  /// In es, this message translates to:
  /// **'Túneles'**
  String get navTunnels;

  /// No description provided for @navSynchronization.
  ///
  /// In es, this message translates to:
  /// **'Sincronización'**
  String get navSynchronization;

  /// No description provided for @themeSystem.
  ///
  /// In es, this message translates to:
  /// **'Sistema'**
  String get themeSystem;

  /// No description provided for @themeLight.
  ///
  /// In es, this message translates to:
  /// **'Claro'**
  String get themeLight;

  /// No description provided for @themeDark.
  ///
  /// In es, this message translates to:
  /// **'Oscuro'**
  String get themeDark;

  /// No description provided for @connectionSearchProfiles.
  ///
  /// In es, this message translates to:
  /// **'Buscar perfiles'**
  String get connectionSearchProfiles;

  /// No description provided for @connectionAliasServerOrUser.
  ///
  /// In es, this message translates to:
  /// **'Alias, servidor o usuario'**
  String get connectionAliasServerOrUser;

  /// No description provided for @connectionNewProfile.
  ///
  /// In es, this message translates to:
  /// **'Nuevo perfil'**
  String get connectionNewProfile;

  /// No description provided for @navFiles.
  ///
  /// In es, this message translates to:
  /// **'Explorador local/remoto'**
  String get navFiles;

  /// No description provided for @navSshTunnels.
  ///
  /// In es, this message translates to:
  /// **'Túneles SSH'**
  String get navSshTunnels;

  /// No description provided for @connectionNoConnectionProfiles.
  ///
  /// In es, this message translates to:
  /// **'Sin perfiles de conexión'**
  String get connectionNoConnectionProfiles;

  /// No description provided for @commonEdit.
  ///
  /// In es, this message translates to:
  /// **'Editar'**
  String get commonEdit;

  /// No description provided for @commonDelete.
  ///
  /// In es, this message translates to:
  /// **'Eliminar'**
  String get commonDelete;

  /// No description provided for @connectionDeleteProfile.
  ///
  /// In es, this message translates to:
  /// **'Eliminar perfil'**
  String get connectionDeleteProfile;

  /// No description provided for @commonCancel.
  ///
  /// In es, this message translates to:
  /// **'Cancelar'**
  String get commonCancel;

  /// No description provided for @profilePassword.
  ///
  /// In es, this message translates to:
  /// **'Contraseña'**
  String get profilePassword;

  /// No description provided for @profileSshKey.
  ///
  /// In es, this message translates to:
  /// **'Clave SSH'**
  String get profileSshKey;

  /// No description provided for @profileInteractive.
  ///
  /// In es, this message translates to:
  /// **'Interactiva'**
  String get profileInteractive;

  /// No description provided for @profileEditProfile.
  ///
  /// In es, this message translates to:
  /// **'Editar perfil'**
  String get profileEditProfile;

  /// No description provided for @profileAlias.
  ///
  /// In es, this message translates to:
  /// **'Alias'**
  String get profileAlias;

  /// No description provided for @profileServerOrIp.
  ///
  /// In es, this message translates to:
  /// **'Servidor o IP'**
  String get profileServerOrIp;

  /// No description provided for @profilePort.
  ///
  /// In es, this message translates to:
  /// **'Puerto'**
  String get profilePort;

  /// No description provided for @profileUsername.
  ///
  /// In es, this message translates to:
  /// **'Usuario'**
  String get profileUsername;

  /// No description provided for @profileAuthentication.
  ///
  /// In es, this message translates to:
  /// **'Autenticación'**
  String get profileAuthentication;

  /// No description provided for @profileSshIdentity.
  ///
  /// In es, this message translates to:
  /// **'Identidad SSH'**
  String get profileSshIdentity;

  /// No description provided for @profileOptionalIfAlreadySaved.
  ///
  /// In es, this message translates to:
  /// **'Opcional al editar si ya existe'**
  String get profileOptionalIfAlreadySaved;

  /// No description provided for @profileRememberPassword.
  ///
  /// In es, this message translates to:
  /// **'Recordar contraseña'**
  String get profileRememberPassword;

  /// No description provided for @profileInitialRemoteDirectoryOptional.
  ///
  /// In es, this message translates to:
  /// **'Directorio remoto inicial (opcional)'**
  String get profileInitialRemoteDirectoryOptional;

  /// No description provided for @commonSave.
  ///
  /// In es, this message translates to:
  /// **'Guardar'**
  String get commonSave;

  /// No description provided for @commonSshSession.
  ///
  /// In es, this message translates to:
  /// **'Sesión SSH'**
  String get commonSshSession;

  /// No description provided for @editorRemotePath.
  ///
  /// In es, this message translates to:
  /// **'Ruta remota'**
  String get editorRemotePath;

  /// No description provided for @commonOpen.
  ///
  /// In es, this message translates to:
  /// **'Abrir'**
  String get commonOpen;

  /// No description provided for @editorBinary.
  ///
  /// In es, this message translates to:
  /// **'El archivo parece binario y no se puede editar.'**
  String get editorBinary;

  /// No description provided for @editorLoading.
  ///
  /// In es, this message translates to:
  /// **'Cargando...'**
  String get editorLoading;

  /// No description provided for @editorRemoteContent.
  ///
  /// In es, this message translates to:
  /// **'Contenido remoto'**
  String get editorRemoteContent;

  /// No description provided for @editorRemoteChanged.
  ///
  /// In es, this message translates to:
  /// **'El archivo remoto cambió desde la última lectura. Vuelva a abrirlo antes de guardar.'**
  String get editorRemoteChanged;

  /// No description provided for @editorFileSaved.
  ///
  /// In es, this message translates to:
  /// **'Archivo guardado.'**
  String get editorFileSaved;

  /// No description provided for @trustEmpty.
  ///
  /// In es, this message translates to:
  /// **'No hay registros de confianza.'**
  String get trustEmpty;

  /// No description provided for @trustRevoke.
  ///
  /// In es, this message translates to:
  /// **'Revocar'**
  String get trustRevoke;

  /// No description provided for @filesLocalAndRemoteFileBrowser.
  ///
  /// In es, this message translates to:
  /// **'Explorador local y remoto'**
  String get filesLocalAndRemoteFileBrowser;

  /// No description provided for @filesSshSessionForRemotePanel.
  ///
  /// In es, this message translates to:
  /// **'Sesión SSH para panel remoto'**
  String get filesSshSessionForRemotePanel;

  /// No description provided for @filesUploadSelection.
  ///
  /// In es, this message translates to:
  /// **'Subir seleccionados'**
  String get filesUploadSelection;

  /// No description provided for @filesDownloadSelection.
  ///
  /// In es, this message translates to:
  /// **'Descargar seleccionados'**
  String get filesDownloadSelection;

  /// No description provided for @filesViewQueue.
  ///
  /// In es, this message translates to:
  /// **'Ver cola'**
  String get filesViewQueue;

  /// No description provided for @filesSelectLocalFolder.
  ///
  /// In es, this message translates to:
  /// **'Seleccionar carpeta local'**
  String get filesSelectLocalFolder;

  /// No description provided for @commonLocal.
  ///
  /// In es, this message translates to:
  /// **'Local'**
  String get commonLocal;

  /// No description provided for @commonRemote.
  ///
  /// In es, this message translates to:
  /// **'Remoto'**
  String get commonRemote;

  /// No description provided for @filesSelectAConnectedSshSession.
  ///
  /// In es, this message translates to:
  /// **'Seleccione una sesión SSH conectada.'**
  String get filesSelectAConnectedSshSession;

  /// No description provided for @filesNewFolder.
  ///
  /// In es, this message translates to:
  /// **'Nueva carpeta'**
  String get filesNewFolder;

  /// No description provided for @commonName.
  ///
  /// In es, this message translates to:
  /// **'Nombre'**
  String get commonName;

  /// No description provided for @filesNewRemoteFolder.
  ///
  /// In es, this message translates to:
  /// **'Nueva carpeta remota'**
  String get filesNewRemoteFolder;

  /// No description provided for @filesRename.
  ///
  /// In es, this message translates to:
  /// **'Renombrar'**
  String get filesRename;

  /// No description provided for @filesNewName.
  ///
  /// In es, this message translates to:
  /// **'Nuevo nombre'**
  String get filesNewName;

  /// No description provided for @filesRenameRemotely.
  ///
  /// In es, this message translates to:
  /// **'Renombrar remoto'**
  String get filesRenameRemotely;

  /// No description provided for @filesMoveLocally.
  ///
  /// In es, this message translates to:
  /// **'Mover local'**
  String get filesMoveLocally;

  /// No description provided for @filesDestinationFolder.
  ///
  /// In es, this message translates to:
  /// **'Carpeta destino'**
  String get filesDestinationFolder;

  /// No description provided for @filesMoveRemotely.
  ///
  /// In es, this message translates to:
  /// **'Mover remoto'**
  String get filesMoveRemotely;

  /// No description provided for @filesRemoteDestinationFolder.
  ///
  /// In es, this message translates to:
  /// **'Carpeta destino remota'**
  String get filesRemoteDestinationFolder;

  /// No description provided for @filesDeleteLocally.
  ///
  /// In es, this message translates to:
  /// **'Eliminar local'**
  String get filesDeleteLocally;

  /// No description provided for @filesDeleteRemotely.
  ///
  /// In es, this message translates to:
  /// **'Eliminar remoto'**
  String get filesDeleteRemotely;

  /// No description provided for @filesLocalPermissions.
  ///
  /// In es, this message translates to:
  /// **'Permisos locales'**
  String get filesLocalPermissions;

  /// No description provided for @filesOctalModeEG644.
  ///
  /// In es, this message translates to:
  /// **'Modo octal (ej: 644)'**
  String get filesOctalModeEG644;

  /// No description provided for @filesInvalidMode.
  ///
  /// In es, this message translates to:
  /// **'Modo inválido'**
  String get filesInvalidMode;

  /// No description provided for @filesRemotePermissions.
  ///
  /// In es, this message translates to:
  /// **'Permisos remotos'**
  String get filesRemotePermissions;

  /// No description provided for @filesSaveBookmark.
  ///
  /// In es, this message translates to:
  /// **'Guardar marcador'**
  String get filesSaveBookmark;

  /// No description provided for @commonOk.
  ///
  /// In es, this message translates to:
  /// **'Aceptar'**
  String get commonOk;

  /// No description provided for @commonConfirm.
  ///
  /// In es, this message translates to:
  /// **'Confirmar'**
  String get commonConfirm;

  /// No description provided for @filesUploadsQueued.
  ///
  /// In es, this message translates to:
  /// **'Transferencias encoladas para subir.'**
  String get filesUploadsQueued;

  /// No description provided for @filesDownloadsQueued.
  ///
  /// In es, this message translates to:
  /// **'Transferencias encoladas para descargar.'**
  String get filesDownloadsQueued;

  /// No description provided for @filesBack.
  ///
  /// In es, this message translates to:
  /// **'Atrás'**
  String get filesBack;

  /// No description provided for @filesForward.
  ///
  /// In es, this message translates to:
  /// **'Adelante'**
  String get filesForward;

  /// No description provided for @filesParentFolder.
  ///
  /// In es, this message translates to:
  /// **'Subir'**
  String get filesParentFolder;

  /// No description provided for @filesRefresh.
  ///
  /// In es, this message translates to:
  /// **'Actualizar'**
  String get filesRefresh;

  /// No description provided for @filesNoDirectory.
  ///
  /// In es, this message translates to:
  /// **'Sin directorio'**
  String get filesNoDirectory;

  /// No description provided for @filesFilterByName.
  ///
  /// In es, this message translates to:
  /// **'Filtrar por nombre'**
  String get filesFilterByName;

  /// No description provided for @filesSize.
  ///
  /// In es, this message translates to:
  /// **'Tamaño'**
  String get filesSize;

  /// No description provided for @filesDate.
  ///
  /// In es, this message translates to:
  /// **'Fecha'**
  String get filesDate;

  /// No description provided for @filesType.
  ///
  /// In es, this message translates to:
  /// **'Tipo'**
  String get filesType;

  /// No description provided for @filesReverseOrder.
  ///
  /// In es, this message translates to:
  /// **'Invertir orden'**
  String get filesReverseOrder;

  /// No description provided for @filesShowHiddenFiles.
  ///
  /// In es, this message translates to:
  /// **'Mostrar ocultos'**
  String get filesShowHiddenFiles;

  /// No description provided for @filesBookmarkPath.
  ///
  /// In es, this message translates to:
  /// **'Marcar ruta'**
  String get filesBookmarkPath;

  /// No description provided for @filesMove.
  ///
  /// In es, this message translates to:
  /// **'Mover'**
  String get filesMove;

  /// No description provided for @filesPermissions.
  ///
  /// In es, this message translates to:
  /// **'Permisos'**
  String get filesPermissions;

  /// No description provided for @filesNoItems.
  ///
  /// In es, this message translates to:
  /// **'Sin elementos'**
  String get filesNoItems;

  /// No description provided for @securityPassword.
  ///
  /// In es, this message translates to:
  /// **'Contraseña SSH'**
  String get securityPassword;

  /// No description provided for @securityKeyPassphrase.
  ///
  /// In es, this message translates to:
  /// **'Frase de contraseña de clave'**
  String get securityKeyPassphrase;

  /// No description provided for @securityPassphrase.
  ///
  /// In es, this message translates to:
  /// **'Frase de contraseña'**
  String get securityPassphrase;

  /// No description provided for @securityContinue.
  ///
  /// In es, this message translates to:
  /// **'Continuar'**
  String get securityContinue;

  /// No description provided for @securityUnknownServer.
  ///
  /// In es, this message translates to:
  /// **'Servidor desconocido'**
  String get securityUnknownServer;

  /// No description provided for @securityServerKeyChanged.
  ///
  /// In es, this message translates to:
  /// **'Clave del servidor modificada'**
  String get securityServerKeyChanged;

  /// No description provided for @securityRevokedKey.
  ///
  /// In es, this message translates to:
  /// **'Clave revocada'**
  String get securityRevokedKey;

  /// No description provided for @securityRevokedDestination.
  ///
  /// In es, this message translates to:
  /// **'La clave del servidor fue revocada previamente para este destino.'**
  String get securityRevokedDestination;

  /// No description provided for @securityTrustAndConnect.
  ///
  /// In es, this message translates to:
  /// **'Confiar y conectar'**
  String get securityTrustAndConnect;

  /// No description provided for @editorDiscardConfirm.
  ///
  /// In es, this message translates to:
  /// **'¿Descartar los cambios sin guardar?'**
  String get editorDiscardConfirm;

  /// No description provided for @securityInteractiveAuthentication.
  ///
  /// In es, this message translates to:
  /// **'Autenticación interactiva'**
  String get securityInteractiveAuthentication;

  /// No description provided for @commonSend.
  ///
  /// In es, this message translates to:
  /// **'Enviar'**
  String get commonSend;

  /// No description provided for @sessionEditor.
  ///
  /// In es, this message translates to:
  /// **'Editor'**
  String get sessionEditor;

  /// No description provided for @sessionActiveAndRecentSessions.
  ///
  /// In es, this message translates to:
  /// **'Sesiones activas y recientes'**
  String get sessionActiveAndRecentSessions;

  /// No description provided for @sessionNoSessionsRecorded.
  ///
  /// In es, this message translates to:
  /// **'No hay sesiones registradas.'**
  String get sessionNoSessionsRecorded;

  /// No description provided for @sessionDisconnect.
  ///
  /// In es, this message translates to:
  /// **'Desconectar'**
  String get sessionDisconnect;

  /// No description provided for @sessionReconnect.
  ///
  /// In es, this message translates to:
  /// **'Reconectar'**
  String get sessionReconnect;

  /// No description provided for @sessionAvailableProfiles.
  ///
  /// In es, this message translates to:
  /// **'Perfiles disponibles'**
  String get sessionAvailableProfiles;

  /// No description provided for @sessionNoConnectionProfilesAvailable.
  ///
  /// In es, this message translates to:
  /// **'No hay perfiles de conexión.'**
  String get sessionNoConnectionProfilesAvailable;

  /// No description provided for @sessionConnect.
  ///
  /// In es, this message translates to:
  /// **'Conectar'**
  String get sessionConnect;

  /// No description provided for @sessionDisconnected.
  ///
  /// In es, this message translates to:
  /// **'Desconectada'**
  String get sessionDisconnected;

  /// No description provided for @sessionConnecting.
  ///
  /// In es, this message translates to:
  /// **'Conectando'**
  String get sessionConnecting;

  /// No description provided for @sessionVerifyingIdentity.
  ///
  /// In es, this message translates to:
  /// **'Verificando identidad'**
  String get sessionVerifyingIdentity;

  /// No description provided for @sessionAuthenticating.
  ///
  /// In es, this message translates to:
  /// **'Autenticando'**
  String get sessionAuthenticating;

  /// No description provided for @sessionConnected.
  ///
  /// In es, this message translates to:
  /// **'Conectada'**
  String get sessionConnected;

  /// No description provided for @sessionReconnecting.
  ///
  /// In es, this message translates to:
  /// **'Reconectando'**
  String get sessionReconnecting;

  /// No description provided for @sessionClosing.
  ///
  /// In es, this message translates to:
  /// **'Cerrando'**
  String get sessionClosing;

  /// No description provided for @commonError.
  ///
  /// In es, this message translates to:
  /// **'Error'**
  String get commonError;

  /// No description provided for @settingsAppearance.
  ///
  /// In es, this message translates to:
  /// **'Apariencia'**
  String get settingsAppearance;

  /// No description provided for @settingsLanguage.
  ///
  /// In es, this message translates to:
  /// **'Idioma'**
  String get settingsLanguage;

  /// No description provided for @settingsTransferSettings.
  ///
  /// In es, this message translates to:
  /// **'Configuración de transferencias'**
  String get settingsTransferSettings;

  /// No description provided for @settingsConcurrencyPerServer.
  ///
  /// In es, this message translates to:
  /// **'Concurrencia por servidor'**
  String get settingsConcurrencyPerServer;

  /// No description provided for @settingsGlobalConcurrency.
  ///
  /// In es, this message translates to:
  /// **'Concurrencia global'**
  String get settingsGlobalConcurrency;

  /// No description provided for @settingsSecureStorageAvailable.
  ///
  /// In es, this message translates to:
  /// **'Almacenamiento seguro disponible.'**
  String get settingsSecureStorageAvailable;

  /// No description provided for @settingsStoreLocked.
  ///
  /// In es, this message translates to:
  /// **'Almacenamiento seguro bloqueado: podrá conectar sin recordar credenciales.'**
  String get settingsStoreLocked;

  /// No description provided for @settingsStoreUnavailable.
  ///
  /// In es, this message translates to:
  /// **'Almacenamiento seguro no disponible: no se persistirán credenciales.'**
  String get settingsStoreUnavailable;

  /// No description provided for @settingsCheckingStore.
  ///
  /// In es, this message translates to:
  /// **'Comprobando disponibilidad del almacenamiento seguro…'**
  String get settingsCheckingStore;

  /// No description provided for @keysImportPrivateKey.
  ///
  /// In es, this message translates to:
  /// **'Importar clave privada'**
  String get keysImportPrivateKey;

  /// No description provided for @keysNoSshIdentitiesRegistered.
  ///
  /// In es, this message translates to:
  /// **'No hay identidades SSH registradas.'**
  String get keysNoSshIdentitiesRegistered;

  /// No description provided for @keysSelectPrivateSshKey.
  ///
  /// In es, this message translates to:
  /// **'Seleccionar clave privada SSH'**
  String get keysSelectPrivateSshKey;

  /// No description provided for @keysRenameIdentity.
  ///
  /// In es, this message translates to:
  /// **'Renombrar identidad'**
  String get keysRenameIdentity;

  /// No description provided for @keysDeleteIdentity.
  ///
  /// In es, this message translates to:
  /// **'Eliminar identidad'**
  String get keysDeleteIdentity;

  /// No description provided for @keysImportSshIdentity.
  ///
  /// In es, this message translates to:
  /// **'Importar identidad SSH'**
  String get keysImportSshIdentity;

  /// No description provided for @keysIdentityName.
  ///
  /// In es, this message translates to:
  /// **'Nombre de la identidad'**
  String get keysIdentityName;

  /// No description provided for @keysPassphraseIfApplicable.
  ///
  /// In es, this message translates to:
  /// **'Frase de contraseña (si aplica)'**
  String get keysPassphraseIfApplicable;

  /// No description provided for @keysRememberPassphrase.
  ///
  /// In es, this message translates to:
  /// **'Recordar frase de contraseña'**
  String get keysRememberPassphrase;

  /// No description provided for @keysImport.
  ///
  /// In es, this message translates to:
  /// **'Importar'**
  String get keysImport;

  /// No description provided for @syncCompare.
  ///
  /// In es, this message translates to:
  /// **'Comparar'**
  String get syncCompare;

  /// No description provided for @syncExecutePlan.
  ///
  /// In es, this message translates to:
  /// **'Ejecutar plan'**
  String get syncExecutePlan;

  /// No description provided for @syncDirection.
  ///
  /// In es, this message translates to:
  /// **'Dirección'**
  String get syncDirection;

  /// No description provided for @syncLocalRemote.
  ///
  /// In es, this message translates to:
  /// **'Local → Remoto'**
  String get syncLocalRemote;

  /// No description provided for @syncRemoteLocal.
  ///
  /// In es, this message translates to:
  /// **'Remoto → Local'**
  String get syncRemoteLocal;

  /// No description provided for @syncLocalDirectory.
  ///
  /// In es, this message translates to:
  /// **'Directorio local'**
  String get syncLocalDirectory;

  /// No description provided for @syncRemoteDirectory.
  ///
  /// In es, this message translates to:
  /// **'Directorio remoto'**
  String get syncRemoteDirectory;

  /// No description provided for @syncIncludePatternsCommaSeparated.
  ///
  /// In es, this message translates to:
  /// **'Inclusiones (coma)'**
  String get syncIncludePatternsCommaSeparated;

  /// No description provided for @syncExcludePatternsCommaSeparated.
  ///
  /// In es, this message translates to:
  /// **'Exclusiones (coma)'**
  String get syncExcludePatternsCommaSeparated;

  /// No description provided for @syncIncludeSubdirectories.
  ///
  /// In es, this message translates to:
  /// **'Incluir subdirectorios'**
  String get syncIncludeSubdirectories;

  /// No description provided for @syncIncludeHiddenFiles.
  ///
  /// In es, this message translates to:
  /// **'Incluir ocultos'**
  String get syncIncludeHiddenFiles;

  /// No description provided for @syncRunAComparisonToPreview.
  ///
  /// In es, this message translates to:
  /// **'Ejecute una comparación para generar vista previa.'**
  String get syncRunAComparisonToPreview;

  /// No description provided for @syncSelectAnActiveSshSession.
  ///
  /// In es, this message translates to:
  /// **'Seleccione una sesión SSH activa.'**
  String get syncSelectAnActiveSshSession;

  /// No description provided for @syncBothDirectoriesRequired.
  ///
  /// In es, this message translates to:
  /// **'Debe indicar directorio local y remoto.'**
  String get syncBothDirectoriesRequired;

  /// No description provided for @syncQueuedNotice.
  ///
  /// In es, this message translates to:
  /// **'Sincronización encolada. Revise Transferencias para el progreso.'**
  String get syncQueuedNotice;

  /// No description provided for @terminalSshTerminal.
  ///
  /// In es, this message translates to:
  /// **'Terminal SSH'**
  String get terminalSshTerminal;

  /// No description provided for @terminalClose.
  ///
  /// In es, this message translates to:
  /// **'Cerrar'**
  String get terminalClose;

  /// No description provided for @terminalInput.
  ///
  /// In es, this message translates to:
  /// **'Entrada'**
  String get terminalInput;

  /// No description provided for @terminalPasteConfirm.
  ///
  /// In es, this message translates to:
  /// **'¿Enviar varias líneas a la terminal?'**
  String get terminalPasteConfirm;

  /// No description provided for @transferNoTransfersRecorded.
  ///
  /// In es, this message translates to:
  /// **'No hay transferencias registradas.'**
  String get transferNoTransfersRecorded;

  /// No description provided for @transferRetry.
  ///
  /// In es, this message translates to:
  /// **'Reintentar'**
  String get transferRetry;

  /// No description provided for @tunnelActiveSshSession.
  ///
  /// In es, this message translates to:
  /// **'Sesión SSH activa'**
  String get tunnelActiveSshSession;

  /// No description provided for @tunnelNewTunnel.
  ///
  /// In es, this message translates to:
  /// **'Nuevo túnel'**
  String get tunnelNewTunnel;

  /// No description provided for @tunnelNoTunnelConfigurations.
  ///
  /// In es, this message translates to:
  /// **'No hay configuraciones de túneles.'**
  String get tunnelNoTunnelConfigurations;

  /// No description provided for @tunnelStop.
  ///
  /// In es, this message translates to:
  /// **'Detener'**
  String get tunnelStop;

  /// No description provided for @tunnelStart.
  ///
  /// In es, this message translates to:
  /// **'Iniciar'**
  String get tunnelStart;

  /// No description provided for @tunnelSelectAConnectedSession.
  ///
  /// In es, this message translates to:
  /// **'Seleccione una sesión conectada.'**
  String get tunnelSelectAConnectedSession;

  /// No description provided for @tunnelStarted.
  ///
  /// In es, this message translates to:
  /// **'Túnel iniciado.'**
  String get tunnelStarted;

  /// No description provided for @tunnelStopped.
  ///
  /// In es, this message translates to:
  /// **'Túnel detenido.'**
  String get tunnelStopped;

  /// No description provided for @tunnelDynamic.
  ///
  /// In es, this message translates to:
  /// **'Dinámico'**
  String get tunnelDynamic;

  /// No description provided for @tunnelDynamicDestination.
  ///
  /// In es, this message translates to:
  /// **'SOCKS5 dinámico'**
  String get tunnelDynamicDestination;

  /// No description provided for @tunnelEditTunnel.
  ///
  /// In es, this message translates to:
  /// **'Editar túnel'**
  String get tunnelEditTunnel;

  /// No description provided for @tunnelLinkedProfile.
  ///
  /// In es, this message translates to:
  /// **'Perfil asociado'**
  String get tunnelLinkedProfile;

  /// No description provided for @tunnelTunnelType.
  ///
  /// In es, this message translates to:
  /// **'Tipo de túnel'**
  String get tunnelTunnelType;

  /// No description provided for @tunnelDynamicOption.
  ///
  /// In es, this message translates to:
  /// **'Dinámico (SOCKS5)'**
  String get tunnelDynamicOption;

  /// No description provided for @tunnelListeningAddress.
  ///
  /// In es, this message translates to:
  /// **'Dirección de escucha'**
  String get tunnelListeningAddress;

  /// No description provided for @tunnelDestinationAddress.
  ///
  /// In es, this message translates to:
  /// **'Dirección de destino'**
  String get tunnelDestinationAddress;

  /// No description provided for @tunnelDestinationPort.
  ///
  /// In es, this message translates to:
  /// **'Puerto destino'**
  String get tunnelDestinationPort;

  /// No description provided for @tunnelAllowExposureOutsideTheLoopback.
  ///
  /// In es, this message translates to:
  /// **'Permitir exposición fuera de loopback'**
  String get tunnelAllowExposureOutsideTheLoopback;

  /// No description provided for @tunnelFillInTheRequiredFields.
  ///
  /// In es, this message translates to:
  /// **'Complete los campos obligatorios.'**
  String get tunnelFillInTheRequiredFields;

  /// No description provided for @tunnelDestinationAndPortRequired.
  ///
  /// In es, this message translates to:
  /// **'Indique destino y puerto de destino.'**
  String get tunnelDestinationAndPortRequired;

  /// No description provided for @settingsSystemLanguage.
  ///
  /// In es, this message translates to:
  /// **'Idioma del sistema'**
  String get settingsSystemLanguage;

  /// No description provided for @settingsSearchLanguages.
  ///
  /// In es, this message translates to:
  /// **'Buscar idioma'**
  String get settingsSearchLanguages;

  /// No description provided for @securityTrusted.
  ///
  /// In es, this message translates to:
  /// **'Confiable'**
  String get securityTrusted;

  /// No description provided for @securityRevoked.
  ///
  /// In es, this message translates to:
  /// **'Revocado'**
  String get securityRevoked;

  /// No description provided for @securityDestination.
  ///
  /// In es, this message translates to:
  /// **'Destino'**
  String get securityDestination;

  /// No description provided for @securityAlgorithm.
  ///
  /// In es, this message translates to:
  /// **'Algoritmo'**
  String get securityAlgorithm;

  /// No description provided for @securityFingerprint.
  ///
  /// In es, this message translates to:
  /// **'Huella digital'**
  String get securityFingerprint;

  /// No description provided for @securityPreviousFingerprint.
  ///
  /// In es, this message translates to:
  /// **'Huella anterior'**
  String get securityPreviousFingerprint;

  /// No description provided for @securityNewFingerprint.
  ///
  /// In es, this message translates to:
  /// **'Huella nueva'**
  String get securityNewFingerprint;

  /// No description provided for @securityUnavailable.
  ///
  /// In es, this message translates to:
  /// **'No disponible'**
  String get securityUnavailable;

  /// No description provided for @securityVerifyFingerprint.
  ///
  /// In es, this message translates to:
  /// **'Verifique la huella por un canal independiente antes de confiar.'**
  String get securityVerifyFingerprint;

  /// No description provided for @securityConfirmRotation.
  ///
  /// In es, this message translates to:
  /// **'Solo continúe si confirmó una rotación legítima.'**
  String get securityConfirmRotation;

  /// No description provided for @profileKeepIdentities.
  ///
  /// In es, this message translates to:
  /// **'Esta acción no elimina identidades compartidas.'**
  String get profileKeepIdentities;

  /// No description provided for @syncSource.
  ///
  /// In es, this message translates to:
  /// **'Origen'**
  String get syncSource;

  /// No description provided for @syncCompared.
  ///
  /// In es, this message translates to:
  /// **'Comparados'**
  String get syncCompared;

  /// No description provided for @syncQueued.
  ///
  /// In es, this message translates to:
  /// **'Encolados'**
  String get syncQueued;

  /// No description provided for @syncDirectories.
  ///
  /// In es, this message translates to:
  /// **'Directorios'**
  String get syncDirectories;

  /// No description provided for @syncConflicts.
  ///
  /// In es, this message translates to:
  /// **'Conflictos'**
  String get syncConflicts;

  /// No description provided for @syncErrors.
  ///
  /// In es, this message translates to:
  /// **'Errores'**
  String get syncErrors;

  /// No description provided for @transferUpload.
  ///
  /// In es, this message translates to:
  /// **'Subida'**
  String get transferUpload;

  /// No description provided for @transferDownload.
  ///
  /// In es, this message translates to:
  /// **'Descarga'**
  String get transferDownload;

  /// No description provided for @transferBatch.
  ///
  /// In es, this message translates to:
  /// **'Lote'**
  String get transferBatch;

  /// No description provided for @commonYes.
  ///
  /// In es, this message translates to:
  /// **'Sí'**
  String get commonYes;

  /// No description provided for @commonNo.
  ///
  /// In es, this message translates to:
  /// **'No'**
  String get commonNo;

  /// No description provided for @tunnelJumpHost.
  ///
  /// In es, this message translates to:
  /// **'Servidor de salto'**
  String get tunnelJumpHost;

  /// No description provided for @commonPending.
  ///
  /// In es, this message translates to:
  /// **'Pendiente'**
  String get commonPending;

  /// No description provided for @tunnelListeningOn.
  ///
  /// In es, this message translates to:
  /// **'Escucha'**
  String get tunnelListeningOn;

  /// No description provided for @tunnelStoppedState.
  ///
  /// In es, this message translates to:
  /// **'Detenido'**
  String get tunnelStoppedState;

  /// No description provided for @tunnelStarting.
  ///
  /// In es, this message translates to:
  /// **'Iniciando'**
  String get tunnelStarting;

  /// No description provided for @tunnelActiveState.
  ///
  /// In es, this message translates to:
  /// **'Activo'**
  String get tunnelActiveState;

  /// No description provided for @tunnelStopping.
  ///
  /// In es, this message translates to:
  /// **'Deteniendo'**
  String get tunnelStopping;

  /// No description provided for @tunnelInterrupted.
  ///
  /// In es, this message translates to:
  /// **'Interrumpido'**
  String get tunnelInterrupted;

  /// No description provided for @commonFailed.
  ///
  /// In es, this message translates to:
  /// **'Fallido'**
  String get commonFailed;

  /// No description provided for @transferPreparing.
  ///
  /// In es, this message translates to:
  /// **'Preparando'**
  String get transferPreparing;

  /// No description provided for @transferInProgress.
  ///
  /// In es, this message translates to:
  /// **'En curso'**
  String get transferInProgress;

  /// No description provided for @transferPaused.
  ///
  /// In es, this message translates to:
  /// **'En pausa'**
  String get transferPaused;

  /// No description provided for @transferNeedsAttention.
  ///
  /// In es, this message translates to:
  /// **'Requiere atención'**
  String get transferNeedsAttention;

  /// No description provided for @transferCancelling.
  ///
  /// In es, this message translates to:
  /// **'Cancelando'**
  String get transferCancelling;

  /// No description provided for @transferCompleted.
  ///
  /// In es, this message translates to:
  /// **'Completada'**
  String get transferCompleted;

  /// No description provided for @transferSkipped.
  ///
  /// In es, this message translates to:
  /// **'Omitida'**
  String get transferSkipped;

  /// No description provided for @transferCancelled.
  ///
  /// In es, this message translates to:
  /// **'Cancelada'**
  String get transferCancelled;

  /// No description provided for @filesFile.
  ///
  /// In es, this message translates to:
  /// **'Archivo'**
  String get filesFile;

  /// No description provided for @filesDirectory.
  ///
  /// In es, this message translates to:
  /// **'Directorio'**
  String get filesDirectory;

  /// No description provided for @filesSymbolicLink.
  ///
  /// In es, this message translates to:
  /// **'Enlace simbólico'**
  String get filesSymbolicLink;

  /// No description provided for @filesOther.
  ///
  /// In es, this message translates to:
  /// **'Otro'**
  String get filesOther;

  /// No description provided for @syncCreateDirectory.
  ///
  /// In es, this message translates to:
  /// **'Crear directorio'**
  String get syncCreateDirectory;

  /// No description provided for @syncCopyFile.
  ///
  /// In es, this message translates to:
  /// **'Copiar archivo'**
  String get syncCopyFile;

  /// No description provided for @syncUpdateFile.
  ///
  /// In es, this message translates to:
  /// **'Actualizar archivo'**
  String get syncUpdateFile;

  /// No description provided for @syncKeep.
  ///
  /// In es, this message translates to:
  /// **'Conservar'**
  String get syncKeep;

  /// No description provided for @syncExclude.
  ///
  /// In es, this message translates to:
  /// **'Excluir'**
  String get syncExclude;

  /// No description provided for @syncConflict.
  ///
  /// In es, this message translates to:
  /// **'Conflicto'**
  String get syncConflict;

  /// No description provided for @syncUnsupported.
  ///
  /// In es, this message translates to:
  /// **'No compatible'**
  String get syncUnsupported;

  /// No description provided for @errorOperation.
  ///
  /// In es, this message translates to:
  /// **'Operación fallida'**
  String get errorOperation;

  /// No description provided for @errorSave.
  ///
  /// In es, this message translates to:
  /// **'No se pudo guardar'**
  String get errorSave;

  /// No description provided for @errorOpenFile.
  ///
  /// In es, this message translates to:
  /// **'No se pudo abrir el archivo'**
  String get errorOpenFile;

  /// No description provided for @errorConnect.
  ///
  /// In es, this message translates to:
  /// **'No se pudo conectar'**
  String get errorConnect;

  /// No description provided for @errorReconnect.
  ///
  /// In es, this message translates to:
  /// **'No se pudo reconectar'**
  String get errorReconnect;

  /// No description provided for @errorImport.
  ///
  /// In es, this message translates to:
  /// **'No se pudo importar'**
  String get errorImport;

  /// No description provided for @errorTerminal.
  ///
  /// In es, this message translates to:
  /// **'No se pudo abrir la terminal'**
  String get errorTerminal;

  /// No description provided for @errorCompare.
  ///
  /// In es, this message translates to:
  /// **'No se pudo comparar'**
  String get errorCompare;

  /// No description provided for @errorExecute.
  ///
  /// In es, this message translates to:
  /// **'No se pudo ejecutar el plan'**
  String get errorExecute;

  /// No description provided for @errorLoad.
  ///
  /// In es, this message translates to:
  /// **'No se pudieron cargar los datos'**
  String get errorLoad;

  /// No description provided for @errorProfile.
  ///
  /// In es, this message translates to:
  /// **'No se pudo guardar el perfil'**
  String get errorProfile;

  /// No description provided for @errorTransfer.
  ///
  /// In es, this message translates to:
  /// **'Error de transferencia'**
  String get errorTransfer;

  /// No description provided for @errorTunnel.
  ///
  /// In es, this message translates to:
  /// **'Error de túnel'**
  String get errorTunnel;

  /// No description provided for @errorAuthentication.
  ///
  /// In es, this message translates to:
  /// **'Error de autenticación'**
  String get errorAuthentication;

  /// No description provided for @errorPermissionDenied.
  ///
  /// In es, this message translates to:
  /// **'Permiso denegado'**
  String get errorPermissionDenied;

  /// Seleccionados según el número de elementos.
  ///
  /// In es, this message translates to:
  /// **'{count, plural, one{{count} elemento seleccionado} other{{count} elementos seleccionados} =0{Ningún elemento seleccionado}}'**
  String selectedItems(int count);

  /// Eliminar elementos seleccionados según el número de elementos.
  ///
  /// In es, this message translates to:
  /// **'{count, plural, one{¿Eliminar {count} elemento seleccionado?} other{¿Eliminar {count} elementos seleccionados?}}'**
  String confirmDeletion(int count);

  /// Transferencias pendientes según el número de elementos.
  ///
  /// In es, this message translates to:
  /// **'{count, plural, one{{count} transferencia pendiente} other{{count} transferencias pendientes}}'**
  String pendingTransfers(int count);

  /// Sesiones activas según el número de elementos.
  ///
  /// In es, this message translates to:
  /// **'{count, plural, one{{count} sesión activa} other{{count} sesiones activas}}'**
  String activeSessions(int count);

  /// Elementos eliminados según el número de elementos.
  ///
  /// In es, this message translates to:
  /// **'{count, plural, one{{count} elemento eliminado} other{{count} elementos eliminados}}'**
  String deletedItems(int count);

  /// No description provided for @keysIncorrectPassphrase.
  ///
  /// In es, this message translates to:
  /// **'La frase de contraseña es incorrecta.'**
  String get keysIncorrectPassphrase;

  /// No description provided for @keysInvalidPrivateKeyFormat.
  ///
  /// In es, this message translates to:
  /// **'Formato de clave privada inválido.'**
  String get keysInvalidPrivateKeyFormat;

  /// No description provided for @keysIdentityNameRequired.
  ///
  /// In es, this message translates to:
  /// **'El nombre de la identidad es obligatorio.'**
  String get keysIdentityNameRequired;

  /// No description provided for @keysParseFailed.
  ///
  /// In es, this message translates to:
  /// **'No se pudo interpretar la clave privada.'**
  String get keysParseFailed;

  /// No description provided for @keysDuplicateFingerprint.
  ///
  /// In es, this message translates to:
  /// **'Ya existe una identidad con la misma huella digital.'**
  String get keysDuplicateFingerprint;

  /// No description provided for @keysStorageUnavailable.
  ///
  /// In es, this message translates to:
  /// **'El almacenamiento seguro no está disponible para importar la clave privada.'**
  String get keysStorageUnavailable;

  /// No description provided for @keysIdentityInUse.
  ///
  /// In es, this message translates to:
  /// **'La identidad está vinculada a un perfil. Desvincúlela antes de eliminar.'**
  String get keysIdentityInUse;

  /// No description provided for @syncSshSessionUnavailableForSynchronization.
  ///
  /// In es, this message translates to:
  /// **'La sesión SSH no está disponible para sincronizar.'**
  String get syncSshSessionUnavailableForSynchronization;

  /// No description provided for @syncOnlyPresentAtDestinationKept.
  ///
  /// In es, this message translates to:
  /// **'Existe solo en destino y se conserva por defecto.'**
  String get syncOnlyPresentAtDestinationKept;

  /// No description provided for @syncNewSourceDirectory.
  ///
  /// In es, this message translates to:
  /// **'Directorio nuevo en origen.'**
  String get syncNewSourceDirectory;

  /// No description provided for @syncNewSourceFile.
  ///
  /// In es, this message translates to:
  /// **'Archivo nuevo en origen.'**
  String get syncNewSourceFile;

  /// No description provided for @syncUnsupportedTypeForSynchronization.
  ///
  /// In es, this message translates to:
  /// **'Tipo no soportado para sincronizar.'**
  String get syncUnsupportedTypeForSynchronization;

  /// No description provided for @syncCouldNotClassifyTheItem.
  ///
  /// In es, this message translates to:
  /// **'No se pudo clasificar el elemento.'**
  String get syncCouldNotClassifyTheItem;

  /// No description provided for @syncSourceAndDestinationTypesDiffer.
  ///
  /// In es, this message translates to:
  /// **'El tipo difiere entre origen y destino.'**
  String get syncSourceAndDestinationTypesDiffer;

  /// No description provided for @syncDirectoryAlreadyExists.
  ///
  /// In es, this message translates to:
  /// **'Directorio ya existente.'**
  String get syncDirectoryAlreadyExists;

  /// No description provided for @syncUnsupportedTypeForComparison.
  ///
  /// In es, this message translates to:
  /// **'Tipo no soportado para comparar.'**
  String get syncUnsupportedTypeForComparison;

  /// No description provided for @syncAvailableAttributesMatch.
  ///
  /// In es, this message translates to:
  /// **'Mismos atributos disponibles.'**
  String get syncAvailableAttributesMatch;

  /// No description provided for @syncDifferentSize.
  ///
  /// In es, this message translates to:
  /// **'Tamaño diferente.'**
  String get syncDifferentSize;

  /// No description provided for @syncInsufficientEvidence.
  ///
  /// In es, this message translates to:
  /// **'Evidencia insuficiente: tamaño igual pero fecha distinta o incompleta.'**
  String get syncInsufficientEvidence;

  /// No description provided for @tunnelConfigurationMissing.
  ///
  /// In es, this message translates to:
  /// **'La configuración del túnel no existe.'**
  String get tunnelConfigurationMissing;

  /// No description provided for @tunnelSelectedSshSessionIsDisconnected.
  ///
  /// In es, this message translates to:
  /// **'La sesión SSH seleccionada no está conectada.'**
  String get tunnelSelectedSshSessionIsDisconnected;

  /// No description provided for @tunnelProfileMismatch.
  ///
  /// In es, this message translates to:
  /// **'La sesión seleccionada no corresponde al perfil de la configuración.'**
  String get tunnelProfileMismatch;

  /// No description provided for @tunnelAlreadyActive.
  ///
  /// In es, this message translates to:
  /// **'Este túnel ya está activo.'**
  String get tunnelAlreadyActive;

  /// No description provided for @tunnelInterruptedByDisconnect.
  ///
  /// In es, this message translates to:
  /// **'El túnel se interrumpió por cierre de conexión.'**
  String get tunnelInterruptedByDisconnect;

  /// No description provided for @tunnelAssociatedSshSessionClosed.
  ///
  /// In es, this message translates to:
  /// **'La sesión SSH asociada se cerró.'**
  String get tunnelAssociatedSshSessionClosed;

  /// No description provided for @tunnelNameRequired.
  ///
  /// In es, this message translates to:
  /// **'El nombre del túnel es obligatorio.'**
  String get tunnelNameRequired;

  /// No description provided for @tunnelListenPortRange.
  ///
  /// In es, this message translates to:
  /// **'El puerto de escucha debe estar entre 1 y 65535.'**
  String get tunnelListenPortRange;

  /// No description provided for @tunnelInvalidListeningAddress.
  ///
  /// In es, this message translates to:
  /// **'La dirección de escucha no es válida.'**
  String get tunnelInvalidListeningAddress;

  /// No description provided for @tunnelDestinationRequired.
  ///
  /// In es, this message translates to:
  /// **'Debe indicar el destino del túnel.'**
  String get tunnelDestinationRequired;

  /// No description provided for @tunnelInvalidDestinationAddress.
  ///
  /// In es, this message translates to:
  /// **'La dirección de destino no es válida.'**
  String get tunnelInvalidDestinationAddress;

  /// No description provided for @tunnelDestinationPortRange.
  ///
  /// In es, this message translates to:
  /// **'El puerto de destino debe estar entre 1 y 65535.'**
  String get tunnelDestinationPortRange;

  /// No description provided for @tunnelExposureRequiresConsent.
  ///
  /// In es, this message translates to:
  /// **'La dirección de escucha expone el túnel fuera de loopback y requiere confirmación explícita.'**
  String get tunnelExposureRequiresConsent;

  /// No description provided for @tunnelBindingConflict.
  ///
  /// In es, this message translates to:
  /// **'Ya existe un túnel activo con la misma dirección y puerto.'**
  String get tunnelBindingConflict;

  /// No description provided for @profileAliasRequired.
  ///
  /// In es, this message translates to:
  /// **'El alias es obligatorio.'**
  String get profileAliasRequired;

  /// No description provided for @profileServerRequired.
  ///
  /// In es, this message translates to:
  /// **'El servidor es obligatorio.'**
  String get profileServerRequired;

  /// No description provided for @profileInvalidHost.
  ///
  /// In es, this message translates to:
  /// **'Servidor inválido. Use dominio, IPv4 o IPv6.'**
  String get profileInvalidHost;

  /// No description provided for @profilePortRequired.
  ///
  /// In es, this message translates to:
  /// **'El puerto es obligatorio.'**
  String get profilePortRequired;

  /// No description provided for @profilePortRange.
  ///
  /// In es, this message translates to:
  /// **'El puerto debe estar entre 1 y 65535.'**
  String get profilePortRange;

  /// No description provided for @profileUsernameRequired.
  ///
  /// In es, this message translates to:
  /// **'El usuario es obligatorio.'**
  String get profileUsernameRequired;

  /// No description provided for @profileAbsolutePathRequired.
  ///
  /// In es, this message translates to:
  /// **'El directorio inicial debe ser una ruta POSIX absoluta.'**
  String get profileAbsolutePathRequired;

  /// No description provided for @profileIdentityRequired.
  ///
  /// In es, this message translates to:
  /// **'Seleccione una identidad SSH para autenticación por clave.'**
  String get profileIdentityRequired;

  /// No description provided for @profilePasswordAuthRequired.
  ///
  /// In es, this message translates to:
  /// **'Solo puede recordar contraseña en autenticación por contraseña.'**
  String get profilePasswordAuthRequired;

  /// No description provided for @sessionNotFound.
  ///
  /// In es, this message translates to:
  /// **'La sesión no existe.'**
  String get sessionNotFound;

  /// No description provided for @sessionConnectBeforeUsingSftp.
  ///
  /// In es, this message translates to:
  /// **'La sesión debe estar conectada para usar SFTP.'**
  String get sessionConnectBeforeUsingSftp;

  /// No description provided for @sessionTransportUnavailable.
  ///
  /// In es, this message translates to:
  /// **'No hay un transporte SSH activo para esta sesión.'**
  String get sessionTransportUnavailable;

  /// No description provided for @sessionConnectBeforeOpeningTheTerminal.
  ///
  /// In es, this message translates to:
  /// **'La sesión debe estar conectada para abrir terminal.'**
  String get sessionConnectBeforeOpeningTheTerminal;

  /// No description provided for @sessionProfileNotFound.
  ///
  /// In es, this message translates to:
  /// **'El perfil no existe.'**
  String get sessionProfileNotFound;

  /// No description provided for @sessionServerIdentityValidationFailed.
  ///
  /// In es, this message translates to:
  /// **'No se pudo validar la identidad del servidor.'**
  String get sessionServerIdentityValidationFailed;

  /// No description provided for @sessionUnknownServerTrustConfirmationRequired.
  ///
  /// In es, this message translates to:
  /// **'Servidor desconocido: falta confirmación de confianza.'**
  String get sessionUnknownServerTrustConfirmationRequired;

  /// No description provided for @sessionVerificationRejected.
  ///
  /// In es, this message translates to:
  /// **'La verificación del servidor fue rechazada por el usuario.'**
  String get sessionVerificationRejected;

  /// No description provided for @sessionKeyChangeNeedsApproval.
  ///
  /// In es, this message translates to:
  /// **'La clave del servidor cambió y requiere aprobación explícita.'**
  String get sessionKeyChangeNeedsApproval;

  /// No description provided for @sessionKeyChangeRejected.
  ///
  /// In es, this message translates to:
  /// **'La clave del servidor cambió y no fue aprobada.'**
  String get sessionKeyChangeRejected;

  /// No description provided for @sessionClosedWithError.
  ///
  /// In es, this message translates to:
  /// **'La sesión SSH se cerró por error.'**
  String get sessionClosedWithError;

  /// No description provided for @sessionPasswordMissing.
  ///
  /// In es, this message translates to:
  /// **'No hay contraseña disponible para este perfil.'**
  String get sessionPasswordMissing;

  /// No description provided for @sessionNoLinkedIdentity.
  ///
  /// In es, this message translates to:
  /// **'El perfil no tiene una identidad SSH asociada.'**
  String get sessionNoLinkedIdentity;

  /// No description provided for @sessionIdentityMissing.
  ///
  /// In es, this message translates to:
  /// **'La identidad SSH asociada ya no existe.'**
  String get sessionIdentityMissing;

  /// No description provided for @sessionReimportIdentity.
  ///
  /// In es, this message translates to:
  /// **'La identidad no tiene una clave privada disponible. Reimpórtela.'**
  String get sessionReimportIdentity;

  /// No description provided for @sessionStoredKeyMissing.
  ///
  /// In es, this message translates to:
  /// **'No se encontró la clave privada en el almacenamiento seguro.'**
  String get sessionStoredKeyMissing;

  /// No description provided for @sessionLegacyIdentity.
  ///
  /// In es, this message translates to:
  /// **'La identidad usa un formato anterior sin clave privada. Reimpórtela para conectar por clave.'**
  String get sessionLegacyIdentity;

  /// No description provided for @sessionInvalidKey.
  ///
  /// In es, this message translates to:
  /// **'La identidad no contiene clave privada válida.'**
  String get sessionInvalidKey;

  /// No description provided for @sessionManagerDisposed.
  ///
  /// In es, this message translates to:
  /// **'El administrador de sesiones ya fue liberado.'**
  String get sessionManagerDisposed;

  /// Confirmación para alias o nombre de identidad, sin alterar el valor.
  ///
  /// In es, this message translates to:
  /// **'¿Eliminar «{name}»?'**
  String deleteNamed(String name);

  /// No description provided for @settingsAboutTitle.
  ///
  /// In es, this message translates to:
  /// **'Acerca de EstabliSSH'**
  String get settingsAboutTitle;

  /// No description provided for @aboutProductDescription.
  ///
  /// In es, this message translates to:
  /// **'Cliente SSH y SFTP multiplataforma para administración remota segura.'**
  String get aboutProductDescription;

  /// No description provided for @aboutAppNameLabel.
  ///
  /// In es, this message translates to:
  /// **'Nombre'**
  String get aboutAppNameLabel;

  /// No description provided for @aboutVersionLabel.
  ///
  /// In es, this message translates to:
  /// **'Versión'**
  String get aboutVersionLabel;

  /// No description provided for @aboutBuildLabel.
  ///
  /// In es, this message translates to:
  /// **'Compilación'**
  String get aboutBuildLabel;

  /// No description provided for @aboutBackedByLabel.
  ///
  /// In es, this message translates to:
  /// **'Respaldado por'**
  String get aboutBackedByLabel;

  /// No description provided for @aboutOpenSourceValue.
  ///
  /// In es, this message translates to:
  /// **'Código abierto'**
  String get aboutOpenSourceValue;

  /// No description provided for @aboutLicenseFamilyValue.
  ///
  /// In es, this message translates to:
  /// **'Licencia del proyecto: GNU GPL v3.0 only (SPDX: GPL-3.0-only)'**
  String get aboutLicenseFamilyValue;

  /// No description provided for @aboutWebsiteLabel.
  ///
  /// In es, this message translates to:
  /// **'Sitio web propuesto'**
  String get aboutWebsiteLabel;

  /// No description provided for @aboutThirdPartyLicenses.
  ///
  /// In es, this message translates to:
  /// **'Licencias de terceros'**
  String get aboutThirdPartyLicenses;
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) => <String>[
    'ay',
    'ca',
    'de',
    'el',
    'en',
    'es',
    'fr',
    'gl',
    'gn',
    'ht',
    'it',
    'nl',
    'pt',
    'qu',
    'ru',
    'uk',
    'yua',
  ].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'ay':
      return AppLocalizationsAy();
    case 'ca':
      return AppLocalizationsCa();
    case 'de':
      return AppLocalizationsDe();
    case 'el':
      return AppLocalizationsEl();
    case 'en':
      return AppLocalizationsEn();
    case 'es':
      return AppLocalizationsEs();
    case 'fr':
      return AppLocalizationsFr();
    case 'gl':
      return AppLocalizationsGl();
    case 'gn':
      return AppLocalizationsGn();
    case 'ht':
      return AppLocalizationsHt();
    case 'it':
      return AppLocalizationsIt();
    case 'nl':
      return AppLocalizationsNl();
    case 'pt':
      return AppLocalizationsPt();
    case 'qu':
      return AppLocalizationsQu();
    case 'ru':
      return AppLocalizationsRu();
    case 'uk':
      return AppLocalizationsUk();
    case 'yua':
      return AppLocalizationsYua();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
