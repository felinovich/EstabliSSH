# EstabliSSH

Cliente Flutter para explorar archivos locales y remotos, transferirlos por SFTP y administrar sesiones SSH. Cada dispositivo se conecta directamente al servidor elegido. Los perfiles y preferencias se guardan en el dispositivo.

EstabliSSH es una aplicación Flutter en desarrollo. El [registro de etapas](AGENTS.md) reúne la evidencia de implementación y las verificaciones pendientes.

## Estado de las etapas 1 a 10

La base ejecutable de la Etapa 1, la implementación principal de la Etapa 2 y el motor de sesiones SSH de la Etapa 3 están integrados. Flutter estable 3.50.3 y Dart 3.14.3 fueron utilizados con el SDK instalado.

Dependencias directas resueltas para la etapa:

- `fluent_ui` 4.18.2+1
- `yaru` 12.0.0
- `cupertino_ui` 1.1.8
- `material_ui` 1.14.0
- `flutter_riverpod` 3.5.0
- `go_router` 18.2.1
- `intl` 0.20.3
- `drift` 2.34.4
- `sqlite3_flutter_libs` 0.5.42
- `flutter_secure_storage` 9.2.4
- `file_picker` 10.2.4
- `dartssh2` 2.22.5

Implementado en Etapa 2:

- Base de datos local Drift/SQLite (`profiles`, `identities`, `known_hosts`, `settings`, `secret_cleanup`) con claves externas activadas.
- Repositorios y servicios para perfiles, identidades SSH, confianza de servidores y preferencias persistentes.
- Almacenamiento seguro con referencias opacas y limpieza compensatoria de secretos huérfanos.
- Vistas funcionales de conexiones, identidades SSH, servidores de confianza y configuración persistente.

Implementado en Etapa 3:

- Gestor de sesiones SSH concurrentes con estados explícitos (`connecting`, `verifyingIdentity`, `authenticating`, `connected`, `reconnecting`, `closing`, `error`).
- Integración de `dartssh2` mediante adaptador encapsulado y verificación de identidad del servidor previa a autenticación.
- Flujo de conexión basado en perfiles existentes, con contraseña almacenada o solicitada, claves privadas importadas y autenticación interactiva cuando el servidor la solicita.
- Pantalla adaptativa de sesiones (`/sessions`) con conexión, reconexión y desconexión por sesión.
- Pruebas unitarias del gestor de sesiones y prueba de integración preparada para OpenSSH vía variables de entorno.

Implementado en Etapa 4:

- Explorador dual local/remoto en la ruta `/files`, reutilizando sesiones SSH conectadas para abrir canales SFTP.
- Navegación con historial (atrás/adelante), subir directorio, refresco, filtrado local por nombre, ordenación y visibilidad de ocultos.
- Selección múltiple y operaciones de administración: crear carpeta, renombrar, mover y eliminar en local y remoto según capacidad.
- Representación de atributos (tipo, tamaño, fecha, permisos y destino de enlaces simbólicos cuando aplica).
- Marcadores persistentes en Drift (`bookmarks`) con migración a `schemaVersion = 2`.
- Pruebas unitarias para adaptador local y repositorio de marcadores, además de prueba de integración SFTP preparada para OpenSSH.

Implementado en Etapa 5:

- Cola de transferencias persistente en Drift con tablas `transfers` y `transfer_events` (migración a `schemaVersion = 3`).
- Motor de transferencias SFTP para subidas y descargas con archivos parciales `.establissh.part`, progreso por bytes confirmados, cancelación y reintento.
- Integración de encolado de transferencias desde el explorador (`/files`) y panel dedicado de cola (`/transfers`).

Implementado en Etapa 6:

- Canal de terminal SSH interactiva sobre sesión existente con apertura/cierre explícitos.
- Flujo de entrada/salida en tiempo real y redimensionado del pseudoterminal vía contrato `openShellSession`.
- Pantalla de terminal (`/terminal`) integrada en navegación.

Implementado en Etapa 7:

- Editor remoto de texto (`/editor`) con apertura por ruta, detección básica de binarios y guardado seguro por archivo temporal + rename.
- Verificación de conflicto por tamaño/fecha de modificación antes de guardar para evitar sobrescritura silenciosa.

Implementado en Etapa 8:

- Administración de túneles SSH en `/tunnels` con configuraciones persistentes en Drift (`tunnel_configurations`) y estados en memoria (`stopped`, `starting`, `active`, `stopping`, `interrupted`, `failed`).
- Soporte de túnel local, remoto y dinámico sobre sesiones SSH autenticadas existentes, sin crear conexiones duplicadas.
- Validaciones de seguridad de dirección y puerto, detección de duplicados activos y bloqueo de exposición externa sin consentimiento explícito.

Implementado en Etapa 9:

- Sincronización unidireccional en `/synchronization` para local→remoto y remoto→local con vista previa obligatoria.
- Planificación con exclusiones por patrón, detección de conflictos y clasificación de acciones sin escrituras durante la comparación.
- Ejecución mediante reutilización de la cola de transferencias existente (`TransferQueueManager`) con revalidación previa por evidencia.

Implementado en Etapa 10:

- Auditoría integral de arquitectura, seguridad y dependencias con correcciones de integración de etapas 8 y 9.
- Evidencia local ejecutada: `flutter analyze`, `flutter test`, `flutter test --coverage`, `flutter build macos --release`, `flutter build apk --release`, `flutter build ios --simulator` y `flutter build ios --release --no-codesign`.
- Pruebas de integración OpenSSH preparadas y ejecutadas como omitidas si faltan variables `ESTABLISSH_TEST_SSH_*`.

El identificador Android/iOS actual procede de la inicialización provisional de Flutter (`com.felmabit.establissh`) y no es una identificación definitiva de distribución.

## Identidad gráfica (Etapa 12.1)

La carpeta `assets/branding/` contiene los recursos oficiales de ejecución (logos, símbolos, icono y splash). Los originales preservados están en `assets/branding/originals/` y las variantes de distribución en `distribution/branding/`.

Automatización local:

```bash
dart run tool/branding/generate_brand_assets.dart
dart run tool/branding/generate_platform_icons.dart
dart run tool/branding/validate_brand_assets.dart
```

Notas:

- Estas herramientas requieren `python3` y `Pillow`.
- No se empaquetan `distribution/` ni `assets/branding/originals/` en Flutter.
- El inventario verificable de imágenes se genera en `distribution/branding/inventory.{json,csv,md}`.

## Mapa de lectura

Los agentes deben empezar por [AGENTS.md](AGENTS.md) y leer todos los documentos enlazados antes de trabajar.

| Documento | Contenido |
|---|---|
| [DESIGN.md](DESIGN.md) | Diseño, interacción y accesibilidad |
| [docs/01_requisitos_funcionales.md](docs/01_requisitos_funcionales.md) | Comportamiento y pruebas de aceptación |
| [docs/02_arquitectura_modulos.md](docs/02_arquitectura_modulos.md) | Dependencias y contratos internos |
| [docs/03_diccionario_datos.md](docs/03_diccionario_datos.md) | Persistencia, restricciones y migraciones |
| [docs/04_seguridad.md](docs/04_seguridad.md) | Confianza, secretos y límites de acceso |
| [docs/05_protocolos_y_transferencias.md](docs/05_protocolos_y_transferencias.md) | Sesiones, transferencias y recuperación |

## Preparar el entorno

1. Colocar los tres archivos raíz y la carpeta `docs/` junto a `pubspec.yaml`. Si el proyecto está vacío, conservar estos documentos al inicializarlo en la etapa 1. Usar `establissh` como nombre del paquete Dart y EstabliSSH como nombre visible. Definir los identificadores de distribución con el propietario antes de publicar.
2. Instalar [Flutter estable](https://docs.flutter.dev/install) con Dart y las herramientas del destino. Registrar la versión validada en la etapa 1. Conservar `pubspec.lock`.
3. Comprobar el entorno desde la raíz.

```bash
flutter --version
flutter doctor -v
flutter devices
```

| Destino | Entorno por preparar | Prueba específica |
|---|---|---|
| Windows | Windows, Visual Studio con herramientas de escritorio C++ | Ventanas, atajos y rutas con unidad |
| Linux | Linux, compilador, CMake, Ninja, GTK y servicio de secretos | Tema Yaru y almacén bloqueado |
| macOS | macOS, Xcode y permisos de red y archivos aplicables | Ventanas, Cmd y acceso a carpetas |
| iOS e iPadOS | macOS con Xcode, simuladores y dispositivos | Teclado, suspensión y ventana dividida en iPad |
| Android | SDK de Android y emulador o dispositivo | Selector de documentos y pérdida de autorización |

## Ejecutar y comprobar

Con el proyecto inicializado y las dependencias declaradas, ejecutar desde la raíz. El comando de generación corresponde a etapas con generadores configurados.

```bash
flutter pub get
dart run build_runner build
flutter analyze
flutter test
flutter run
```

Para pruebas de integración, seleccionar un dispositivo de `flutter devices` y ejecutar `flutter test integration_test -d ID_DISPOSITIVO` sustituyendo el identificador. Preparar un servidor OpenSSH desechable, una cuenta sin privilegios y una carpeta de prueba. Obtener su huella por un canal fiable antes de conectarse. Mantener contraseñas y claves fuera del repositorio.

## Comprobación manual al disponer de las funciones

Crear un perfil de prueba, comprobar la huella y abrir una carpeta con permisos de escritura. Subir un archivo pequeño, descargarlo con otro nombre y comparar los bytes. Abrir una terminal de la misma sesión, cerrarla y comprobar que el explorador sigue operativo. Desconectar y eliminar los datos temporales de prueba.

Si falla la conexión, distinguir red, identidad del servidor y autenticación. Si solo falla el explorador, comprobar que la cuenta tiene SFTP habilitado y acceso a la ruta. Ante una huella distinta, aplicar el [procedimiento de seguridad](docs/04_seguridad.md).

## Identidad y planificación

EstabliSSH (paquete Dart `establissh`) cuenta con el respaldo de Felmabit. El dominio oficial es [establissh.felmabit.com](https://establissh.felmabit.com/). El propietario confirmó la licencia principal del código propio como GNU General Public License v3.0 only (SPDX: `GPL-3.0-only`). La titularidad jurídica definitiva de derechos de autor permanece pendiente de confirmación documental. El identificador `com.felmabit.establissh` y la versión inicial `1.0.0+1` son propuestas sujetas a validación en las etapas 12 y 15.

- 11 — internacionalización y traducción
- 12 — identidad visual y comercial
- 13 — licenciamiento GPL-3.0-only y código abierto
- 14 — documentación legal y sitio web
- 15 — empaquetado, firma e instaladores
- 16 — actualizaciones y pruebas de distribución
- 17 — auditoría final y publicación

## Preparación de código abierto (etapa 13)

Se añadieron los archivos de preparación legal y comunitaria:

- `LICENSE`, `COPYING`, `COPYING.LESSER`
- `THIRD_PARTY_NOTICES.md`
- `CONTRIBUTING.md`, `CODE_OF_CONDUCT.md`, `SECURITY.md`
- `CHANGELOG.md`, `TRANSLATING.md`

Automatización de inventario de licencias:

```bash
python3 tool/generate_licensing_audit.py
```

Este comando regenera:

- `tool/licensing_audit.json` (inventario técnico completo)
- `THIRD_PARTY_NOTICES.md` (resumen de avisos de terceros)

La licencia principal `GPL-3.0-only` quedó confirmada por el propietario.
Continúan pendientes la confirmación documental de titularidad jurídica y la
revisión legal final de redistribución por plataforma.

Catálogos locales con español como base y respaldo · Español (es), English (en), Français (fr), Italiano (it), Português (pt), Kreyòl ayisyen (ht), Runasimi (qu), Aymar aru (ay), Maaya t'aan (yua), Avañe'ẽ (gn), Català (ca), Galego (gl), Deutsch (de), Nederlands (nl), Ελληνικά (el), Русский (ru), Українська (uk). Runasimi y Maaya t'aan son denominaciones provisionales. El código qu no fija una variante única. Separar carga técnica, traducciones disponibles y revisión humana. Consultar el seguimiento en [AGENTS](AGENTS.md).

Para comprobar recursos ejecutar `flutter gen-l10n`, `dart run tool/validate_localizations.dart` y `flutter test` tras resolver dependencias.

### Contribuir a las traducciones

1. Ejecutar `flutter pub get`. Editar los ARB UTF-8 de `lib/l10n`. Usar `app_es.arb` como plantilla de identificadores, descripciones, parámetros y tipos. Conservar los nombres de parámetros y las categorías ICU que requiere cada lengua, incluida `other`.
2. Para un idioma nuevo, registrar código y nombre propio en `lib/core/localization/languages.dart`, crear `app_CÓDIGO.arb` con su `@@locale` y comprobar la resolución regional. Verificar Widgets, Material, Yaru, Cupertino, Fluent e intl por separado.
3. Ante una traducción insegura, omitir la clave y documentar el respaldo en `tool/localization_fallbacks.json`. Retirarla del inventario al traducirla. Nunca rellenar huecos copiando la plantilla. Revisar en contexto con hablantes competentes, especialmente las advertencias de seguridad.
4. Ejecutar `flutter gen-l10n` y `dart run tool/validate_localizations.dart --details`. Revisar coincidencias con español y posibles claves sin uso. La comprobación ordinaria permite solo ausencias inventariadas. Usar `--strict` para exigir cobertura completa. Ejecutar `flutter analyze` y `flutter test`. Registrar cobertura y revisión en la sección 11 de [AGENTS](AGENTS.md).

Los textos se consultan sin red. El portugués usa formas brasileñas. Las referencias provisionales son quechua con predominio sureño sin variante uniforme, aymara central, maya yucateco y guaraní paraguayo. Confirmar las variantes y la terminología con las comunidades. El criollo haitiano tiene catálogo propio. Una región del sistema puede ajustar las cifras y fechas sin cambiar el texto base.

### Integración aislada

Usar exclusivamente un OpenSSH desechable con usuario sin privilegios y directorio dedicado. Configurar en el entorno de pruebas `ESTABLISSH_TEST_SSH_HOST`, `ESTABLISSH_TEST_SSH_USER`, `ESTABLISSH_TEST_SSH_PASSWORD`, `ESTABLISSH_TEST_SSH_REMOTE_DIR` y `ESTABLISSH_TEST_SSH_FINGERPRINT` (huella SHA256 de la clave del servidor obtenida por un canal independiente). `ESTABLISSH_TEST_SSH_PORT` usa 22 por defecto. No versionar estos valores. Ejecutar `flutter test integration_test -d macos` en un entorno con acceso de red autorizado. Comprobar que las pruebas se ejecutaron y que no aparecen como omitidas.

Para revisar la terminología, distinguir el perfil de conexión guardado, el servidor de destino y cada sesión abierta. Reservar «directorio» para la ruta técnica y «carpeta» para la navegación. Subir y descargar expresan la dirección de una transferencia desde el cliente. Distinguir los permisos del archivo, su propietario y su grupo. Diferenciar terminal, editor y túnel. No confundir clave privada, clave pública, huella digital, contraseña y frase de contraseña. En sincronización, explicar qué versiones entran en conflicto. Reconectar restablece la sesión y reanudar continúa una transferencia comprobada.

### Control de calidad de los catálogos

La prueba de catálogos ejecuta el modo estricto. La validación ordinaria permite documentar un respaldo temporal durante la preparación de una traducción. Para integrar el cambio se exige que todas las claves estén presentes. El informe de `--details` distingue ausencias, coincidencias con español o inglés y posibles cortes detectados por puntuación. Revisar cada observación en contexto. Una coincidencia técnica puede ser válida y una frase gramaticalmente incorrecta puede superar el análisis automático.

Al revisar los recursos de quechua, aymara, maya yucateco y guaraní, contrastar la variante, los préstamos técnicos y el vocabulario de seguridad antes de aprobarlos. Los borradores de los diecisiete catálogos necesitan revisión humana. Consultar la [matriz lingüística](AGENTS.md) antes de comunicar el nivel de soporte.
