// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get navConnections => 'Connections';

  @override
  String get navSettings => 'Settings';

  @override
  String get navSshIdentities => 'SSH identities';

  @override
  String get navTrustedServers => 'Trusted servers';

  @override
  String get navSshSessions => 'SSH sessions';

  @override
  String get navFileBrowser => 'File browser';

  @override
  String get navTransfers => 'Transfers';

  @override
  String get navTerminal => 'Terminal';

  @override
  String get navRemoteEditor => 'Remote editor';

  @override
  String get navTunnels => 'Tunnels';

  @override
  String get navSynchronization => 'Synchronization';

  @override
  String get themeSystem => 'System';

  @override
  String get themeLight => 'Light';

  @override
  String get themeDark => 'Dark';

  @override
  String get connectionSearchProfiles => 'Search profiles';

  @override
  String get connectionAliasServerOrUser => 'Alias, server or user';

  @override
  String get connectionNewProfile => 'New profile';

  @override
  String get navFiles => 'Local and remote files';

  @override
  String get navSshTunnels => 'SSH tunnels';

  @override
  String get connectionNoConnectionProfiles => 'No connection profiles';

  @override
  String get commonEdit => 'Edit';

  @override
  String get commonDelete => 'Delete';

  @override
  String get connectionDeleteProfile => 'Delete profile';

  @override
  String get commonCancel => 'Cancel';

  @override
  String get profilePassword => 'Password';

  @override
  String get profileSshKey => 'SSH key';

  @override
  String get profileInteractive => 'Interactive';

  @override
  String get profileEditProfile => 'Edit profile';

  @override
  String get profileAlias => 'Alias';

  @override
  String get profileServerOrIp => 'Server or IP';

  @override
  String get profilePort => 'Port';

  @override
  String get profileUsername => 'Username';

  @override
  String get profileAuthentication => 'Authentication';

  @override
  String get profileSshIdentity => 'SSH identity';

  @override
  String get profileOptionalIfAlreadySaved => 'Optional if already saved';

  @override
  String get profileRememberPassword => 'Remember password';

  @override
  String get profileInitialRemoteDirectoryOptional =>
      'Initial remote directory (optional)';

  @override
  String get commonSave => 'Save';

  @override
  String get commonSshSession => 'SSH session';

  @override
  String get editorRemotePath => 'Remote path';

  @override
  String get commonOpen => 'Open';

  @override
  String get editorBinary =>
      'This file appears to be binary and cannot be edited.';

  @override
  String get editorLoading => 'Loading…';

  @override
  String get editorRemoteContent => 'Remote content';

  @override
  String get editorRemoteChanged =>
      'The remote file has changed since it was read. Reopen it before saving.';

  @override
  String get editorFileSaved => 'File saved.';

  @override
  String get trustEmpty => 'No trust records.';

  @override
  String get trustRevoke => 'Revoke';

  @override
  String get filesLocalAndRemoteFileBrowser => 'Local and remote file browser';

  @override
  String get filesSshSessionForRemotePanel => 'SSH session for remote panel';

  @override
  String get filesUploadSelection => 'Upload selection';

  @override
  String get filesDownloadSelection => 'Download selection';

  @override
  String get filesViewQueue => 'View queue';

  @override
  String get filesSelectLocalFolder => 'Select local folder';

  @override
  String get commonLocal => 'Local';

  @override
  String get commonRemote => 'Remote';

  @override
  String get filesSelectAConnectedSshSession =>
      'Select a connected SSH session.';

  @override
  String get filesNewFolder => 'New folder';

  @override
  String get commonName => 'Name';

  @override
  String get filesNewRemoteFolder => 'New remote folder';

  @override
  String get filesRename => 'Rename';

  @override
  String get filesNewName => 'New name';

  @override
  String get filesRenameRemotely => 'Rename remotely';

  @override
  String get filesMoveLocally => 'Move locally';

  @override
  String get filesDestinationFolder => 'Destination folder';

  @override
  String get filesMoveRemotely => 'Move remotely';

  @override
  String get filesRemoteDestinationFolder => 'Remote destination folder';

  @override
  String get filesDeleteLocally => 'Delete locally';

  @override
  String get filesDeleteRemotely => 'Delete remotely';

  @override
  String get filesLocalPermissions => 'Local permissions';

  @override
  String get filesOctalModeEG644 => 'Octal mode (e.g. 644)';

  @override
  String get filesInvalidMode => 'Invalid mode';

  @override
  String get filesRemotePermissions => 'Remote permissions';

  @override
  String get filesSaveBookmark => 'Save bookmark';

  @override
  String get commonOk => 'OK';

  @override
  String get commonConfirm => 'Confirm';

  @override
  String get filesUploadsQueued => 'Uploads queued.';

  @override
  String get filesDownloadsQueued => 'Downloads queued.';

  @override
  String get filesBack => 'Back';

  @override
  String get filesForward => 'Forward';

  @override
  String get filesParentFolder => 'Parent folder';

  @override
  String get filesRefresh => 'Refresh';

  @override
  String get filesNoDirectory => 'No directory';

  @override
  String get filesFilterByName => 'Filter by name';

  @override
  String get filesSize => 'Size';

  @override
  String get filesDate => 'Date';

  @override
  String get filesType => 'Type';

  @override
  String get filesReverseOrder => 'Reverse order';

  @override
  String get filesShowHiddenFiles => 'Show hidden files';

  @override
  String get filesBookmarkPath => 'Bookmark path';

  @override
  String get filesMove => 'Move';

  @override
  String get filesPermissions => 'Permissions';

  @override
  String get filesNoItems => 'No items';

  @override
  String get securityPassword => 'SSH password';

  @override
  String get securityKeyPassphrase => 'Key passphrase';

  @override
  String get securityPassphrase => 'Passphrase';

  @override
  String get securityContinue => 'Continue';

  @override
  String get securityUnknownServer => 'Unknown server';

  @override
  String get securityServerKeyChanged => 'Server key changed';

  @override
  String get securityRevokedKey => 'Revoked key';

  @override
  String get securityRevokedDestination =>
      'The server key was previously revoked for this destination.';

  @override
  String get securityTrustAndConnect => 'Trust and connect';

  @override
  String get editorDiscardConfirm => 'Discard unsaved changes?';

  @override
  String get securityInteractiveAuthentication => 'Interactive authentication';

  @override
  String get commonSend => 'Send';

  @override
  String get sessionEditor => 'Editor';

  @override
  String get sessionActiveAndRecentSessions => 'Active and recent sessions';

  @override
  String get sessionNoSessionsRecorded => 'No sessions recorded.';

  @override
  String get sessionDisconnect => 'Disconnect';

  @override
  String get sessionReconnect => 'Reconnect';

  @override
  String get sessionAvailableProfiles => 'Available profiles';

  @override
  String get sessionNoConnectionProfilesAvailable =>
      'No connection profiles available.';

  @override
  String get sessionConnect => 'Connect';

  @override
  String get sessionDisconnected => 'Disconnected';

  @override
  String get sessionConnecting => 'Connecting';

  @override
  String get sessionVerifyingIdentity => 'Verifying identity';

  @override
  String get sessionAuthenticating => 'Authenticating';

  @override
  String get sessionConnected => 'Connected';

  @override
  String get sessionReconnecting => 'Reconnecting';

  @override
  String get sessionClosing => 'Closing';

  @override
  String get commonError => 'Error';

  @override
  String get settingsAppearance => 'Appearance';

  @override
  String get settingsLanguage => 'Language';

  @override
  String get settingsTransferSettings => 'Transfer settings';

  @override
  String get settingsConcurrencyPerServer => 'Concurrency per server';

  @override
  String get settingsGlobalConcurrency => 'Global concurrency';

  @override
  String get settingsSecureStorageAvailable => 'Secure storage available.';

  @override
  String get settingsStoreLocked =>
      'Secure storage is locked. You can connect without saving credentials.';

  @override
  String get settingsStoreUnavailable =>
      'Secure storage unavailable. Credentials will not be saved.';

  @override
  String get settingsCheckingStore => 'Checking secure storage…';

  @override
  String get keysImportPrivateKey => 'Import private key';

  @override
  String get keysNoSshIdentitiesRegistered => 'No SSH identities registered.';

  @override
  String get keysSelectPrivateSshKey => 'Select private SSH key';

  @override
  String get keysRenameIdentity => 'Rename identity';

  @override
  String get keysDeleteIdentity => 'Delete identity';

  @override
  String get keysImportSshIdentity => 'Import SSH identity';

  @override
  String get keysIdentityName => 'Identity name';

  @override
  String get keysPassphraseIfApplicable => 'Passphrase (if applicable)';

  @override
  String get keysRememberPassphrase => 'Remember passphrase';

  @override
  String get keysImport => 'Import';

  @override
  String get syncCompare => 'Compare';

  @override
  String get syncExecutePlan => 'Execute plan';

  @override
  String get syncDirection => 'Direction';

  @override
  String get syncLocalRemote => 'Local → Remote';

  @override
  String get syncRemoteLocal => 'Remote → Local';

  @override
  String get syncLocalDirectory => 'Local directory';

  @override
  String get syncRemoteDirectory => 'Remote directory';

  @override
  String get syncIncludePatternsCommaSeparated =>
      'Include patterns (comma-separated)';

  @override
  String get syncExcludePatternsCommaSeparated =>
      'Exclude patterns (comma-separated)';

  @override
  String get syncIncludeSubdirectories => 'Include subdirectories';

  @override
  String get syncIncludeHiddenFiles => 'Include hidden files';

  @override
  String get syncRunAComparisonToPreview =>
      'Run a comparison to preview changes.';

  @override
  String get syncSelectAnActiveSshSession => 'Select an active SSH session.';

  @override
  String get syncBothDirectoriesRequired =>
      'Specify both local and remote directories.';

  @override
  String get syncQueuedNotice =>
      'Synchronization queued. Check Transfers for progress.';

  @override
  String get terminalSshTerminal => 'SSH terminal';

  @override
  String get terminalClose => 'Close';

  @override
  String get terminalInput => 'Input';

  @override
  String get terminalPasteConfirm => 'Send multiple lines to the terminal?';

  @override
  String get transferNoTransfersRecorded => 'No transfers recorded.';

  @override
  String get transferRetry => 'Retry';

  @override
  String get tunnelActiveSshSession => 'Active SSH session';

  @override
  String get tunnelNewTunnel => 'New tunnel';

  @override
  String get tunnelNoTunnelConfigurations => 'No tunnel configurations.';

  @override
  String get tunnelStop => 'Stop';

  @override
  String get tunnelStart => 'Start';

  @override
  String get tunnelSelectAConnectedSession => 'Select a connected session.';

  @override
  String get tunnelStarted => 'Tunnel started.';

  @override
  String get tunnelStopped => 'Tunnel stopped.';

  @override
  String get tunnelDynamic => 'Dynamic';

  @override
  String get tunnelDynamicDestination => 'Dynamic SOCKS5';

  @override
  String get tunnelEditTunnel => 'Edit tunnel';

  @override
  String get tunnelLinkedProfile => 'Linked profile';

  @override
  String get tunnelTunnelType => 'Tunnel type';

  @override
  String get tunnelDynamicOption => 'Dynamic (SOCKS5)';

  @override
  String get tunnelListeningAddress => 'Listening address';

  @override
  String get tunnelDestinationAddress => 'Destination address';

  @override
  String get tunnelDestinationPort => 'Destination port';

  @override
  String get tunnelAllowExposureOutsideTheLoopback =>
      'Allow exposure outside the loopback interface';

  @override
  String get tunnelFillInTheRequiredFields => 'Fill in the required fields.';

  @override
  String get tunnelDestinationAndPortRequired =>
      'Specify the destination and destination port.';

  @override
  String get settingsSystemLanguage => 'System language';

  @override
  String get settingsSearchLanguages => 'Search languages';

  @override
  String get securityTrusted => 'Trusted';

  @override
  String get securityRevoked => 'Revoked';

  @override
  String get securityDestination => 'Destination';

  @override
  String get securityAlgorithm => 'Algorithm';

  @override
  String get securityFingerprint => 'Fingerprint';

  @override
  String get securityPreviousFingerprint => 'Previous fingerprint';

  @override
  String get securityNewFingerprint => 'New fingerprint';

  @override
  String get securityUnavailable => 'Unavailable';

  @override
  String get securityVerifyFingerprint =>
      'Verify the fingerprint through an independent channel before trusting this server.';

  @override
  String get securityConfirmRotation =>
      'Continue only if you have confirmed a legitimate key rotation.';

  @override
  String get profileKeepIdentities => 'Shared identities will not be deleted.';

  @override
  String get syncSource => 'Source';

  @override
  String get syncCompared => 'Compared';

  @override
  String get syncQueued => 'Queued';

  @override
  String get syncDirectories => 'Directories';

  @override
  String get syncConflicts => 'Conflicts';

  @override
  String get syncErrors => 'Errors';

  @override
  String get transferUpload => 'Upload';

  @override
  String get transferDownload => 'Download';

  @override
  String get transferBatch => 'Batch';

  @override
  String get commonYes => 'Yes';

  @override
  String get commonNo => 'No';

  @override
  String get tunnelJumpHost => 'Jump host';

  @override
  String get commonPending => 'Pending';

  @override
  String get tunnelListeningOn => 'Listening on';

  @override
  String get tunnelStoppedState => 'Stopped';

  @override
  String get tunnelStarting => 'Starting';

  @override
  String get tunnelActiveState => 'Active';

  @override
  String get tunnelStopping => 'Stopping';

  @override
  String get tunnelInterrupted => 'Interrupted';

  @override
  String get commonFailed => 'Failed';

  @override
  String get transferPreparing => 'Preparing';

  @override
  String get transferInProgress => 'In progress';

  @override
  String get transferPaused => 'Paused';

  @override
  String get transferNeedsAttention => 'Needs attention';

  @override
  String get transferCancelling => 'Cancelling';

  @override
  String get transferCompleted => 'Completed';

  @override
  String get transferSkipped => 'Skipped';

  @override
  String get transferCancelled => 'Cancelled';

  @override
  String get filesFile => 'File';

  @override
  String get filesDirectory => 'Directory';

  @override
  String get filesSymbolicLink => 'Symbolic link';

  @override
  String get filesOther => 'Other';

  @override
  String get syncCreateDirectory => 'Create directory';

  @override
  String get syncCopyFile => 'Copy file';

  @override
  String get syncUpdateFile => 'Update file';

  @override
  String get syncKeep => 'Keep';

  @override
  String get syncExclude => 'Exclude';

  @override
  String get syncConflict => 'Conflict';

  @override
  String get syncUnsupported => 'Unsupported';

  @override
  String get errorOperation => 'Operation failed';

  @override
  String get errorSave => 'Could not save';

  @override
  String get errorOpenFile => 'Could not open the file';

  @override
  String get errorConnect => 'Could not connect';

  @override
  String get errorReconnect => 'Could not reconnect';

  @override
  String get errorImport => 'Could not import';

  @override
  String get errorTerminal => 'Could not open the terminal';

  @override
  String get errorCompare => 'Comparison failed';

  @override
  String get errorExecute => 'Could not execute the plan';

  @override
  String get errorLoad => 'Could not load data';

  @override
  String get errorProfile => 'Could not save the profile';

  @override
  String get errorTransfer => 'Transfer error';

  @override
  String get errorTunnel => 'Tunnel error';

  @override
  String get errorAuthentication => 'Authentication error';

  @override
  String get errorPermissionDenied => 'Permission denied';

  @override
  String selectedItems(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      zero: 'No items selected',
      other: '$count items selected',
      one: '$count item selected',
    );
    return '$_temp0';
  }

  @override
  String confirmDeletion(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Delete $count selected items?',
      one: 'Delete $count selected item?',
    );
    return '$_temp0';
  }

  @override
  String pendingTransfers(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count pending transfers',
      one: '$count pending transfer',
    );
    return '$_temp0';
  }

  @override
  String activeSessions(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count active sessions',
      one: '$count active session',
    );
    return '$_temp0';
  }

  @override
  String deletedItems(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count items deleted',
      one: '$count item deleted',
    );
    return '$_temp0';
  }

  @override
  String get keysIncorrectPassphrase => 'Incorrect passphrase.';

  @override
  String get keysInvalidPrivateKeyFormat => 'Invalid private key format.';

  @override
  String get keysIdentityNameRequired => 'Identity name required.';

  @override
  String get keysParseFailed => 'Could not parse the private key.';

  @override
  String get keysDuplicateFingerprint =>
      'An identity with this fingerprint already exists.';

  @override
  String get keysStorageUnavailable =>
      'Secure storage is unavailable for private key import.';

  @override
  String get keysIdentityInUse =>
      'This identity is linked to a profile. Unlink it before deleting it.';

  @override
  String get syncSshSessionUnavailableForSynchronization =>
      'SSH session unavailable for synchronization.';

  @override
  String get syncOnlyPresentAtDestinationKept =>
      'Only present at destination. Kept by default.';

  @override
  String get syncNewSourceDirectory => 'New source directory.';

  @override
  String get syncNewSourceFile => 'New source file.';

  @override
  String get syncUnsupportedTypeForSynchronization =>
      'Unsupported type for synchronization.';

  @override
  String get syncCouldNotClassifyTheItem => 'Could not classify the item.';

  @override
  String get syncSourceAndDestinationTypesDiffer =>
      'Source and destination types differ.';

  @override
  String get syncDirectoryAlreadyExists => 'Directory already exists.';

  @override
  String get syncUnsupportedTypeForComparison =>
      'Unsupported type for comparison.';

  @override
  String get syncAvailableAttributesMatch => 'Available attributes match.';

  @override
  String get syncDifferentSize => 'Different size.';

  @override
  String get syncInsufficientEvidence =>
      'Insufficient evidence. Same size but different or incomplete timestamp.';

  @override
  String get tunnelConfigurationMissing => 'Tunnel configuration not found.';

  @override
  String get tunnelSelectedSshSessionIsDisconnected =>
      'Selected SSH session is disconnected.';

  @override
  String get tunnelProfileMismatch =>
      'Session does not match the configured profile.';

  @override
  String get tunnelAlreadyActive => 'Tunnel already active.';

  @override
  String get tunnelInterruptedByDisconnect =>
      'Connection closed and interrupted the tunnel.';

  @override
  String get tunnelAssociatedSshSessionClosed =>
      'Associated SSH session closed.';

  @override
  String get tunnelNameRequired => 'Tunnel name required.';

  @override
  String get tunnelListenPortRange =>
      'Listening port must be between 1 and 65535.';

  @override
  String get tunnelInvalidListeningAddress => 'Invalid listening address.';

  @override
  String get tunnelDestinationRequired => 'Tunnel destination required.';

  @override
  String get tunnelInvalidDestinationAddress => 'Invalid destination address.';

  @override
  String get tunnelDestinationPortRange =>
      'Destination port must be between 1 and 65535.';

  @override
  String get tunnelExposureRequiresConsent =>
      'This address exposes the tunnel outside loopback and requires explicit confirmation.';

  @override
  String get tunnelBindingConflict =>
      'Another active tunnel uses this address and port.';

  @override
  String get profileAliasRequired => 'Alias required.';

  @override
  String get profileServerRequired => 'Server required.';

  @override
  String get profileInvalidHost =>
      'Invalid server. Use a domain, IPv4 or IPv6.';

  @override
  String get profilePortRequired => 'Port required.';

  @override
  String get profilePortRange => 'Port must be between 1 and 65535.';

  @override
  String get profileUsernameRequired => 'Username required.';

  @override
  String get profileAbsolutePathRequired =>
      'Initial directory must be an absolute POSIX path.';

  @override
  String get profileIdentityRequired =>
      'Select an SSH identity for key authentication.';

  @override
  String get profilePasswordAuthRequired =>
      'Passwords can only be saved for password authentication.';

  @override
  String get sessionNotFound => 'Session not found.';

  @override
  String get sessionConnectBeforeUsingSftp => 'Connect before using SFTP.';

  @override
  String get sessionTransportUnavailable =>
      'No active SSH transport for this session.';

  @override
  String get sessionConnectBeforeOpeningTheTerminal =>
      'Connect before opening the terminal.';

  @override
  String get sessionProfileNotFound => 'Profile not found.';

  @override
  String get sessionServerIdentityValidationFailed =>
      'Server identity validation failed.';

  @override
  String get sessionUnknownServerTrustConfirmationRequired =>
      'Unknown server. Trust confirmation required.';

  @override
  String get sessionVerificationRejected =>
      'Server verification rejected by the user.';

  @override
  String get sessionKeyChangeNeedsApproval =>
      'The server key changed and requires explicit approval.';

  @override
  String get sessionKeyChangeRejected =>
      'The changed server key was not approved.';

  @override
  String get sessionClosedWithError => 'SSH session closed due to an error.';

  @override
  String get sessionPasswordMissing =>
      'No password available for this profile.';

  @override
  String get sessionNoLinkedIdentity =>
      'No SSH identity linked to this profile.';

  @override
  String get sessionIdentityMissing => 'Linked SSH identity no longer exists.';

  @override
  String get sessionReimportIdentity =>
      'Private key unavailable. Import the identity again.';

  @override
  String get sessionStoredKeyMissing =>
      'Private key not found in secure storage.';

  @override
  String get sessionLegacyIdentity =>
      'Legacy identity without a private key. Import it again to connect using a key.';

  @override
  String get sessionInvalidKey => 'Identity contains no valid private key.';

  @override
  String get sessionManagerDisposed => 'Session manager already disposed.';

  @override
  String deleteNamed(String name) {
    return 'Delete “$name”?';
  }

  @override
  String get settingsAboutTitle => 'About EstabliSSH';

  @override
  String get aboutProductDescription =>
      'Cross-platform SSH and SFTP client for secure remote administration.';

  @override
  String get aboutAppNameLabel => 'Name';

  @override
  String get aboutVersionLabel => 'Version';

  @override
  String get aboutBuildLabel => 'Build';

  @override
  String get aboutBackedByLabel => 'Backed by';

  @override
  String get aboutOpenSourceValue => 'Open source';

  @override
  String get aboutLicenseFamilyValue =>
      'Project license: GNU GPL v3.0 only (SPDX: GPL-3.0-only)';

  @override
  String get aboutWebsiteLabel => 'Proposed website';

  @override
  String get aboutThirdPartyLicenses => 'Third-party licenses';
}
