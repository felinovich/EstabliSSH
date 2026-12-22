# EstabliSSH · Arquitectura y módulos

Una base de código Flutter reúne las seis experiencias de uso. La [guía de agentes](../AGENTS.md) contiene el árbol de directorios y el inventario de dependencias. Este documento define quién puede iniciar una operación, quién conserva su estado y quién libera sus recursos.

## Límites de las capas

```text
Vista → controlador Riverpod → caso de uso → contrato del dominio
                                               ↑
                         adaptador concreto de infraestructura
```

El dominio usa Dart y define entidades, errores y contratos. La aplicación coordina reglas y ciclos de vida. Los adaptadores traducen las respuestas externas. La presentación observa estados inmutables y envía intenciones. La composición en `app/` vincula contratos con implementaciones reales o de prueba. Mantener los objetos de DartSSH2, Drift y Xterm3 fuera del dominio.

## Contratos y responsabilidades

| Módulo | Contrato | Operaciones y resultados |
|---|---|---|
| connections | ConnectionProfiles | Validar, guardar, consultar y eliminar perfiles por ID |
| ssh_keys | CredentialStore | Resolver una referencia solo durante la autenticación, guardar o retirar secretos |
| known_hosts | HostTrust | Evaluar destino y clave. Devolver conocida, desconocida, cambiada o revocada |
| sessions | SshSessionManager | Abrir y cerrar sesiones, adquirir canales y observar cambios por ID |
| local_files | LocalFileSystem | Solicitar acceso, enumerar, leer, escribir y comprobar permisos efectivos |
| remote_files | SftpGateway | Enumerar atributos, operar por flujos, consultar capacidades y modificar rutas |
| transfers | TransferQueue | Encolar, observar, cancelar, conciliar y reintentar trabajos |
| terminal | TerminalSession | Mantener entrada, salida, dimensiones y fin de canal |
| editor | RemoteEditor | Conservar versión base y cambios, validar y solicitar guardado |
| tunnels | TunnelManager | Validar, iniciar, enumerar y detener enlaces propios de una sesión |
| synchronization | SyncPlanner | Comparar instantáneas, producir un plan y convertir acciones aprobadas en tareas |
| settings | Preferences | Guardar tema, idioma y límites de concurrencia |

Los nombres representan contratos internos. Conservar una única definición por contrato. Las dependencias entre funcionalidades pasan por interfaces. Mantener en `core/` solo infraestructura y tipos compartidos por varias funcionalidades.

### Estado de la base implementada

La Etapa 1 contiene composición Riverpod en `app/`, detección centralizada de plataforma, capacidades de ventana y enrutamiento con `go_router`.

La Etapa 2 añade:

- `core/database`: `AppDatabase` con esquema v1 y migración inicial.
- `core/security`: `CredentialStore` sobre `flutter_secure_storage` y referencias opacas.
- `features/connections`: entidad de perfil, repositorio Drift, validador y servicio de consistencia SQLite/secretos.
- `features/ssh_keys`: entidad de identidad, repositorio Drift e importación con `dartssh2`.
- `features/known_hosts`: repositorio local de confianza y evaluación de estados (desconocido, confiable, cambiado, revocado).
- `features/settings`: preferencias persistentes y tema/idioma recuperados al iniciar.

La Etapa 3 añade:

- `features/sessions/domain`: contratos y modelos de sesión SSH con estados explícitos y callbacks de decisión segura (confianza de host y autenticación interactiva).
- `features/sessions/data`: `DartSshConnectionFactory` y `DartSshSessionManager` como encapsulación de `dartssh2`, manteniendo objetos externos fuera de presentación y dominio.
- `features/sessions/presentation`: vista `/sessions` para conectar, reconectar y cerrar sesiones concurrentes desde perfiles existentes.
- Integración de los nuevos proveedores en `app/providers.dart` con ciclo de vida controlado (`dispose`) para cerrar conexiones activas al liberar el contenedor.

La Etapa 4 añade:

- `core/filesystem`: entidades compartidas (`FileEntry`, `DirectoryListing`, opciones de listado, capacidades y marcadores).
- `features/local_files`: contrato `LocalFileSystem`, adaptador `dart:io` y vista de exploración local.
- `features/remote_files`: contrato `RemoteFileSystem` y adaptador SFTP sobre sesiones SSH existentes.
- `features/sessions`: extensión del contrato con `withSftpClient` para abrir/cerrar canales SFTP por operación sin crear una segunda conexión SSH.
- Persistencia de marcadores con Drift (`DriftFileBookmarksRepository`) y composición en proveedores Riverpod.

La Etapa 5 añade:

- `features/transfers/domain`: entidad de tarea de transferencia y estados persistentes (`TransferTask`, `TransferState`).
- `features/transfers/data`: `DriftTransferTasksRepository` para cola persistente y progreso.
- `features/transfers/application`: `TransferQueueManager` para encolado, ejecución, cancelación y reintento.
- `features/transfers/presentation`: vista `/transfers` para seguimiento operativo.

La Etapa 6 añade:

- Extensión del contrato de conexión SSH con `openShell()` y `SshShellSession`.
- Extensión del contrato `SshSessionManager` con `openShellSession`.
- `features/terminal/presentation`: vista `/terminal` para interacción con el canal shell.

La Etapa 7 añade:

- Extensión del contrato SFTP con lectura/escritura de archivos (`readFileBytes`, `readFileStream`, `writeFileBytes`, `writeFileStream`).
- `features/editor/presentation`: vista `/editor` para edición remota de texto con guardado seguro por temporal.

La Etapa 8 añade:

- `features/tunnels/domain`: entidades de configuración, capacidades, estado y sesión de túnel, más contratos `TunnelManager` y repositorio de configuraciones.
- `features/tunnels/data`: persistencia Drift de configuraciones (`DriftTunnelConfigurationsRepository`) y migración de base de datos a schema v4.
- `features/tunnels/application`: `TunnelService` para validación, control de ciclo de vida y coordinación con sesiones SSH.
- `features/tunnels/presentation`: vista `/tunnels` para CRUD de configuraciones e inicio/detención por sesión conectada.
- `features/sessions`: extensión del contrato para abrir túneles locales/remotos/dinámicos sobre la sesión ya autenticada.

La Etapa 9 añade:

- `features/synchronization/domain`: modelos de configuración, plan, acciones, conflictos y resultado de sincronización.
- `features/synchronization/application`: `SyncService` para enumeración, comparación, planificación y ejecución con revalidación previa.
- `features/synchronization/presentation`: vista `/synchronization` con vista previa editable antes de confirmar.
- `features/transfers`: extensión de `TransferQueueManager` para recibir operaciones planificadas (`enqueuePlannedTransfers`) sin duplicar motor de transferencias.

## Composición y propiedad

1. Inicializar Flutter, resolver capacidades locales y preparar base de datos y migraciones. Si el almacén seguro está bloqueado, habilitar el modo en memoria.
2. Crear el ámbito raíz de Riverpod y una única instancia de administrador de sesiones y cola por proceso. Conciliar tareas antes de activar nuevas escrituras.
3. Resolver la raíz visual según [DESIGN.md](../DESIGN.md). Compartir el catálogo de rutas de `go_router` y adaptar transiciones y contenedores.
4. Asociar controladores a identificadores de sesión, pestaña o tarea. Mantener selecciones locales en la vista. Al navegar, descartar respuestas tardías mediante una generación de consulta por panel.
5. La sesión posee el transporte. Cada consumidor libera sus canales. La cola mantiene las tareas al desmontar una pantalla. Al salir, dejar de aceptar tareas, persistir puntos de recuperación y cerrar recursos en orden inverso a su adquisición.

| Ruta lógica propuesta | Condición |
|---|---|
| `/connections` | Entrada inicial |
| `/sessions/:id` | Resolver sesión en memoria. Si expiró, ofrecer reconectar |
| `/sessions/:id/terminal/:tab` | Requiere canal disponible y pestaña de esa sesión |
| `/transfers` | Accesible incluso con sesiones cerradas |
| `/keys`, `/known-hosts`, `/settings` | Administración local |

Utilizar identificadores opacos. Evitar rutas de archivo, credenciales y valores introducidos en la terminal en la navegación.

## Ejemplo de coordinación

En RF-09 el explorador entrega origen, destino y sentido. El caso de uso valida permisos y colisiones, crea la tarea en Drift y devuelve su ID. La cola reserva capacidad y solicita un canal. Los adaptadores mueven bloques según el [protocolo de transferencia](05_protocolos_y_transferencias.md). Los paneles observan progreso limitado y actualizan únicamente las carpetas afectadas tras confirmar la escritura.

## Errores y límites de prueba

Traducir excepciones a una categoría estable, operación, posibilidad de reintento y código de diagnóstico filtrado. Distinguir acceso local revocado, identidad cambiada, autenticación rechazada, permiso remoto, desconexión, conflicto, espacio insuficiente y capacidad ausente. La vista localiza los mensajes. Probar casos de uso con reloj y adaptadores sustituibles, vistas con proveedores de prueba y adaptadores reales con OpenSSH aislado. Simular respuestas desordenadas y cierres simultáneos.

## RF-17 a RF-21

Drift alimenta appPreferencesProvider y localeCodeProvider. Resolver selección manual, lista ordenada del sistema por variante e idioma base y finalmente español. Cada raíz consume el mismo catálogo ARB generado y delegados con respaldo individual para Material, Cupertino, Widgets y Fluent. Yaru comparte Material. Mantener estables ProviderScope, router y servicios. Para ampliar idiomas registrar código y nombre nativo, traducir app_es.arb en app_CÓDIGO.arb, revisar ICU y datos intl, regenerar, validar y ampliar pruebas por raíz.

En `lib/core/localization`, `languages.dart` registra idiomas, `locale.dart` resuelve la preferencia y los delegados, `formatters.dart` expone formatos a la vista y `diagnostics.dart` convierte códigos en mensajes. El dominio conserva sus contratos Dart. La opción `flutter.generate` y `l10n.yaml` generan en `lib/l10n` la interfaz AppLocalizations y una implementación por idioma a partir de los 17 ARB. La plantilla y primera preferencia son es. Las claves omitidas heredan el texto de la plantilla durante la generación.

Las raíces observan Riverpod. SpanishFallback conserva el tipo del delegado original y consulta isSupported antes de cargar GlobalMaterialLocalizations de material_ui, GlobalWidgetsLocalizations, GlobalCupertinoLocalizations de cupertino_ui o FluentLocalizations de fluent_ui. Yaru utiliza los recursos Material. El respaldo se decide para cada delegado independientemente del catálogo de EstabliSSH. Los componentes nativos externos pueden conservar el idioma del dispositivo.

Con las versiones resueltas, ht, qu, ay, yua y gn usan recursos españoles en Widgets, Material, Cupertino y Fluent, y formatos españoles de intl para números y fechas. En gl solo Fluent requiere ese respaldo. La selección de EstabliSSH permanece en el idioma solicitado. Al actualizar las bibliotecas, revisar las aserciones de compatibilidad en `test/localization_test.dart` y confirmar qué recursos ofrece cada delegado.
