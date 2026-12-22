# EstabliSSH · Diccionario de datos

Modelo lógico de Drift sobre SQLite. Implementar las tablas por etapa conforme a los [contratos](02_arquitectura_modulos.md). La versión física actual del repositorio corresponde a **schemaVersion = 4**.

## Convenciones

Cada tabla posee `id TEXT PRIMARY KEY NOT NULL` opaco salvo `settings`, cuya clave es `key`. Los campos sin signo de interrogación son obligatorios. `T` representa TEXT, `I` representa INTEGER de 64 bits. Guardar fechas UTC en milisegundos. El sufijo `?` admite NULL. Los campos terminados en `_id` son claves externas salvo `batch_id`, agrupador de tareas. Validar campos vacíos y rangos en el dominio y reforzarlos en SQLite.

## Entidades y restricciones

| Tabla | Campos adicionales | Reglas |
|---|---|---|
| identities | label T, algorithm T, public_key T, fingerprint T, secret_ref T?, created_at I | Huella única. Una identidad sin referencia requiere material en memoria o nueva selección |
| profiles | alias T, host T, port I, username T, auth_kind T, identity_id T?, secret_ref T?, initial_path T?, updated_at I | Puerto 1–65535, predeterminado 22. Identidad referencia identities con borrado restringido |
| known_hosts | host T, port I, algorithm T, public_key T, fingerprint T, status T, decided_at I | Unicidad por host, puerto, algoritmo y clave. Estado trusted o revoked. Conservar revocaciones |
| bookmarks | profile_id T?, side T, label T, location T | Local o remoto. Exigir perfil para remoto. Borrar marcadores dependientes al borrar perfil |
| transfers | batch_id T, profile_id T, host_fingerprint T, direction T, local_location T, remote_path T, partial_location T?, source_signature T?, destination_signature T?, total_bytes I?, confirmed_bytes I, state T, conflict_policy T, error_code T?, updated_at I | Perfil obligatorio con borrado restringido. Validar contadores y estados |
| transfer_events | transfer_id T, event_at I, state T, reason_code T? | Borrado en cascada con la tarea. Solo cambios de estado, nunca contenido |
| tunnel_configurations | profile_id T, name T, kind T, bind_host T, bind_port I, target_host T, target_port I?, allow_external I, updated_at I | Puerto de escucha 1–65535. `target_port` obligatorio para local/remoto y NULL en dinámico. Unicidad por perfil, tipo, host y puerto |
| settings | key T PRIMARY KEY NOT NULL, value T | Lista cerrada de claves, validación de tipo al leer y escribir |
| secret_cleanup | secret_ref T, created_at I, attempts I | Referencia opaca única, contador no negativo. Nunca contiene el secreto |

### Valores de dominio

- `auth_kind` admite `password`, `key` o `interactive`. En modo clave, la identidad es obligatoria para perfiles persistentes y el secreto corresponde a la identidad. El perfil solo puede guardar una referencia de contraseña en modo contraseña.
- `host` conserva la identidad normalizada del destino sin fusionar alias con direcciones resueltas. `public_key` guarda la clave pública SSH codificada. Derivar y comprobar la huella al escribir y leer. Consultar [seguridad](04_seguridad.md).
- `side` admite `local` y `remote`. `direction` admite `upload` y `download`. Una ubicación local puede ser una referencia de documento. Guardar autorizaciones sensibles en almacenamiento protegido.
- `kind` de túnel admite `local`, `remote` y `dynamic`. `allow_external` usa 0 o 1, con predeterminado seguro 0 (solo loopback).
- `state` usa los códigos de la [máquina de estados](05_protocolos_y_transferencias.md). `conflict_policy` admite `ask`, `skip`, `rename` y `replace`. Predeterminar `ask`.
- `confirmed_bytes` inicia en cero, nunca negativo ni mayor que `total_bytes` cuando se conoce. NULL significa tamaño desconocido. Cero identifica un archivo vacío.
- Las firmas son metadatos de versión serializados con formato versionado. Registrar tamaño, precisión y fecha de modificación si existen, identificador estable y evidencia de contenido disponible. Una firma incompleta puede requerir intervención.
- `settings` admite inicialmente `theme` (system, light, dark), `locale` (ver RF-18) y límites enteros positivos de concurrencia por servidor y global. Los valores ausentes usan los predeterminados de la aplicación.

## Índices, transacciones y recuperación

Activar y comprobar `PRAGMA foreign_keys = ON` en cada conexión antes de operar. Indexar perfiles por alias, confianza por host y puerto, transferencias por estado y fecha, por perfil y por lote, y eventos por tarea y fecha. No indexar secretos.

Actualizar estado, contador confirmado y evento en una misma transacción breve. No mantener una transacción abierta durante operaciones de red. Para borrar un perfil, resolver antes las tareas vinculadas y explicar al usuario la limpieza del historial. Una clave compartida no se borra al eliminar el perfil.

Al cambiar un secreto, crear una referencia nueva, guardar el valor protegido y confirmar el cambio de referencia en SQLite. Encolar la referencia anterior para limpieza si dejó de usarse. Si falla la transacción, retirar el nuevo valor o programar su limpieza. Conciliar referencias pendientes tras una interrupción y comprobar que ya no estén en uso antes de eliminar.

## Migraciones y pruebas

Versionar cada cambio de esquema y probar instalación limpia y actualización desde cada versión soportada. Comprobar `foreign_key_check`, recuentos y conservación de tareas interrumpidas. Ante error, preservar los datos y mostrar recuperación. Nunca destruir la base para corregir una migración. Probar puertos límite, 5 GiB, tamaño desconocido, referencias compartidas y fallo de escritura en el almacén seguro.

Referencia técnica sobre [claves externas de SQLite](https://www.sqlite.org/foreignkeys.html).

## Esquema físico implementado en etapas 2, 4 y 5

- Tablas creadas: `profiles`, `identities`, `known_hosts`, `settings`, `secret_cleanup`, `bookmarks`, `transfers`, `transfer_events`.
- Índices activos: `idx_profiles_alias`, `idx_known_hosts_host_port`, `idx_secret_cleanup_created_at`.
- Índices activos de etapa 4: `idx_bookmarks_side_profile`.
- Índices activos de etapa 5: `idx_transfers_state_updated_at`, `idx_transfers_profile_batch`, `idx_transfer_events_transfer_at`.
- Índices activos de etapa 8: `idx_tunnel_configurations_profile_type`.
- Restricciones activas:
  - Puerto en `profiles` y `known_hosts` con `CHECK 1..65535`.
  - Puerto en `tunnel_configurations.bind_port` con `CHECK 1..65535`.
  - `tunnel_configurations.kind` restringido a `local|remote|dynamic`.
  - `auth_kind` restringido a `password|key|interactive`.
  - `known_hosts.status` restringido a `trusted|revoked`.
  - `settings.key` con lista cerrada (`theme`, `locale`, `perServerConcurrency`, `globalConcurrency`).
  - `secret_cleanup.attempts >= 0`.
- Integridad referencial: `profiles.identity_id -> identities.id` con borrado restringido.
- Integridad referencial añadida en etapa 4: `bookmarks.profile_id -> profiles.id` con borrado en cascada.
- Integridad referencial añadida en etapa 5: `transfers.profile_id -> profiles.id` con borrado restringido y `transfer_events.transfer_id -> transfers.id` con borrado en cascada.
- Integridad referencial añadida en etapa 8: `tunnel_configurations.profile_id -> profiles.id` con borrado en cascada.

## RF-18 · settings.locale

Admitir system y es, en, fr, it, pt, ht, qu, ay, yua, gn, ca, gl, de, nl, el, ru, uk. Usar system en altas, ausencias y lecturas inválidas. Conservar es histórico incluso cuando proceda del valor inicial indistinguible. Rechazar escrituras inválidas. La restricción afecta a key, por lo que se mantiene v4 sin migración. La región del dispositivo se resuelve en memoria.

La validación compartida vive en `lib/core/localization/languages.dart`. Una escritura no admitida produce ArgumentError. La lectura defensiva no reescribe el dato dañado. Ante un fallo de guardado la interfaz recupera la preferencia persistida. Las traducciones, formatos y nombres de idiomas no se almacenan en Drift.

El inventario de claves con respaldo temporal pertenece a las herramientas de validación. No se importa a SQLite. Agregar o revisar mensajes de un catálogo no afecta al esquema ni a las preferencias ya guardadas.
