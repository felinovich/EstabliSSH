import 'dart:io';
import 'dart:typed_data';

import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:flutter/foundation.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

part 'app_database.g.dart';

class Identities extends Table {
  TextColumn get id => text()();

  TextColumn get label => text().withLength(min: 1, max: 120)();

  TextColumn get algorithm => text().withLength(min: 1, max: 80)();

  TextColumn get publicKey => text()();

  TextColumn get fingerprint => text().withLength(min: 1, max: 255)();

  TextColumn get secretRef => text().nullable()();

  IntColumn get createdAt => integer()();

  @override
  Set<Column<Object>> get primaryKey => {id};

  @override
  List<Set<Column<Object>>>? get uniqueKeys => [
    {fingerprint},
  ];
}

class Profiles extends Table {
  TextColumn get id => text()();

  TextColumn get alias => text().withLength(min: 1, max: 120)();

  TextColumn get host => text().withLength(min: 1, max: 255)();

  IntColumn get port => integer().customConstraint(
    'NOT NULL DEFAULT 22 CHECK ("port" >= 1 AND "port" <= 65535)',
  )();

  TextColumn get username => text().withLength(min: 1, max: 120)();

  TextColumn get authKind => text().customConstraint(
    "NOT NULL CHECK (auth_kind IN ('password','key','interactive'))",
  )();

  TextColumn get identityId => text().nullable().references(
    Identities,
    #id,
    onDelete: KeyAction.restrict,
  )();

  TextColumn get secretRef => text().nullable()();

  TextColumn get initialPath => text().nullable()();

  IntColumn get updatedAt => integer()();

  @override
  Set<Column<Object>> get primaryKey => {id};

  @override
  List<Set<Column<Object>>> get uniqueKeys => [
    {alias},
  ];
}

class KnownHosts extends Table {
  TextColumn get id => text()();

  TextColumn get host => text().withLength(min: 1, max: 255)();

  IntColumn get port => integer().customConstraint(
    'NOT NULL CHECK ("port" >= 1 AND "port" <= 65535)',
  )();

  TextColumn get algorithm => text().withLength(min: 1, max: 120)();

  TextColumn get publicKey => text()();

  TextColumn get fingerprint => text().withLength(min: 1, max: 255)();

  TextColumn get status => text().customConstraint(
    "NOT NULL CHECK (status IN ('trusted','revoked'))",
  )();

  IntColumn get decidedAt => integer()();

  @override
  Set<Column<Object>> get primaryKey => {id};

  @override
  List<Set<Column<Object>>> get uniqueKeys => [
    {host, port, algorithm, publicKey},
  ];
}

class Settings extends Table {
  TextColumn get key => text().customConstraint(
    "NOT NULL CHECK (\"key\" IN ('theme','locale','perServerConcurrency','globalConcurrency'))",
  )();

  TextColumn get value => text()();

  @override
  Set<Column<Object>> get primaryKey => {key};
}

class SecretCleanup extends Table {
  TextColumn get secretRef => text()();

  IntColumn get createdAt => integer()();

  IntColumn get attempts =>
      integer().customConstraint('NOT NULL DEFAULT 0 CHECK (attempts >= 0)')();

  @override
  Set<Column<Object>> get primaryKey => {secretRef};
}

class Bookmarks extends Table {
  TextColumn get id => text()();

  TextColumn get profileId => text().nullable().references(
    Profiles,
    #id,
    onDelete: KeyAction.cascade,
  )();

  TextColumn get side =>
      text().customConstraint("NOT NULL CHECK (side IN ('local','remote'))")();

  TextColumn get label => text().withLength(min: 1, max: 120)();

  TextColumn get location => text().withLength(min: 1, max: 4096)();

  @override
  Set<Column<Object>> get primaryKey => {id};
}

class Transfers extends Table {
  TextColumn get id => text()();

  TextColumn get batchId => text().withLength(min: 1, max: 120)();

  TextColumn get profileId =>
      text().references(Profiles, #id, onDelete: KeyAction.restrict)();

  TextColumn get hostFingerprint => text().withLength(min: 1, max: 255)();

  TextColumn get direction => text().customConstraint(
    "NOT NULL CHECK (direction IN ('upload','download'))",
  )();

  TextColumn get localLocation => text().withLength(min: 1, max: 4096)();

  TextColumn get remotePath => text().withLength(min: 1, max: 4096)();

  TextColumn get partialLocation => text().nullable()();

  TextColumn get sourceSignature => text().nullable()();

  TextColumn get destinationSignature => text().nullable()();

  IntColumn get totalBytes => integer().nullable()();

  IntColumn get confirmedBytes => integer().customConstraint(
    'NOT NULL DEFAULT 0 CHECK (confirmed_bytes >= 0)',
  )();

  TextColumn get state => text().customConstraint(
    "NOT NULL CHECK (state IN ('pending','preparing','running','paused','attention','cancelling','failed','completed','skipped','cancelled'))",
  )();

  TextColumn get conflictPolicy => text().customConstraint(
    "NOT NULL CHECK (conflict_policy IN ('ask','skip','rename','replace'))",
  )();

  TextColumn get errorCode => text().nullable()();

  IntColumn get updatedAt => integer()();

  @override
  Set<Column<Object>> get primaryKey => {id};
}

class TransferEvents extends Table {
  TextColumn get id => text()();

  TextColumn get transferId =>
      text().references(Transfers, #id, onDelete: KeyAction.cascade)();

  IntColumn get eventAt => integer()();

  TextColumn get state => text().customConstraint(
    "NOT NULL CHECK (state IN ('pending','preparing','running','paused','attention','cancelling','failed','completed','skipped','cancelled'))",
  )();

  TextColumn get reasonCode => text().nullable()();

  @override
  Set<Column<Object>> get primaryKey => {id};
}

class TunnelConfigurations extends Table {
  TextColumn get id => text()();

  TextColumn get name => text().withLength(min: 1, max: 120)();

  TextColumn get profileId =>
      text().references(Profiles, #id, onDelete: KeyAction.restrict)();

  TextColumn get type => text().customConstraint(
    "NOT NULL CHECK (type IN ('local','remote','dynamic'))",
  )();

  TextColumn get listenAddress => text().withLength(min: 1, max: 255)();

  IntColumn get listenPort => integer().customConstraint(
    'NOT NULL CHECK (listen_port >= 1 AND listen_port <= 65535)',
  )();

  TextColumn get destinationAddress => text().nullable()();

  IntColumn get destinationPort => integer().nullable().customConstraint(
    'CHECK (destination_port IS NULL OR (destination_port >= 1 AND destination_port <= 65535))',
  )();

  IntColumn get allowExternal => integer().customConstraint(
    'NOT NULL DEFAULT 0 CHECK (allow_external IN (0,1))',
  )();

  TextColumn get lastError => text().nullable()();

  IntColumn get createdAt => integer()();

  IntColumn get updatedAt => integer()();

  @override
  Set<Column<Object>> get primaryKey => {id};
}

@DriftDatabase(
  tables: [
    Profiles,
    Identities,
    KnownHosts,
    Settings,
    SecretCleanup,
    Bookmarks,
    Transfers,
    TransferEvents,
    TunnelConfigurations,
  ],
)
class AppDatabase extends _$AppDatabase {
  AppDatabase({QueryExecutor? executor}) : super(executor ?? _openConnection());

  @override
  int get schemaVersion => 4;

  @override
  MigrationStrategy get migration => MigrationStrategy(
    onCreate: (m) async {
      await m.createAll();
      await _createIndexes();
    },
    onUpgrade: (m, from, to) async {
      if (from < 2) {
        await m.createTable(bookmarks);
        await customStatement(
          'CREATE INDEX IF NOT EXISTS idx_bookmarks_side_profile ON bookmarks(side, profile_id)',
        );
      }
      if (from < 3) {
        await m.createTable(transfers);
        await m.createTable(transferEvents);
        await customStatement(
          'CREATE INDEX IF NOT EXISTS idx_transfers_state_updated_at ON transfers(state, updated_at)',
        );
        await customStatement(
          'CREATE INDEX IF NOT EXISTS idx_transfers_profile_batch ON transfers(profile_id, batch_id)',
        );
        await customStatement(
          'CREATE INDEX IF NOT EXISTS idx_transfer_events_transfer_at ON transfer_events(transfer_id, event_at)',
        );
      }
      if (from < 4) {
        await m.createTable(tunnelConfigurations);
        await customStatement(
          'CREATE INDEX IF NOT EXISTS idx_tunnel_configurations_profile_type ON tunnel_configurations(profile_id, type)',
        );
      }
      if (to >= 2) {
        await _createIndexes();
      }
    },
    beforeOpen: (details) async {
      await customStatement('PRAGMA foreign_keys = ON');
      if (details.wasCreated) {
        await _seedDefaultSettings();
      }
    },
  );

  Future<void> _createIndexes() async {
    await customStatement(
      'CREATE INDEX IF NOT EXISTS idx_profiles_alias ON profiles(alias)',
    );
    await customStatement(
      'CREATE INDEX IF NOT EXISTS idx_known_hosts_host_port ON known_hosts(host, port)',
    );
    await customStatement(
      'CREATE INDEX IF NOT EXISTS idx_secret_cleanup_created_at ON secret_cleanup(created_at)',
    );
    await customStatement(
      'CREATE INDEX IF NOT EXISTS idx_bookmarks_side_profile ON bookmarks(side, profile_id)',
    );
    await customStatement(
      'CREATE INDEX IF NOT EXISTS idx_transfers_state_updated_at ON transfers(state, updated_at)',
    );
    await customStatement(
      'CREATE INDEX IF NOT EXISTS idx_transfers_profile_batch ON transfers(profile_id, batch_id)',
    );
    await customStatement(
      'CREATE INDEX IF NOT EXISTS idx_transfer_events_transfer_at ON transfer_events(transfer_id, event_at)',
    );
    await customStatement(
      'CREATE INDEX IF NOT EXISTS idx_tunnel_configurations_profile_type ON tunnel_configurations(profile_id, type)',
    );
  }

  Future<void> _seedDefaultSettings() async {
    await batch((batch) {
      batch.insertAllOnConflictUpdate(settings, [
        const SettingsCompanion(key: Value('theme'), value: Value('system')),
        const SettingsCompanion(key: Value('locale'), value: Value('system')),
        const SettingsCompanion(
          key: Value('perServerConcurrency'),
          value: Value('2'),
        ),
        const SettingsCompanion(
          key: Value('globalConcurrency'),
          value: Value('4'),
        ),
      ]);
    });
  }
}

LazyDatabase _openConnection() {
  return LazyDatabase(() async {
    final supportDir = await getApplicationSupportDirectory();
    await supportDir.create(recursive: true);
    final file = File(p.join(supportDir.path, 'establissh.sqlite'));
    await _migrateLegacyDatabaseIfNeeded(
      supportDir: supportDir,
      targetFile: file,
    );
    return NativeDatabase.createInBackground(file);
  });
}

Future<void> _migrateLegacyDatabaseIfNeeded({
  required Directory supportDir,
  required File targetFile,
}) async {
  if (await targetFile.exists()) return;

  final candidates = <File>{File(p.join(supportDir.path, 'nexo.sqlite'))};
  final parent = supportDir.parent;
  final legacyDirectories = <String>['nexo', 'com.felmabit.nexo', 'Nexo'];
  for (final directoryName in legacyDirectories) {
    candidates.add(File(p.join(parent.path, directoryName, 'nexo.sqlite')));
  }

  for (final candidate in candidates) {
    if (!await candidate.exists()) continue;
    if (!await _looksLikeSqlite(candidate)) {
      debugPrint(
        'EstabliSSH: se omitió migración desde ${candidate.path} por formato inválido.',
      );
      continue;
    }

    await _copySqliteBundle(source: candidate, target: targetFile);
    debugPrint(
      'EstabliSSH: migración de base de datos completada desde ${candidate.path}.',
    );
    return;
  }
}

Future<bool> _looksLikeSqlite(File file) async {
  try {
    final bytes = await file
        .openRead(0, 16)
        .fold<BytesBuilder>(
          BytesBuilder(copy: false),
          (builder, chunk) => builder..add(chunk),
        );
    final header = bytes.takeBytes();
    return header.length == 16 &&
        String.fromCharCodes(header) == 'SQLite format 3\u0000';
  } on IOException {
    return false;
  }
}

Future<void> _copySqliteBundle({
  required File source,
  required File target,
}) async {
  final destinationDir = target.parent;
  await destinationDir.create(recursive: true);

  final sourceWal = File('${source.path}-wal');
  final sourceShm = File('${source.path}-shm');
  final targetWal = File('${target.path}-wal');
  final targetShm = File('${target.path}-shm');

  final tempTarget = File('${target.path}.migrating');
  final tempWal = File('${target.path}-wal.migrating');
  final tempShm = File('${target.path}-shm.migrating');

  if (await tempTarget.exists()) await tempTarget.delete();
  if (await tempWal.exists()) await tempWal.delete();
  if (await tempShm.exists()) await tempShm.delete();

  await source.copy(tempTarget.path);
  if (await sourceWal.exists()) {
    await sourceWal.copy(tempWal.path);
  }
  if (await sourceShm.exists()) {
    await sourceShm.copy(tempShm.path);
  }

  if (await target.exists()) {
    await tempTarget.delete();
    if (await tempWal.exists()) await tempWal.delete();
    if (await tempShm.exists()) await tempShm.delete();
    return;
  }

  await tempTarget.rename(target.path);
  if (await tempWal.exists() && !await targetWal.exists()) {
    await tempWal.rename(targetWal.path);
  }
  if (await tempShm.exists() && !await targetShm.exists()) {
    await tempShm.rename(targetShm.path);
  }

  if (await tempWal.exists()) await tempWal.delete();
  if (await tempShm.exists()) await tempShm.delete();
}
