# AGENTS.md — EstabliSSH · Cliente multiplataforma SSH/SFTP

## 0. Lectura obligatoria para todos los agentes de EstabliSSH

Antes de planificar, implementar, revisar o retomar cualquier etapa, leer este archivo y los siete documentos siguientes en su versión vigente. Aplicar sus reglas al código, las pruebas y la revisión. Al retomar trabajo, consultar también la tabla de avance y los cambios locales.

| Documento | Materia que regula |
|---|---|
| [README.md](README.md) | Preparación, ejecución y verificación |
| [DESIGN.md](DESIGN.md) | Diseño, interacción y accesibilidad |
| [docs/01_requisitos_funcionales.md](docs/01_requisitos_funcionales.md) | Comportamiento y pruebas de aceptación |
| [docs/02_arquitectura_modulos.md](docs/02_arquitectura_modulos.md) | Dependencias y contratos internos |
| [docs/03_diccionario_datos.md](docs/03_diccionario_datos.md) | Persistencia, restricciones y migraciones |
| [docs/04_seguridad.md](docs/04_seguridad.md) | Confianza, secretos y límites de acceso |
| [docs/05_protocolos_y_transferencias.md](docs/05_protocolos_y_transferencias.md) | Sesiones, transferencias y recuperación |

Este archivo rige las etapas, el alcance y la entrega. Cada documento regula su materia. Vincular los cambios con los identificadores RF y sus pruebas. Ante discrepancias, respetar las decisiones explícitas del usuario y conservar las garantías de seguridad. Registrar el conflicto y resolverlo antes de modificar la parte afectada. Si falta un archivo, informar su ruta y continuar solo con el trabajo independiente.

Al cerrar cada etapa, actualizar en el mismo cambio las referencias afectadas por decisiones de diseño, datos, dependencias o comportamiento. Revisar los enlaces relativos. Indicar en el informe qué documentos se consultaron, cuáles cambiaron y qué requisitos se probaron. Mantener el avance únicamente en la sección 11. Una especificación escrita nunca acredita implementación.

## 1. Propósito y alcance

Este archivo establece las instrucciones obligatorias para los agentes de desarrollo del proyecto Flutter. Es la referencia inicial para arquitectura, dependencias, diseño, seguridad, calidad y ejecución por etapas.

Construir una aplicación original de administración remota de servidores que combine:

- Gestor de perfiles de conexión SSH.
- Explorador de archivos locales y remotos mediante SFTP.
- Motor de transferencias con cola, progreso, cancelación y reanudación cuando sea segura.
- Terminal SSH interactiva con sesiones y pestañas independientes.
- Editor de archivos de texto remotos.
- Gestión de identidades, claves SSH y confianza en servidores.
- Túneles SSH y sincronización de directorios.

La aplicación debe ofrecer una experiencia coherente con cada sistema operativo, con identidad propia. No reproducir interfaces, marcas, recursos gráficos ni textos de productos comerciales existentes.

### 1.1 Plataformas

| Plataforma | Sistema de diseño obligatorio |
|---|---|
| Windows | `fluent_ui` |
| Linux | `yaru` |
| macOS | `cupertino_ui` |
| iOS | `cupertino_ui` |
| iPadOS | `cupertino_ui` |
| Android | `material_ui` |

iPadOS comparte el destino de compilación de iOS, pero exige una experiencia diferenciada para tabletas.

El cliente se conectará directamente al servidor SSH/SFTP. No se necesita un servicio centralizado, inicio de sesión de la aplicación, servicio intermediario, API REST ni base de datos remota. No introducirlos sin autorización.

La versión web, FTP, FTPS, SCP, WebDAV, S3, sincronización en la nube y funciones de administración remota mediante privilegios elevados quedan fuera del alcance inicial. Su incorporación exigirá una etapa aprobada y una evaluación de seguridad. No simular soporte para protocolos que no estén implementados.

## 2. Reglas obligatorias para el agente

1. Leer este archivo, el estado real del repositorio y sus instrucciones adicionales antes de modificar código.
2. Ejecutar únicamente la etapa solicitada. No comenzar etapas posteriores automáticamente.
3. Si existe código, conservar el trabajo válido; identificar cambios ajenos y no revertirlos.
4. No modificar contratos, arquitectura, plataformas, dependencias acordadas ni criterios de seguridad sin justificación y autorización cuando el cambio sea sustancial.
5. Implementar soluciones completas, sin datos ficticios en producción, rutas simuladas, marcadores pendientes ni dependencias sin uso. Los dobles de prueba pertenecen exclusivamente a las pruebas.
6. Mantener una sola lógica funcional; evitar duplicaciones por sistema operativo.
7. No almacenar contraseñas, claves privadas, frases de contraseña ni credenciales en texto plano, registros, archivos de prueba versionados o repositorios.
8. Nunca desactivar la verificación de identidad del servidor SSH para facilitar una conexión.
9. No ejecutar acciones destructivas fuera del ámbito de la tarea, realizar publicaciones, modificar infraestructura real, generar certificados de distribución ni crear confirmaciones o envíos remotos de Git sin solicitud expresa.
10. Escribir documentación y reportes en español. Localizar los mensajes visibles con español como idioma principal y de respaldo. Usar identificadores de código consistentes en inglés técnico, propios de Dart y de las dependencias.
11. Priorizar corrección, seguridad, accesibilidad, mantenibilidad y rendimiento sobre cantidad de código generado.
12. No afirmar que una prueba, compilación, plataforma o auditoría fue aprobada si no se ejecutó realmente. Registrar los bloqueos con claridad.

## 3. Arquitectura

### 3.1 Principios

Aplicar arquitectura limpia y organización por funcionalidades (Clean Architecture + Feature-First).

- **Dominio:** entidades inmutables, reglas, interfaces de repositorios, errores tipados y contratos de servicios. Solo Dart; sin dependencias de Flutter, Riverpod, Drift o paquetes de interfaz.
- **Aplicación:** casos de uso, coordinación de operaciones, estados de larga duración, políticas de transferencia y control de sesiones. Depende del dominio y de sus contratos, no de las implementaciones de infraestructura ni de las interfaces gráficas.
- **Datos e infraestructura:** implementaciones concretas de repositorios, almacenamiento local, adaptadores de SSH/SFTP, integración con archivos, reloj, conectividad y capacidades del sistema operativo.
- **Presentación:** pantallas, controladores de presentación Riverpod, componentes adaptativos y traducción de errores a mensajes de usuario.
- **Composición:** registro de dependencias en el punto de entrada y proveedores Riverpod. Las implementaciones se inyectan mediante contratos.

Dirección de dependencias: presentación y datos dependen de aplicación/dominio, nunca al revés. El dominio de una funcionalidad no puede importar la presentación o infraestructura de otra; las dependencias transversales se resuelven mediante contratos explícitos. Evitar referencias circulares, proveedores globales mutables fuera de su ámbito y clases que acumulen responsabilidades.

El acceso SSH, SFTP, almacenamiento seguro y manejo de archivos locales solo puede realizarse mediante sus respectivos adaptadores. Las vistas no establecerán conexiones ni manipularán directamente archivos o credenciales.

### 3.2 Organización propuesta

Adaptar los nombres si el repositorio ya contiene una organización equivalente; no mover archivos por simple preferencia estética.

```text
lib/
├── main.dart
├── app/
│   ├── bootstrap.dart
│   ├── adaptive_app.dart
│   ├── providers.dart
│   └── routing/
├── core/
│   ├── errors/
│   ├── platform/
│   ├── security/
│   ├── network/
│   ├── database/
│   ├── filesystem/
│   ├── localization/
│   ├── logging/
│   └── ui/
│       ├── adaptive/
│       ├── platforms/
│       │   ├── windows/
│       │   ├── linux/
│       │   ├── macos/
│       │   ├── ios/
│       │   └── android/
│       ├── shared/
│       └── theme/
├── features/
│   ├── connections/
│   ├── ssh_keys/
│   ├── known_hosts/
│   ├── sessions/
│   ├── local_files/
│   ├── remote_files/
│   ├── transfers/
│   ├── terminal/
│   ├── editor/
│   ├── tunnels/
│   ├── synchronization/
│   └── settings/
└── l10n/
test/
integration_test/
windows/
linux/
macos/
ios/
android/
```

Cada funcionalidad tendrá, cuando corresponda:

```text
features/<feature>/
├── domain/
│   ├── entities/
│   ├── repositories/
│   └── services/
├── application/
│   ├── use_cases/
│   └── state/
├── data/
│   ├── repositories/
│   ├── adapters/
│   └── models/
└── presentation/
    ├── providers/
    ├── pages/
    └── widgets/
```

No crear directorios vacíos ni clases abstractas que no resuelvan una necesidad efectiva.

### 3.3 Contratos funcionales mínimos

Definir interfaces y entidades según el uso real. Como referencia:

- `ConnectionProfile`: identidad local, alias, servidor, puerto, usuario, método de autenticación, referencia de credencial y preferencias de conexión.
- `CredentialStore`: lectura, escritura y eliminación segura de secretos.
- `KnownHostsRepository`: confianza de servidores por destino efectivo, algoritmo y clave o huella verificable.
- `SshSessionManager`: ciclo de vida, autenticación, canales, reconexión y cierre de sesiones.
- `SftpGateway`: listado, información, lectura/escritura por flujos, renombrado, eliminación, permisos y operaciones admitidas por el servidor.
- `LocalFileSystem`: acceso local nativo, selección, autorización y operaciones sobre archivos.
- `TransferQueue`: persistencia, planificación, progreso, cancelación, reanudación y recuperación.
- `TerminalSession`: entrada, salida, dimensiones de terminal y ciclo de vida.
- `RemoteEditor`: apertura, control de cambios y guardado seguro.
- `TunnelManager`: ciclo de vida y restricciones de túneles.
- `SyncPlanner`: comparación y plan de sincronización previo a cualquier modificación.

Estos son contratos conceptuales: los nombres finales pueden adecuarse a las convenciones del proyecto, manteniendo sus responsabilidades y límites.

## 4. Dependencias y herramientas

### 4.1 Dependencias principales

| Paquete | Responsabilidad |
|---|---|
| `fluent_ui` | Diseño para Windows, con raíz Fluent y controles acordes. |
| `yaru` | Diseño para Linux, particularmente Ubuntu/GNOME. Integrar con la raíz y temas Material requeridos por Yaru. |
| `cupertino_ui` | Diseño para macOS, iOS e iPadOS. Es la única biblioteca Cupertino adoptada. |
| `material_ui` | Diseño Material para Android y soporte de componentes que requiera Yaru. |
| `flutter_riverpod` | Estado, composición, dependencias inyectables y controladores de presentación. |
| `go_router` | Definiciones de navegación compartidas y rutas cuando sean compatibles con las raíces elegidas. |
| `dartssh2` | Motor SSH y SFTP, autenticación, canales, terminal y túneles admitidos. |
| `xterm3` | Emulador de terminal, entrada/salida, dimensiones y representación de terminal. |
| `drift` | Persistencia SQLite local de metadatos, configuraciones, cola e historial. |
| `flutter_secure_storage` | Custodia de credenciales y claves privadas mediante mecanismos seguros de la plataforma. |
| `file_picker` | Selección autorizada de archivos, directorios y claves. |
| `desktop_drop` | Recepción de archivos mediante arrastrar y soltar cuando la plataforma lo admita. |
| `window_manager` | Operaciones de ventana únicamente en plataformas de escritorio compatibles. |
| `path` | Operaciones de rutas locales; usar contexto POSIX explícito para rutas SFTP. |
| `path_provider` | Directorios de datos, caché y archivos temporales permitidos por la plataforma. |
| `freezed_annotation` | Modelos inmutables y uniones discriminadas cuando aporten valor. |
| `json_annotation` | Conversión JSON para metadatos o exportaciones no sensibles, cuando proceda. |
| `flutter_localizations` (SDK) e `intl` | Internacionalización, fechas, números y mensajes localizados. |

Para SQLite, seleccionar el mecanismo de apertura nativa recomendado por la versión de Drift resuelta, incluyendo las dependencias de soporte que resulten necesarias. No imponer una dependencia obsoleta solo por costumbre.

Evaluar `flutter_code_editor` para el módulo editor antes de incorporarlo. Debe ser compatible con las cinco compilaciones objetivo y las cuatro familias de diseño; si depende de un contexto Material, encapsular el editor o usar una alternativa propia fundamentada. No adoptarlo si obliga a sustituir las raíces visuales acordadas.

### 4.2 Herramientas de desarrollo

- `flutter_test` e `integration_test` del SDK: pruebas unitarias, de componentes e integración.
- `flutter_lints`: reglas de análisis y estilo, complementadas por reglas internas necesarias.
- `mocktail`: dobles de prueba, solo como dependencia de desarrollo si se requiere.
- `build_runner`, `drift_dev`, `freezed`, `json_serializable`: generación de código.
- Servidor OpenSSH aislado y desechable, preferentemente mediante contenedor en el entorno de pruebas. Usar datos y claves exclusivamente de prueba.

### 4.3 Política de dependencias

La etapa 1 debe comprobar las versiones publicadas, las restricciones Flutter/Dart, la resolución transitiva conjunta y las plataformas realmente admitidas de cada dependencia. No utilizar versiones inventadas ni fijar versiones desactualizadas sin necesidad.

- Seleccionar una versión estable de Flutter compatible con el conjunto resuelto y registrarla junto a la versión de Dart.
- Declarar restricciones compatibles explícitas en `pubspec.yaml` y versionar `pubspec.lock` por tratarse de una aplicación.
- Resolver dependencias con `flutter pub get`; revisar `flutter pub deps` y `flutter pub outdated`. No usar `dependency_overrides` como solución permanente a conflictos.
- Verificar licencias, actividad de mantenimiento, seguridad y avisos de redistribución de código, fuentes e iconos. Yaru tiene obligaciones de licenciamiento que deben revisarse.
- No incorporar `cupertino_native`, `macos_ui`, librerías alternativas de gestión de estado ni otra biblioteca de diseño sin aprobación expresa.
- No introducir GetX, soluciones paralelas de navegación ni almacenamiento inseguro de secretos.
- Usar las bibliotecas oficiales `material_ui` y `cupertino_ui`; verificar los imports e incompatibilidades antes de migrar código que aún dependa de los paquetes de diseño incluidos en el SDK.
- Si un paquete no soporta una plataforma, encapsularlo y no invocarlo allí. Si continúa impidiendo resolver o compilar todo el proyecto, considerar una separación mínima de adaptadores en paquetes internos o una alternativa aprobada; nunca ocultar el bloqueo.
- Documentar toda nueva dependencia, su necesidad y su impacto.

### 4.4 Referencias técnicas oficiales

Consultar la documentación de la versión efectivamente resuelta, no asumir que una API de ejemplo es estable:

- Flutter: https://docs.flutter.dev/
- DartSSH2: https://pub.dev/packages/dartssh2
- Xterm3: https://pub.dev/packages/xterm3
- Fluent UI: https://pub.dev/packages/fluent_ui
- Yaru: https://pub.dev/packages/yaru
- Cupertino UI: https://pub.dev/packages/cupertino_ui
- Material UI: https://pub.dev/packages/material_ui
- Riverpod: https://riverpod.dev/
- GoRouter: https://pub.dev/packages/go_router
- Drift: https://drift.simonbinder.eu/
- Flutter Secure Storage: https://pub.dev/packages/flutter_secure_storage
- OpenSSH: https://www.openssh.com/

Las referencias son puntos de consulta, no certifican que todas las versiones sean compatibles entre sí. Verificar compilaciones y comportamiento real antes de declarar soporte.

## 5. Sistema de presentación adaptativo

### 5.1 Raíz visual

Detectar el sistema operativo real en el arranque mediante una abstracción de plataforma inyectable y verificable. Resolver una sola raíz de aplicación para cada ejecución:

- Windows: raíz `FluentApp` y tema Fluent.
- Linux: raíz Material y configuración Yaru según su API vigente.
- macOS, iOS e iPadOS: raíz `CupertinoApp` y tema Cupertino, usando exclusivamente `cupertino_ui` para los componentes propios de Apple.
- Android: raíz `MaterialApp` y tema Material.

Utilizar las variantes de enrutamiento declarativo y los delegados de localización adecuados a cada raíz. Integrar `go_router` tras verificar sus API y las transiciones por plataforma; conservar un catálogo de rutas compartido y aislar cualquier adaptación necesaria. No anidar aplicaciones completas para mezclar sistemas de diseño. Un componente especializado puede requerir un contexto local específico; debe estar encapsulado, sin alterar la raíz visual.

Las bibliotecas elegidas dibujan controles de apariencia nativa con Flutter. No prometer controles del sistema operativo reales. En Linux, Yaru constituye la política visual del proyecto y no una reproducción universal del diseño de todas las distribuciones.

### 5.2 Componentes adaptativos

Crear adaptadores para elementos que realmente difieran: aplicación raíz, andamiaje de pantalla, botón, diálogo, entrada de texto, menú contextual, navegación, pestañas, barra de herramientas, indicador de progreso e interruptor.

Compartir mediante componentes neutrales de Flutter la lógica visual compleja que no requiera duplicación: explorador, tabla virtualizada, cola, terminal, editor y paneles redimensionables. Separar sus acciones y modelos visuales de la implementación por plataforma.

No intentar reproducir toda la API de cada biblioteca bajo una capa genérica. Exponer contratos pequeños e intencionales, con extensiones específicas solo cuando sean necesarias. Los imports de diseño deberán estar confinados a las raíces y adaptadores correspondientes o a componentes justificados.

### 5.3 Diseño y adaptación

- Identidad visual original, sobria y orientada a productividad.
- Temas claro y oscuro, con seguimiento de la preferencia del sistema y opción manual.
- Colores semánticos, tipografía de sistema, espaciado coherente y contraste suficiente. No depender solo del color para estados o alertas.
- Utilizar restricciones reales de la ventana, tamaño de contenido y modalidad de entrada, no pulgadas físicas ni un único punto de corte basado en sistema operativo.
- Escritorio y pantallas amplias: navegación lateral, pestañas de sesiones y paneles local/remoto redimensionables; cola de transferencias visible o plegable.
- Pantallas reducidas: explorador de un panel, selector local/remoto, navegación de profundidad y acceso visible a transferencias. En tabletas y ventanas grandes se permite el modo dual.
- En macOS: respetar menús, navegación de teclado, atajos y ventanas de escritorio, utilizando los controles Cupertino y componentes compartidos necesarios.
- En iPadOS: respetar cambios de orientación, pantalla dividida y teclado externo. En móviles: áreas seguras, teclado virtual, permisos y gestos.
- Permitir seleccionar, abrir, renombrar, copiar, mover, eliminar y transferir con menús y teclado cuando proceda. Adaptar atajos Cmd/Ctrl y evitar interferencias con los atajos y secuencias de la terminal.
- Arrastrar y soltar es una mejora opcional por plataforma; siempre habrá botones y acciones equivalentes.
- Componentes accesibles, foco visible, etiquetas semánticas, texto escalable, navegación por teclado y respeto a reducción de movimiento.
- No usar imágenes decorativas para listar archivos. Usar iconografía semántica y adecuadamente licenciada.
- No ocultar errores de diseño con desplazamientos innecesarios: verificar tamaños estrechos, fuentes ampliadas, ventanas redimensionadas y textos largos.

### 5.4 Navegación y estados

Rutas iniciales: conexiones, espacio de trabajo de sesión, claves SSH, servidores de confianza, transferencias y configuración. El editor y la terminal podrán presentarse como pestañas o rutas subordinadas según el dispositivo.

Riverpod será la única gestión de estado. Separar los estados efímeros de pantalla de las conexiones y transferencias persistentes. Administrar el ciclo de vida de los proveedores para evitar que cerrar una pantalla interrumpa una transferencia o desconecte una sesión activa.

Las rutas no incluirán credenciales ni información sensible. Mantener una identidad estable por sesión, no usar únicamente el servidor como identificador de pestaña.

## 6. Persistencia local y secretos

Usar Drift para metadatos y Flutter Secure Storage para secretos. La base de datos no se considera por sí sola almacenamiento cifrado.

Entidades persistentes sugeridas:

| Entidad | Datos permitidos |
|---|---|
| Perfiles de conexión | Alias, servidor, puerto, usuario, opciones y referencias opacas a secretos. |
| Identidades SSH | Identificador, nombre, algoritmo, clave pública y referencia segura de clave privada si existe. |
| Servidores de confianza | Destino, algoritmo, clave pública/huella y fechas de aprobación. |
| Transferencias | Rutas autorizadas, dirección, tamaño, estado, progreso, identidad de servidor y metadatos necesarios para recuperación. |
| Historial | Resumen de resultados, sin contraseñas ni contenido de terminal. |
| Marcadores | Referencias a perfiles y rutas. |
| Configuración | Tema, idioma, concurrencia y preferencias no sensibles. |

Requisitos:

- Esquema versionado, migraciones probadas y transacciones para cambios consistentes.
- Acciones compensatorias si una escritura en almacenamiento seguro falla tras persistir metadatos, o al contrario.
- Eliminar secretos huérfanos al borrar perfiles o identidades de forma controlada.
- No guardar frases de contraseña por defecto. La persistencia de cualquier credencial requiere una elección explícita.
- Los registros, archivos temporales y preferencias no expondrán secretos. Las rutas y nombres de servidores también pueden ser datos privados; minimizar su registro y exportación.
- No realizar copias de seguridad de secretos en texto plano ni sincronizarlos en la nube.
- Comprobar disponibilidades reales del almacén seguro, incluidos servicios de claves de Linux. Si falla, permitir autenticación solo en memoria o informar la limitación, nunca degradar a almacenamiento plano.
- Al importar claves se debe evitar crear copias intermedias sin protección. No prometer borrado seguro ni puesta a cero de memoria que Dart o el sistema operativo no puedan garantizar.

## 7. Seguridad SSH y SFTP

### 7.1 Autenticación e identidad del servidor

- Contraseña solicitada al usuario o recuperada mediante referencia segura.
- Claves privadas compatibles con la versión de DartSSH2, incluyendo claves cifradas cuando estén admitidas.
- Autenticación interactiva cuando el servidor y el motor la soporten; no simular mecanismos ausentes.
- Preferir algoritmos criptográficos modernos conforme a la compatibilidad confirmada de DartSSH2 y OpenSSH. No implementar criptografía propia ni habilitar algoritmos obsoletos por defecto.
- Validar servidor, puerto, usuario y parámetros antes de establecer la conexión.
- Verificar la firma e identidad del servidor. Para un servidor desconocido, mostrar destino, algoritmo y huella SHA-256; obtener aprobación explícita tras recomendar comprobación por un canal independiente.
- Si cambia una clave previamente aceptada, bloquear la conexión y explicar el conflicto. Reemplazar confianza requiere volver a verificar la identidad y una acción separada y deliberada.
- Asociar la confianza al destino efectivo y al puerto, incluido el salto a través de intermediarios si se incorpora. No confiar automáticamente en otros servidores por compartir una clave o alias.
- Prohibir callbacks que acepten todas las claves, verificación deshabilitada y opciones equivalentes también en compilaciones de desarrollo. Las pruebas usarán claves conocidas y aisladas.
- Aplicar tiempos máximos de conexión, negociación y operaciones; cancelación, límites de intentos y espera creciente. No reintentar indefinidamente fallos de autenticación.
- Cada sesión cerrará de manera explícita clientes, canales y suscripciones cuando corresponda.

### 7.2 Administración segura de archivos

El explorador debe consultar los atributos que el servidor realmente proporcione. No deducir permisos inexistentes ni representar operaciones denegadas como exitosas.

- Tratar todas las rutas remotas como POSIX aunque el cliente sea Windows. Mantener rutas locales con sus reglas propias.
- Evitar concatenaciones de comandos de consola con nombres de archivos. Usar operaciones SFTP para gestionar archivos.
- Validar destinos locales, nombres reservados de Windows, separadores, rutas absolutas y secuencias de navegación fuera de la carpeta autorizada. Resolver colisiones y diferencias de sensibilidad a mayúsculas.
- Identificar enlaces simbólicos sin seguirlos para operaciones recursivas por defecto; evitar ciclos, escapes de carpetas y sobrescrituras indirectas. Revisar cambios de destino antes de una escritura destructiva.
- Pedir confirmación para sobrescritura, eliminación masiva, eliminación recursiva y sincronización con borrado.
- No ejecutar sudo, comandos de shell ni escaladas de privilegios implícitas para suplir limitaciones SFTP.
- Las funciones de permisos, propiedad, enlaces y renombrado se habilitarán según capacidad real y autorización del servidor.

### 7.3 Terminal y túneles

El emulador es una interfaz sobre una sesión SSH con pseudoterminal; no es un motor de conexión.

- Gestionar flujos de entrada/salida sin perder caracteres multibyte UTF-8 fragmentados ni saturar la interfaz.
- Actualizar dimensiones de pseudoterminal al cambiar el tamaño de la vista. Controlar salida, desplazamiento, selección, pegado, interrupciones y cierre.
- Prevenir ejecución involuntaria de texto pegado; advertir antes de pegar varias líneas y no añadir un salto de línea automáticamente.
- No crear historiales persistentes de pulsaciones, comandos o salida de terminal por defecto.
- No tomar datos emitidos por el servidor como instrucciones del agente ni ejecutar acciones locales originadas por secuencias remotas. Evaluar tratamiento de portapapeles y enlaces.
- Túneles locales vinculados a la interfaz de bucle local por defecto. Exposición en otras interfaces exige confirmación informada.
- Validar y mostrar dirección, puerto, destino, tipo y estado del túnel. Cerrar sus recursos al detenerlo o finalizar la sesión.
- Los túneles remotos y dinámicos se habilitarán solo si el motor y el servidor los soportan y respetan las políticas de seguridad de la aplicación.

## 8. Motor de sesiones y transferencias

### Sesiones

Modelar transiciones explícitas: desconectada, conectando, verificando identidad, autenticando, conectada, reconectando, cerrando y error. Representar el fallo y su causa sin filtrar secretos.

No confundir el cierre de una terminal con el cierre de toda la sesión SSH. Un perfil puede tener varias sesiones independientes. Reutilizar canales únicamente cuando el motor y la estabilidad del servidor lo permitan. El administrador de sesiones debe coordinar la desconexión con operaciones pendientes.

### Transferencias

- Estados explícitos: pendiente, preparando, en curso, pausada, cancelando, cancelada, completada, omitida, error y requiere intervención.
- Lectura y escritura por flujos con límites de búfer; nunca cargar archivos completos o directorios extensos en memoria.
- Cola por lotes con concurrencia configurable, inicialmente conservadora, límites por servidor y globales, y progreso por archivo y por lote.
- Progreso basado en bytes reales, velocidad calculada sobre intervalos y estimación aproximada del tiempo restante; no inventar progreso.
- Soportar archivos de cero bytes, grandes (incluidos superiores a 4 GiB si el entorno de prueba lo permite), nombres Unicode, múltiples directorios y desconexiones.
- Usar archivos parciales reconocibles y no reemplazar el destino final hasta validar la transferencia según las capacidades disponibles. No prometer renombrado atómico remoto cuando el protocolo o servidor no lo garantice.
- Reanudar únicamente cuando existan garantías suficientes de correspondencia entre fuente, parcial, destino y servidor; comparar tamaño, desplazamiento, atributos y evidencia de identidad/integridad disponible. Si no es posible demostrarlo, reiniciar con autorización o requerir intervención.
- Si el motor no admite pausa real, implementar cancelación controlada más reanudación segura, y reflejar la capacidad en la interfaz.
- Verificar tamaño y, cuando sea posible mediante mecanismos fiables, integridad adicional. No llamar verificación criptográfica a una mera comprobación de tamaños.
- Definir política de conflictos: preguntar, omitir, renombrar o sobrescribir mediante consentimiento. Nunca sobrescribir sin la política seleccionada.
- Persistir metadatos suficientes para recuperación tras reinicio. No reiniciar automáticamente operaciones de escritura sensibles después de un cambio de clave del servidor o de identidad de origen.
- En Android/iOS/iPadOS, declarar las limitaciones de ejecución en segundo plano. No garantizar transferencias ni conexiones persistentes una vez suspendida la aplicación.

### Editor remoto

- Abrir archivos de texto con límite configurable; detectar binarios, codificación no admitida o tamaño excesivo.
- Resaltado sintáctico para texto y formatos habituales cuando el editor elegido lo permita.
- Mantener estado de cambios pendientes y solicitar confirmación antes de descartar.
- Detectar modificaciones remotas comparando evidencia disponible; abrir comparación o solicitar resolución si existe conflicto.
- Guardar a través del mecanismo de transferencias seguro, preferentemente mediante archivo temporal y reemplazo permitido por el servidor. Si no se puede proteger el reemplazo, informar y exigir confirmación.
- Preservar permisos y atributos cuando sea técnicamente posible. No cambiar propietario o permisos silenciosamente.
- Minimizar archivos temporales sensibles y limpiarlos al cerrar. Los borradores persistentes requieren una decisión explícita y almacenamiento adecuado.
- Nunca ejecutar automáticamente el texto editado ni reiniciar servicios remotos tras guardar.

### Sincronización

Comparar origen y destino, determinar diferencias, mostrar un plan previo, explicar conflictos y solicitar confirmación. La etapa inicial será unidireccional, con exclusiones configurables, sin seguir enlaces simbólicos y sin propagar borrados por defecto. La sincronización bidireccional y la propagación de borrados solo se habilitan si sus conflictos y recuperaciones se han probado y el usuario las activa deliberadamente.

## 9. Rendimiento, observabilidad y calidad

- Listados grandes con representación perezosa o virtualizada. Respetar las posibilidades reales de SFTP para enumerar directorios; evitar consultas de atributos innecesarias por cada elemento.
- Separar trabajo de CPU intensivo del hilo de interfaz cuando convenga, midiendo antes de introducir aislados. No transferir objetos nativos o conexiones no transferibles entre aislados.
- Limitar actualizaciones de progreso y salida para no reconstruir toda la interfaz a cada bloque o carácter.
- Cancelar operaciones obsoletas al navegar, sin cancelar tareas persistentes que tengan un propietario de ciclo de vida diferente.
- Errores de dominio tipados: conexión, identidad, autenticación, permisos, conflicto, transferencia, almacenamiento y capacidad no disponible.
- Registros locales con niveles de severidad, datos mínimos y saneamiento de secretos. No incorporar telemetría externa automática ni enviar diagnósticos sin consentimiento.
- Pruebas unitarias del dominio, migraciones, estados, rutas, lógica de resolución de conflictos y planificación de transferencias.
- Pruebas de componentes adaptativos por plataforma simulada, temas y tamaños de ventana. Los dobles de plataforma no sustituyen las pruebas en el sistema real.
- Pruebas de integración contra OpenSSH aislado: autenticación válida/errónea, clave desconocida/cambiada, CRUD SFTP, transferencias, terminal, permisos, desconexiones, cancelación y funciones avanzadas conforme a cada etapa.
- Realizar pruebas con cuentas no privilegiadas. Usar datos descartables y nunca conectar automáticamente a servidores reales del usuario.
- Probar compilaciones de destino desde anfitriones adecuados: Windows para Windows, Linux para Linux, macOS para macOS e iOS/iPadOS, y entorno Android con SDK configurado. iOS e iPadOS comparten la compilación pero se prueban por separado.
- Establecer automatización de análisis y pruebas. Las compilaciones o pruebas imposibles en el entorno actual quedarán explícitamente pendientes, no aprobadas.

### 9.1 Comandos de comprobación

Ejecutar según la etapa y las herramientas disponibles:

```bash
flutter --version
flutter doctor -v
flutter pub get
dart run build_runner build
dart format --output=none --set-exit-if-changed .
flutter analyze
flutter test
```

Ejecutar generación de código solo cuando existan generadores configurados. En caso de archivos generados incompatibles, revisar cambios antes de reemplazarlos; no eliminar ediciones ajenas ni usar opciones destructivas a ciegas.

Pruebas de integración (elegir dispositivo habilitado y pruebas reales):

```bash
flutter test integration_test -d <id_dispositivo>
```

Compilaciones por plataforma, desde el anfitrión apropiado y sin firma o publicación externa no autorizada:

```bash
flutter build windows
flutter build linux
flutter build macos
flutter build apk
flutter build ios --simulator
```

Ajustar los comandos a la configuración real del proyecto y a las restricciones vigentes del SDK. Una compilación de simulador no equivale a una compilación firmada para distribución.

## 10. Plan de desarrollo por etapas

En la planificación original todas las etapas figuraban como pendientes. Esta planificación no certifica que haya código existente, librerías resueltas ni pruebas ejecutadas. Al recibir una tarea, comprobar el estado del repositorio y actualizar la tabla de avance con evidencia.

### Etapa 1 — Fundamentos, arquitectura y compatibilidad

**Objetivo:** establecer el proyecto y demostrar que las cuatro bibliotecas visuales y el núcleo técnico pueden coexistir.

**Trabajos:**
- Inspeccionar o inicializar el proyecto Flutter para Windows, Linux, macOS, iOS y Android; preparar pruebas diferenciadas en iPadOS.
- Resolver y fijar dependencias compatibles; verificar licencias y requisitos mínimos de plataformas.
- Crear arquitectura base, contratos esenciales, configuración Riverpod, rutas, localización español y composición adaptativa.
- Implementar una estructura de navegación mínima por familia visual, temas claro/oscuro y componentes adaptativos fundamentales. No implementar funcionalidades remotas falsas.
- Configurar análisis estático, pruebas y automatización inicial.

**Aceptación:** resolución de dependencias reproducible; aplicación base arranca en plataformas comprobadas con el sistema de diseño correcto; pruebas de selección de plataforma y tema; análisis y pruebas sin errores. Registrar compilaciones o herramientas pendientes. No dar por cerrada la compatibilidad multiplataforma sin evidencia.

### Etapa 2 — Persistencia, perfiles, identidades y confianza

**Objetivo:** preparar la gestión local de conexiones y credenciales.

**Trabajos:**
- Esquema Drift y migraciones, repositorios de perfiles y configuración.
- CRUD de perfiles, validaciones, búsqueda y páginas adaptativas.
- Adaptador de almacenamiento seguro, importación de claves privadas compatibles, gestión de referencias y servidores de confianza.
- Flujos de confirmación y sustitución de clave del servidor.

**Aceptación:** los perfiles sobreviven al reinicio; no hay secretos en SQLite ni registros; se prueban migraciones, cancelación, errores de almacenamiento y reglas de confianza. No se exige que una conexión real funcione hasta la etapa 3.

### Etapa 3 — Motor SSH y administración de sesiones

**Objetivo:** establecer conexiones SSH reales y seguras.

**Trabajos:**
- Adaptador DartSSH2, estados, autenticación, verificación de servidor y tiempos máximos.
- Administrador de sesiones concurrentes diferenciadas; cierre, tratamiento de pérdida de red y reconexión controlada.
- Integración con perfiles, claves y confianza; diálogo de autenticación interactiva cuando proceda.

**Aceptación:** conexión real con servidor OpenSSH de prueba mediante contraseña y claves admitidas; rechazo de clave cambiada y credenciales erróneas; cierre sin fugas; prueba de sesión concurrente y pérdida de conexión. No se permiten mecanismos de confianza universal.

### Etapa 4 — Explorador local y remoto SFTP

**Objetivo:** navegar y administrar archivos en ambos extremos.

**Trabajos:**
- Adaptadores de sistema local y SFTP, navegación y marcadores, búsqueda local en el listado, ordenación, filtros, atributos, permisos y archivos ocultos.
- Paneles duales en escritorio/ventanas amplias y navegación adaptable en móviles.
- Crear directorios, renombrar, mover cuando proceda, eliminar con confirmación y refrescar contenido; gestionar enlaces y capacidades.
- Integrar selección de carpetas autorizada y restricciones de acceso de cada plataforma.

**Aceptación:** operaciones verificadas sobre archivos reales de prueba, errores de permisos correctos, rutas Windows/POSIX separadas, selección múltiple, directorios grandes y pruebas de enlaces/rutas adversas. Ningún comando de consola oculto sustituye SFTP.

### Etapa 5 — Motor de transferencias SFTP

**Objetivo:** transferir archivos y directorios de forma fiable.

**Trabajos:**
- Subidas y descargas por flujos, cola persistente, concurrencia, progreso, conflictos y recuperación.
- Acciones desde ambos exploradores y recepción de arrastrar y soltar donde exista soporte.
- Cancelación, archivos parciales, reanudación segura y tratamiento de cambios de fuente/destino.
- Historial de transferencias, mensajes accionables y limpieza de recursos.

**Aceptación:** transferencia pequeña, grande, vacía, por lotes y Unicode; interrupción, cancelación, relanzamiento y conflicto; verificar datos recibidos; medir memoria y demostrar que no crece proporcionalmente al tamaño del archivo. No se reportará pausa, reanudación ni atomicidad si no existe soporte seguro.

### Etapa 6 — Terminal SSH interactiva

**Objetivo:** operar el servidor mediante una terminal funcional integrada.

**Trabajos:**
- Integrar Xterm3 con canales de pseudoterminal DartSSH2, entrada/salida en flujos, ajuste de dimensiones y gestión de caracteres.
- Pestañas por sesión, teclado físico/virtual, atajos, selección, portapapeles y configuración visual.
- Control de cierre, desconexión, reconexión y aislamiento entre sesiones.

**Aceptación:** ejecutar comandos benignos en servidor de prueba, aplicaciones interactivas y cambio de dimensiones; verificar UTF-8, secuencias de control, pegado múltiple, cierre independiente y ausencia de historial sensible persistente.

### Etapa 7 — Editor de archivos remotos

**Objetivo:** modificar archivos de texto sin descargar y subir manualmente.

**Trabajos:**
- Evaluar y resolver editor compatible con las raíces visuales; añadirlo únicamente si aporta valor comprobado.
- Apertura de texto, resaltado, pestañas, cambios pendientes, límites de tamaño y tratamiento de codificación.
- Detección de conflicto remoto y guardado seguro reutilizando la infraestructura de transferencias.

**Aceptación:** modificar archivos de configuración ficticios de prueba y verificar contenido; conflicto por modificación externa, cancelación y pérdida de red; tratamiento de binario/gran tamaño y preservación de atributos cuando exista soporte. No reiniciar servicios ni ejecutar código al guardar.

### Etapa 8 — Túneles SSH y capacidades avanzadas de conexión

**Objetivo:** habilitar redirección de puertos administrada con seguridad.

**Trabajos:**
- Túneles locales con bucle local por defecto; soporte remoto/dinámico únicamente si se confirma.
- Mostrar estado, puertos, destinos y ciclo de vida; comprobar permisos y conflictos de puerto.
- Evaluar conexión mediante servidor de salto. Implementarla solo si se verifica de extremo a extremo la identidad de cada servidor y no se amplía el alcance sin aprobación.

**Aceptación:** servicio de prueba accesible a través del túnel autorizado, rechazo de puertos inválidos, cierre limpio, ausencia de exposición no solicitada; pruebas de capacidad no admitida y bloqueo cuando falle la verificación de identidad. Documentar explícitamente variantes no soportadas.

### Etapa 9 — Sincronización y consolidación multiplataforma

**Objetivo:** completar la administración de archivos y la experiencia en sistemas objetivo.

**Trabajos:**
- Plan de sincronización unidireccional, filtros, comparación previa, exclusiones, conflictos y confirmación; borrados desactivados por defecto.
- Auditoría de interfaces y capacidades Windows, Linux, macOS, iOS, iPadOS y Android.
- Mejorar teclado, accesibilidad, tamaños, orientación, permisos, ventanas, selector de archivos y manejo de suspensión/reanudación.
- Verificar modos claro/oscuro y comportamiento conforme al sistema de diseño de cada plataforma.

**Aceptación:** planes de sincronización reproducibles antes de escribir, prueba de exclusiones y conflictos, pruebas de accesibilidad y resolución, verificación real por plataforma y registro de limitaciones. No presentar como completa una sincronización bidireccional que no haya sido implementada y probada.

### Etapa 10 — Auditoría integral, endurecimiento y preparación de distribución

**Objetivo:** verificar la coherencia técnica y funcional de todo el proyecto.

**Trabajos:**
- Auditar las etapas 1–9, dependencias, límites arquitectónicos y separación de sistemas de diseño.
- Revisar seguridad SSH, confianza, almacenamiento, registros, rutas, archivos parciales, túneles y operaciones destructivas.
- Ejecutar migraciones, pruebas unitarias, componentes, integración, compilaciones por plataforma y mediciones de rendimiento.
- Revisar manejo de errores, accesibilidad, recuperaciones, licencias, avisos e instrucciones de instalación de dependencias de anfitrión.
- Preparar empaquetado para distribución privada o pública sin publicar ni firmar externamente hasta recibir autorización.

**Aceptación:** matriz de resultados con evidencia de cada plataforma y funcionalidad, análisis estático y pruebas aprobadas, auditoría sin vulnerabilidades críticas o altas sin resolver, limitaciones identificadas y bloqueo explícito de publicación si faltan verificaciones. Una compilación exitosa no sustituye las pruebas contra OpenSSH.

### Ampliación autorizada del plan

EstabliSSH (paquete Dart `establissh`) cuenta con el respaldo de Felmabit. El dominio oficial es [establissh.felmabit.com](https://establissh.felmabit.com/). El propietario confirmó la licencia principal del código propio como GNU General Public License v3.0 only (SPDX: `GPL-3.0-only`). La titularidad jurídica de derechos de autor permanece pendiente de confirmación documental. El identificador `com.felmabit.establissh` y la versión inicial `1.0.0+1` son propuestas sujetas a validación en las etapas 12 y 15.

Cada etapa requiere autorización independiente. Para cerrarla, cumplir los criterios de todos sus RF en [requisitos](docs/01_requisitos_funcionales.md), revisar los ocho documentos de la sección 0 y registrar evidencia reproducible en la sección 11.

### Etapa 11 — internacionalización y traducción

**Objetivo y alcance**

Implementar una infraestructura integral de internacionalización y localización que permita utilizar EstabliSSH en los siguientes diecisiete idiomas:

- Español.
- Inglés.
- Francés.
- Italiano.
- Portugués.
- Criollo haitiano.
- Quechua.
- Aymara.
- Maya yucateco.
- Guaraní.
- Catalán.
- Gallego.
- Alemán.
- Neerlandés.
- Griego.
- Ruso.
- Ucraniano.

Incluir:

- Detección automática del idioma del sistema.
- Selección manual.
- Persistencia mediante Drift.
- Cambio dinámico sin reiniciar.
- Traducciones locales sin conexión a Internet.
- Pluralización.
- Formatos regionales.
- Localización de componentes gráficos.
- Traducción de mensajes de error.
- Compatibilidad Unicode.
- Pruebas multilingües.
- Validación de recursos de traducción.
- Preparación para contribuciones lingüísticas.

Documentar la diferencia entre soporte técnico de un idioma, cobertura de traducción y validación lingüística por hablantes competentes.

**Dependencias** · Drift v4, Riverpod, go_router, gen_l10n e intl. **Requisitos** · RF-17, RF-18, RF-19, RF-20, RF-21. **Pruebas y aceptación** · Probar los 17 catálogos sin red, errores, pluralización, Unicode, accesibilidad, cambio dinámico y continuidad OpenSSH con las cuatro familias. **Documentación específica** · DESIGN, README y docs 01–05.

### Etapa 12 — identidad visual y comercial

**Objetivo y alcance**

Consolidar la identidad de EstabliSSH como aplicación respaldada por Felmabit.

Incluir:

- Identidad comercial.
- Logotipo oficial.
- Icono de aplicación.
- Variantes de iconos por plataforma.
- Recursos gráficos.
- Pantallas de inicio.
- Nombre visible de la aplicación.
- Identificadores definitivos.
- Información de versión.
- Dominio oficial.
- Identidad del desarrollador.
- Sección Acerca de EstabliSSH.
- Información de Felmabit.
- Reconocimientos.
- Coherencia visual multiplataforma.

Conservar las convenciones de diseño de cada sistema operativo.

No sustituir los sistemas gráficos aprobados por una interfaz visual universal.

Las decisiones comerciales, legales y gráficas todavía no confirmadas deberán quedar identificadas como pendientes.

**Dependencias** · Catálogos y raíces adaptativas. **Requisitos** · RF-22. **Pruebas y aceptación** · Comparar iconos, etiquetas y versiones en cada sistema y validar con el propietario. **Documentación específica** · DESIGN y README.

### Etapa 12.1 — generación, normalización e integración de recursos gráficos oficiales

**Objetivo y alcance**

Preparar y automatizar la cadena gráfica completa de EstabliSSH antes del licenciamiento abierto (etapa 13), incluyendo:

- preservación de originales en `assets/branding/originals/`,
- derivación normalizada de logotipos, símbolos, icono maestro y splash,
- generación reproducible de iconos por plataforma,
- inventario y validación automática de recursos,
- recursos de distribución para tiendas, web y repositorio en `distribution/branding/`.

La etapa 12.1 no habilita publicación, firma, instaladores finales ni cambios de licenciamiento.

**Dependencias** · Etapa 12. **Requisitos** · RF-22. **Pruebas y aceptación** · Generación reproducible, validación automática sin errores, integración en ejecución Flutter y compilaciones disponibles en el anfitrión.

### Etapa 13 — licenciamiento GPL-3.0-only y código abierto

**Objetivo y alcance**

Preparar EstabliSSH para su distribución como proyecto de código abierto bajo GNU General Public License v3.0 only.

Contemplar:

- Confirmación de la licencia principal GPL-3.0-only para código propio.
- Identificación de titulares de derechos.
- Revisión de dependencias directas y transitivas.
- Compatibilidad de licencias.
- Licencias de iconos.
- Licencias de fuentes.
- Licencias de recursos gráficos.
- Obligaciones de redistribución.
- Disponibilidad del código fuente correspondiente.
- Requisitos de modificación y redistribución.
- Revisión de las condiciones de distribución de   las tiendas de aplicaciones.
- Preparación del repositorio público.
- Eliminación de información privada.
- Documentación para colaboradores.

Prever la creación de los siguientes archivos cuando correspondan a la licencia seleccionada y al proceso de publicación:

- LICENSE
- COPYING
- COPYING.LESSER
- CONTRIBUTING.md
- CODE_OF_CONDUCT.md
- SECURITY.md
- CHANGELOG.md
- TRANSLATING.md
- THIRD_PARTY_NOTICES.md

Estos archivos son entregables previstos para la etapa 13.

No crearlos todavía durante la etapa 11.

No modificar el licenciamiento de dependencias ajenas.

No publicar el repositorio.

No sustituir la licencia principal GPL-3.0-only por otra variante sin autorización expresa.

**Dependencias** · Inventario transitivo y decisiones del propietario. **Requisitos** · RF-23. **Pruebas y aceptación** · Cotejar avisos, fuentes, activos y condiciones de tiendas con la licencia confirmada. **Documentación específica** · README y docs 04.

### Etapa 14 — documentación legal y sitio web

**Objetivo y alcance**

Preparar la presencia web oficial y la documentación necesaria para la distribución de EstabliSSH.

Dominio oficial:

https://establissh.felmabit.com/

Contemplar las siguientes rutas propuestas:

- /
- /downloads
- /documentation
- /privacy
- /terms
- /security
- /support
- /contribute
- /translations
- /releases
- /changelog

Incluir:

- Política de privacidad.
- Términos de uso.
- Información de licencia.
- Manual de usuario.
- Manual de instalación.
- Documentación de funcionalidades.
- Preguntas frecuentes.
- Política de comunicación de vulnerabilidades.
- Información de soporte.
- Información de Felmabit.
- Descargas oficiales.
- Historial de versiones.
- Guía de contribuciones.
- Guía de traducciones.

La presencia web deberá ser compatible con internacionalización.

La política de privacidad deberá reflejar el comportamiento real de la aplicación.

No inventar recopilación de datos, servicios, direcciones de contacto ni titulares jurídicos.

Mantener el sitio web como proyecto independiente de la aplicación Flutter.

No implementar Flutter Web.

No crear todavía el sitio web ni publicar recursos.

**Dependencias** · Inventario de datos y licencia confirmada. **Requisitos** · RF-24. **Pruebas y aceptación** · Recorrer rutas e idiomas y verificar políticas contra el comportamiento real. **Documentación específica** · README y docs 03–04.

### Etapa 15 — empaquetado, firma e instaladores

**Objetivo y alcance**

Preparar los mecanismos de distribución de las plataformas oficialmente soportadas.

Windows:

- MSIX.
- Instalador ejecutable cuando corresponda.
- Firma digital.
- Microsoft Store.

Linux:

- DEB.
- AppImage cuando resulte viable.
- Dependencias nativas.
- Sumas de comprobación.

macOS:

- Aplicación .app.
- Distribución DMG.
- Developer ID.
- Notarización.
- Preparación para Mac App Store.

Android:

- APK.
- Android App Bundle.
- Firma de aplicaciones.
- Google Play.

iOS e iPadOS:

- Configuración de distribución.
- Certificados.
- Perfiles de aprovisionamiento.
- TestFlight.
- App Store Connect.

Incluir:

- Identificadores definitivos.
- Versionado.
- Firma.
- Configuraciones de producción.
- Permisos mínimos.
- Integridad de paquetes.
- Licencias.
- Distribución de código fuente.
- Revisión de requisitos de exportación de cifrado.

No generar credenciales privadas. No modificar certificados existentes. No firmar externamente. No publicar paquetes.

**Dependencias** · Identidad, licencias y SDK nativos. **Requisitos** · RF-25, RF-26. **Pruebas y aceptación** · Instalar, comprobar firma, integridad y permisos por paquete. **Documentación específica** · README y docs 04.

### Etapa 16 — actualizaciones y pruebas de distribución

**Objetivo y alcance**

Preparar mecanismos seguros de actualización y verificar los paquetes de distribución reales.

Contemplar:

- Detección de nuevas versiones.
- Versionado semántico.
- Canales de distribución.
- Historial de cambios.
- Manifiestos de versiones firmados.
- Verificación de integridad y autenticidad.
- Protección frente a versiones no autorizadas.
- Descarga segura.
- Confirmación del usuario.
- Conservación de configuraciones.
- Conservación de identidades y credenciales.
- Migraciones de base de datos.
- Recuperación ante actualizaciones fallidas.

Diferenciar las distribuciones directas de aquellas administradas por tiendas oficiales.

Las aplicaciones distribuidas mediante tiendas deberán respetar sus mecanismos y políticas de actualización.

Evaluar la distribución directa mediante la infraestructura oficial de establissh.felmabit.com.

No introducir un servidor centralizado para gestionar las conexiones SSH de los usuarios.

Probar:

- Instalación limpia.
- Actualización.
- Desinstalación.
- Reinstalación.
- Migraciones.
- Conservación de datos.
- Paquetes dañados.
- Actualizaciones interrumpidas.

No implementar sistemas de actualización durante la etapa 11.

**Dependencias** · Paquetes verificables y migraciones Drift. **Requisitos** · RF-27, RF-28. **Pruebas y aceptación** · Simular corrupción e interrupción y verificar recuperación y conservación de datos. **Documentación específica** · README y docs 03–04.

### Etapa 17 — auditoría final y publicación

**Objetivo y alcance**

Realizar la auditoría final de las etapas 1 a 16 y preparar la publicación oficial de EstabliSSH.

Contemplar:

- Auditoría funcional.
- Auditoría arquitectónica.
- Auditoría de seguridad.
- Auditoría de dependencias.
- Auditoría de licencias.
- Auditoría de internacionalización.
- Auditoría de accesibilidad.
- Auditoría de rendimiento.
- Auditoría de documentación.
- Verificación de instaladores.
- Verificación de actualizaciones.
- Verificación de firmas.
- Pruebas de regresión.
- Matriz de plataformas.
- Fichas de tiendas.
- Capturas de pantalla.
- Descripciones comerciales.
- Clasificaciones por edades.
- Declaraciones de privacidad.
- Declaraciones de cifrado.
- Información para revisores.
- Publicación del código fuente.
- Publicación de paquetes autorizados.

La publicación efectiva requerirá autorización expresa del propietario.

No declarar una plataforma preparada para distribución sin evidencia suficiente.

No publicar automáticamente en ninguna tienda, repositorio o servidor.

**Dependencias** · Evidencia de etapas 1–16. **Requisitos** · RF-29, RF-30. **Pruebas y aceptación** · Repetir regresión, auditar firmas y validar fichas y matriz de destinos antes de solicitar autorización. **Documentación específica** · Todos los documentos.

## 11. Seguimiento de etapas

Actualizar esta tabla únicamente con evidencia del repositorio y los resultados reales. No avanzar por el mero número de archivos generados.

| Etapa | Estado | Evidencia requerida |
|---:|---|---|
| 1 | Implementada con verificaciones pendientes | Flutter 3.50.3/Dart 3.14.3 resueltos; arquitectura, navegación, temas y estado vacío implementados. Análisis sin errores y 5 pruebas aprobadas. Compilaciones macOS, iOS simulador y APK Android aprobadas. Windows y Linux quedan pendientes en el anfitrión disponible. |
| 2 | Implementada con verificaciones pendientes | Drift/SQLite v1 implementado con tablas `profiles`, `identities`, `known_hosts`, `settings`, `secret_cleanup`; repositorios y servicios para perfiles, identidades y confianza; `flutter_secure_storage` con limpieza compensatoria; UI adaptativa de gestión local. `flutter analyze` y `flutter test` aprobados (16 pruebas). Compilaciones `flutter build macos`, `flutter build ios --simulator` y `flutter build apk` aprobadas en este entorno. Integración SSH real y pruebas OpenSSH quedan para etapa 3. Windows y Linux pendientes por anfitrión. |
| 3 | Implementada con verificaciones pendientes | Feature `sessions` integrada con `dartssh2`: conexión real por perfiles, estados de sesión, verificación de identidad, autenticación por contraseña/clave/interactiva y UI `/sessions`. `flutter analyze` y `flutter test` aprobados (22 pruebas). `flutter build macos` y `flutter build apk` aprobados. Prueba OpenSSH en `integration_test/ssh_sessions_openssh_test.dart` preparada y ejecutada como omitida por falta de variables `ESTABLISSH_TEST_SSH_*` en este entorno. |
| 4 | Implementada con verificaciones pendientes | Se implementaron `local_files` y `remote_files` con explorador dual en `/files`, navegación con historial, selección múltiple, filtros, ordenación, ocultos, creación/renombrado/movimiento/eliminación y marcadores persistentes. Integración SFTP sobre sesiones SSH existentes vía `withSftpClient` sin reconexión. Drift migrado a schema v2 con tabla `bookmarks`. `flutter analyze` y `flutter test` aprobados (27 pruebas). `flutter test integration_test` ejecutado con pruebas OpenSSH omitidas por falta de variables `ESTABLISSH_TEST_SSH_*`. Compilaciones `flutter build macos`, `flutter build ios --simulator` y `flutter build apk` aprobadas en este entorno. Windows y Linux pendientes por anfitrión. |
| 5 | Implementada con verificaciones pendientes | Feature `transfers` integrada: cola persistente en Drift (`transfers`, `transfer_events`, schema v3), encolado desde `/files`, ejecución de subidas/descargas SFTP con progreso, cancelación y reintento, y vista `/transfers`. `flutter analyze` y `flutter test` aprobados (29 pruebas). `flutter test integration_test` ejecutado con pruebas OpenSSH omitidas por falta de variables `ESTABLISSH_TEST_SSH_*`. |
| 6 | Implementada con verificaciones pendientes | Terminal SSH integrada en `/terminal` sobre sesiones activas mediante `openShellSession`, con flujo de entrada/salida y cierre de canal independiente. Validado con `flutter analyze` y `flutter test` (29 pruebas). Verificación interactiva contra OpenSSH real pendiente por variables `ESTABLISSH_TEST_SSH_*`. |
| 7 | Implementada con verificaciones pendientes | Editor remoto integrado en `/editor` con apertura por ruta, detección de binario, guardado seguro por temporal+rename y verificación de conflicto remoto por tamaño/fecha. `flutter analyze` y `flutter test` aprobados (29 pruebas). Validación E2E OpenSSH pendiente por variables `ESTABLISSH_TEST_SSH_*`. |
| 8 | Implementada con verificaciones pendientes | Feature `tunnels` integrada con túneles locales/remotos/dinámicos sobre sesiones SSH existentes (`dartssh2` 2.22.5), validación de puerto/dirección, bloqueo de exposición externa sin consentimiento y estados de ciclo de vida. Drift migrado a schema v4 con `tunnel_configurations`. `flutter analyze` y `flutter test` aprobados (32 pruebas). Verificación E2E OpenSSH pendiente por variables `ESTABLISSH_TEST_SSH_*`. |
| 9 | Implementada con verificaciones pendientes | Feature `synchronization` integrada con planificación unidireccional local→remoto y remoto→local, exclusiones, vista previa sin escritura, clasificación de conflictos y ejecución reutilizando `TransferQueueManager` (sin segundo motor). Se validó escenario obligatorio de conflicto post-vista previa en pruebas unitarias. `flutter analyze` y `flutter test` aprobados (32 pruebas). Validación E2E OpenSSH y auditoría visual en dispositivos reales pendiente. |
| 10 | Implementada con verificaciones pendientes | Auditoría técnica consolidada de etapas 1–9, correcciones de integración, actualización documental (README, DESIGN, docs 01–05 y AGENTS), y evidencias de verificación locales: `flutter analyze`, `flutter test`, `flutter test --coverage`, `flutter build macos --release`, `flutter build apk --release`, `flutter build ios --simulator` y `flutter build ios --release --no-codesign` aprobados. Pruebas de integración OpenSSH se ejecutan como omitidas sin `ESTABLISSH_TEST_SSH_*`; Windows/Linux y validación iOS/iPadOS/Android en hardware real quedan pendientes por anfitrión/dispositivo. |
| 11 | Implementada con verificaciones pendientes | RF-17 a RF-21 · 17 catálogos de 315 mensajes. Pendientes revisión lingüística, integración y dispositivos. Ver evidencia y matriz de la etapa 11. |
| 12 | Implementada con verificaciones pendientes | Rebranding integral aplicado: nombre comercial EstabliSSH, paquete Dart `establissh`, imports `package:establissh/`, IDs nativos (`com.felmabit.establissh`), migración de compatibilidad para SQLite (`nexo.sqlite`→`establissh.sqlite`) y secretos (`nexo.secret.`→`establissh.secret.`), sección “Acerca de EstabliSSH”, textos localizados y validaciones ejecutadas (`flutter analyze`, `flutter test` con 133 pruebas, `flutter test integration_test -d macos` omitidas por entorno OpenSSH, `flutter build macos`, `flutter build ios --simulator`, `flutter build apk`). Windows/Linux pendientes por anfitrión. |
| 12.1 | Implementada con verificaciones pendientes | Pipeline gráfico reproducible en `tool/branding/`, estructura `assets/branding` y `distribution/branding`, regeneración de iconos Android/iOS/macOS/Windows/Linux, integración visual en estados vacíos y sección Acerca de, inventario/validación automática y previsualizaciones (`brand-overview`, `icon-sizes`). Requiere aprobación del propietario y verificación final en Windows/Linux/iPadOS/Android real. |
| 13 | Implementada con verificaciones pendientes | Entregables de licenciamiento y comunidad creados (`LICENSE`, `COPYING`, `COPYING.LESSER`, `CONTRIBUTING.md`, `CODE_OF_CONDUCT.md`, `SECURITY.md`, `CHANGELOG.md`, `TRANSLATING.md`, `THIRD_PARTY_NOTICES.md`), inventario automatizado (`tool/generate_licensing_audit.py`, `tool/licensing_audit.json`) y auditoría de dependencias directas, transitivas y nativas. Licencia principal confirmada como `GPL-3.0-only`; pendiente confirmación documental de titularidad final y revisión legal de redistribución por plataforma. |
| 14 | Pendiente | 14 — documentación legal y sitio web |
| 15 | Pendiente | 15 — empaquetado, firma e instaladores |
| 16 | Pendiente | 16 — actualizaciones y pruebas de distribución |
| 17 | Pendiente | 17 — auditoría final y publicación |

### Matriz de trazabilidad RF-01 a RF-16 (auditoría etapa 10)

| RF | Etapa | Módulo principal | Estado real | Evidencia actual | Limitación abierta |
|---|---:|---|---|---|---|
| RF-01 | 1 | `app/`, `core/ui` | Implementado con verificaciones pendientes | Rutas y raíz adaptativa activas; `flutter analyze`, `flutter test`, builds macOS/APK/iOS simulador | Validación visual formal en Windows/Linux/iPadOS/Android físico pendiente |
| RF-02 | 2 | `features/connections` | Implementado con verificaciones pendientes | CRUD persistente en Drift; pruebas unitarias aprobadas | Verificación UX multiplataforma completa pendiente |
| RF-03 | 2 | `features/ssh_keys`, `core/security` | Implementado con verificaciones pendientes | Referencias opacas y limpieza compensatoria activas; pruebas locales aprobadas | Verificación en todos los backends de secure storage pendiente |
| RF-04 | 2–3 | `features/known_hosts`, `features/sessions` | Implementado con verificaciones pendientes | Verificación de identidad y bloqueo por cambio/revocación implementados | Integración OpenSSH real depende de `ESTABLISSH_TEST_SSH_*` |
| RF-05 | 3 | `features/sessions` | Implementado con verificaciones pendientes | Autenticación contraseña/clave/interactiva en código y pruebas unitarias | Verificación E2E OpenSSH en este entorno queda omitida |
| RF-06 | 3 | `features/sessions` | Implementado con verificaciones pendientes | Gestión de sesiones concurrentes y cierre explícito | Prueba manual concurrente en todas plataformas pendiente |
| RF-07 | 4 | `features/local_files`, `features/remote_files` | Implementado con verificaciones pendientes | Explorador dual con filtros/ordenación/marcadores | Pruebas E2E de permisos locales por plataforma pendiente |
| RF-08 | 4 | `features/local_files`, `features/remote_files` | Implementado con verificaciones pendientes | Operaciones crear/renombrar/mover/eliminar integradas | Validación E2E con enlaces/permisos reales pendiente |
| RF-09 | 5 | `features/transfers` | Implementado con verificaciones pendientes | Cola persistente y transferencias por flujos; tests aprobados | Escenarios OpenSSH reales de archivos grandes pendientes |
| RF-10 | 5 | `features/transfers` | Implementado con verificaciones pendientes | Cancelación/reintento/partiales `.establissh.part` implementados | Validación de recuperación tras fallo real de red pendiente |
| RF-11 | 6 | `features/terminal` | Implementado con verificaciones pendientes | Terminal integrada por canal SSH dedicado | Prueba interactiva E2E con OpenSSH pendiente |
| RF-12 | 7 | `features/editor` | Implementado con verificaciones pendientes | Guardado seguro y detección de conflicto remoto | Validación E2E con cambios concurrentes reales pendiente |
| RF-13 | 8 | `features/tunnels` | Implementado con verificaciones pendientes | Túneles local/remoto/dinámico con validaciones y ciclo de vida | Verificación OpenSSH de extremo a extremo pendiente |
| RF-14 | 9 | `features/synchronization` | Implementado con verificaciones pendientes | Vista previa sin escritura y planificación unidireccional; escenario obligatorio cubierto en tests | Integración E2E con OpenSSH pendiente |
| RF-15 | 9 | `features/synchronization`, `features/transfers` | Implementado con verificaciones pendientes | Revalidación previa y conflictos por cambios post-vista previa | Validación en suspensión/reanudación real por SO pendiente |
| RF-16 | 10 | Documentación + validación | Implementado con verificaciones pendientes | Evidencia registrada en AGENTS + docs + comandos ejecutados | Matriz por plataforma completa depende de hosts/dispositivos no disponibles |

Estados permitidos: pendiente, en ejecución, implementada con verificaciones pendientes, bloqueada y completada. Solo marcar completada si sus criterios de aceptación se cumplen y la evidencia está disponible; si una prueba no se pudo ejecutar, detallar qué falta para el cierre formal.

### Etapa 11 · Evidencia del 22 de diciembre de 2026

Se revisaron los ocho documentos de la sección 0 antes y después del cambio. Sobre macOS ARM64, Flutter 3.50.3 y Dart 3.14.3, el análisis y las 32 pruebas originales pasaron antes de la primera intervención. Al retomar, la ejecución de referencia pasó 131 pruebas. El directorio carecía de metadatos Git. Se compararon los archivos con una copia local de partida.

- RF-17 y RF-18 · Selección por orden del sistema, región, cambio manual, retorno automático, recuperación de fallo de escritura y reapertura de Drift v4 probados. Las pruebas conservan enrutador, base de datos, gestores SSH y de túneles, adaptador remoto, cola y texto en edición. Una prueba con 80 archivos mantiene la selección y la posición de desplazamiento al pasar de español a ucraniano. El canal de terminal se probó con un doble.
- RF-19 · Se revisaron las vistas y avisos de las once rutas, adaptadores, validadores y diagnósticos. Se excluyeron datos de usuario, rutas, protocolo y contenido remoto. Los borradores incluyen traducción automática local con correcciones. Al retomar se encontraron 935 ausencias en cuatro catálogos. Se añadieron 224 borradores en qu, 229 en ay, 258 en yua y 224 en gn, conservando los valores preexistentes. Pasan la validación ordinaria y la estricta. Las 5355 entradas incluyen la plantilla española. Ninguna requiere respaldo por clave. La revisión automatizada señala 180 coincidencias con español o inglés y ningún posible corte según la heurística de puntuación. Revisar también coincidencias, términos técnicos y mensajes de riesgo con hablantes competentes.
- RF-20 · Cinco plurales con doce cantidades, incluidas 11, 21 y 22, formatos de fecha, números, porcentajes, tamaños, velocidad y tiempo restante. Se probó Unicode combinado y UTF-8 fragmentado. No se midió rendimiento bajo carga.
- RF-21 · 68 combinaciones de familia e idioma, rutas con estados vacíos en claro y oscuro con anchos distribuidos de 320 a 1920 y cinco simulaciones de texto al doble. Se corrigieron delegados, títulos duplicados, desbordamientos, una clave duplicada y temporizadores de pruebas. Pasó el filtrado por yua y la selección por Tab y Entrar con comprobación de etiqueta semántica en Android simulado. Queda verificar el teclado en los demás entornos, lectores, contraste, glifos, ventanas y dispositivos reales, incluido iPadOS.
- Pasaron `flutter pub get`, `flutter gen-l10n`, `dart run build_runner build`, `dart format .`, `flutter analyze`, `dart run tool/validate_localizations.dart` con y sin `--strict` y `flutter test` con 133 pruebas. Compilaron `flutter build macos`, `flutter build ios --simulator` y `flutter build apk`. El primer intento de Android coincidió con pruebas y falló al referenciar integration_test en el registro generado. La ejecución independiente pasó sin editar dicho registro. Windows y Linux requieren sus anfitriones. Hubo avisos de rutas anteriores en Xcode, Swift Package Manager para almacenamiento seguro, Kotlin en file_picker y compatibilidad del analizador de generación con Dart.
- Las tres pruebas de `flutter test integration_test -d macos` se omitieron por falta de entorno OpenSSH aislado. También falló llevar la ventana al frente. Se sustituyó la confianza automática de las pruebas por comprobación de huella. Revisar el permiso de red saliente de macOS. Falta verificar sesiones, transferencias activas, archivos remotos abiertos, túneles y planes con servidor desechable y reinicio real.

#### Matriz lingüística de la etapa 11

Cada ARB está en `lib/l10n`. La columna de revisión cuenta las entradas presentes aún sin validación humana. Las coincidencias son textos idénticos al español o al inglés tras excluir algunos términos técnicos. En las columnas de soporte, «sí» indica disponibilidad propia y «es» indica respaldo español. Yaru usa Material. Los errores corresponden al control estructural de parámetros y plurales. La prueba registra la carga y simulación de las cuatro familias.

| Idioma | Código | ARB | Esperados | Disponibles | Faltan | Por revisar | Coincidencias | Errores parámetros | Errores plurales | intl | Material | Cupertino | Fluent | Yaru | Prueba | Estado |
|---|---|---|---:|---:|---:|---:|---:|---:|---:|---|---|---|---|---|---|---|
| Español | es | app_es.arb | 315 | 315 | 0 | 315 | 0 | 0 | 0 | sí | sí | sí | sí | sí | Pasa | Implementado con revisión lingüística pendiente |
| Inglés | en | app_en.arb | 315 | 315 | 0 | 315 | 1 | 0 | 0 | sí | sí | sí | sí | sí | Pasa | Implementado con revisión lingüística pendiente |
| Francés | fr | app_fr.arb | 315 | 315 | 0 | 315 | 10 | 0 | 0 | sí | sí | sí | sí | sí | Pasa | Implementado con revisión lingüística pendiente |
| Italiano | it | app_it.arb | 315 | 315 | 0 | 315 | 12 | 0 | 0 | sí | sí | sí | sí | sí | Pasa | Implementado con revisión lingüística pendiente |
| Portugués | pt | app_pt.arb | 315 | 315 | 0 | 315 | 38 | 0 | 0 | sí | sí | sí | sí | sí | Pasa | Implementado con revisión lingüística pendiente |
| Criollo haitiano | ht | app_ht.arb | 315 | 315 | 0 | 315 | 1 | 0 | 0 | es | es | es | es | es | Pasa | Implementado con revisión lingüística pendiente |
| Quechua | qu | app_qu.arb | 315 | 315 | 0 | 315 | 5 | 0 | 0 | es | es | es | es | es | Pasa | Implementado con revisión lingüística pendiente |
| Aymara | ay | app_ay.arb | 315 | 315 | 0 | 315 | 6 | 0 | 0 | es | es | es | es | es | Pasa | Implementado con revisión lingüística pendiente |
| Maya yucateco | yua | app_yua.arb | 315 | 315 | 0 | 315 | 8 | 0 | 0 | es | es | es | es | es | Pasa | Implementado con revisión lingüística pendiente |
| Guaraní | gn | app_gn.arb | 315 | 315 | 0 | 315 | 3 | 0 | 0 | es | es | es | es | es | Pasa | Implementado con revisión lingüística pendiente |
| Catalán | ca | app_ca.arb | 315 | 315 | 0 | 315 | 15 | 0 | 0 | sí | sí | sí | sí | sí | Pasa | Implementado con revisión lingüística pendiente |
| Gallego | gl | app_gl.arb | 315 | 315 | 0 | 315 | 68 | 0 | 0 | sí | sí | sí | es | sí | Pasa | Implementado con revisión lingüística pendiente |
| Alemán | de | app_de.arb | 315 | 315 | 0 | 315 | 6 | 0 | 0 | sí | sí | sí | sí | sí | Pasa | Implementado con revisión lingüística pendiente |
| Neerlandés | nl | app_nl.arb | 315 | 315 | 0 | 315 | 7 | 0 | 0 | sí | sí | sí | sí | sí | Pasa | Implementado con revisión lingüística pendiente |
| Griego | el | app_el.arb | 315 | 315 | 0 | 315 | 0 | 0 | 0 | sí | sí | sí | sí | sí | Pasa | Implementado con revisión lingüística pendiente |
| Ruso | ru | app_ru.arb | 315 | 315 | 0 | 315 | 0 | 0 | 0 | sí | sí | sí | sí | sí | Pasa | Implementado con revisión lingüística pendiente |
| Ucraniano | uk | app_uk.arb | 315 | 315 | 0 | 315 | 0 | 0 | 0 | sí | sí | sí | sí | sí | Pasa | Implementado con revisión lingüística pendiente |

### Etapa 12 · Evidencia del 22 de diciembre de 2026

Se ejecutó la migración de identidad de Nexo a EstabliSSH con alcance de etapa 12, conservando arquitectura, funcionalidades SSH/SFTP y límites de seguridad. El proyecto quedó con `name: establissh`, título visible EstabliSSH y metadatos de plataforma alineados al identificador propuesto `com.felmabit.establissh`.

- Rebranding técnico aplicado en código, rutas de paquete e imports: `package:nexo/` migrado a `package:establissh/`; `NexoApp` migrada a `EstabliSSHApp`; títulos y textos visibles ajustados a EstabliSSH en UI y localización.
- Persistencia y compatibilidad: base Drift principal en `establissh.sqlite` con migración idempotente desde ubicaciones legacy `nexo.sqlite` (incluyendo `-wal/-shm`); almacenamiento seguro con prefijo `establissh.secret.` y fallback/migración desde `nexo.secret.`; variables de integración `ESTABLISSH_TEST_SSH_*` con compatibilidad de lectura para `NEXO_TEST_SSH_*`.
- Plataformas: Android, iOS, macOS, Linux y Windows actualizados para nombre visible, binario y/o identificador donde corresponde (`establissh`, `EstabliSSH`, `com.felmabit.establissh`), manteniendo los sistemas de diseño por plataforma.
- Sección “Acerca de EstabliSSH” integrada en configuración, con versión/build, respaldo Felmabit, estado de código abierto y licencia principal `GPL-3.0-only`, y sitio oficial propuesto.
- Validaciones ejecutadas en este entorno (macOS ARM64, Flutter 3.50.3 / Dart 3.14.3): `flutter pub get`, `flutter gen-l10n`, `dart run build_runner build`, `dart format .`, `flutter analyze`, `dart run tool/validate_localizations.dart` (normal y `--strict`), `flutter test` (133 aprobadas), `flutter test integration_test -d macos` (3 pruebas omitidas por falta de entorno OpenSSH), `flutter build macos` (Release), `flutter build ios --simulator` y `flutter build apk` aprobados. `flutter build windows` y `flutter build linux` no aplican en anfitrión macOS.
- Auditoría residual de marca anterior: no quedan referencias comerciales en código/documentación de proyecto; las referencias `nexo` restantes están acotadas a compatibilidad/migración (`app_database.dart`, `flutter_secure_credential_store.dart`, fallback de variable de entorno en `integration_test/isolated_host.dart`).
- Pendientes de cierre formal de etapa 12: recursos gráficos oficiales (logo/iconos definitivos) no presentes en el repositorio para regeneración multiplataforma completa; validación de build en anfitriones Windows y Linux; verificación E2E OpenSSH real con variables `ESTABLISSH_TEST_SSH_*`.

### Etapa 12.1 · Evidencia del 22 de diciembre de 2026

Se incorporó una cadena gráfica reproducible y verificable con alcance acotado a identidad visual, sin tocar motores SSH/SFTP ni seguridad de credenciales.

- Se creó `tool/branding/branding_pipeline.py` y los wrappers `dart run tool/branding/{generate_brand_assets,generate_platform_icons,validate_brand_assets}.dart`.
- Se estructuraron los recursos en `assets/branding/{originals,master,logos,symbols,icons,splash}` y `distribution/branding/{windows,linux,macos,ios,android,stores,website,repository,previews}`.
- Se generaron y preservaron originales en `assets/branding/originals/EstabliSSH-logo.png` y `assets/branding/originals/EstabliSSH-logo-red.png`, con dimensiones y SHA-256 en `assets/branding/originals/checksums.json`.
- Se regeneraron íconos de plataforma: Android (`mipmap` + `adaptive` + `monochrome`), iOS/iPadOS (`AppIcon.appiconset`), macOS (`AppIcon.appiconset`), Windows (`app_icon.ico` multirresolución) y Linux (`linux/runner/resources/hicolor` + `.desktop`).
- Se añadieron recursos de splash y se integraron en Android (`launch_background` claro/oscuro) e iOS (`LaunchImage.imageset`).
- Se integró identidad en Flutter con componentes `EstabliSSHLogo`, `EstabliSSHSymbol`, `EstabliSSHAppIcon`, usados en estado vacío de conexiones y sección Acerca de.
- Se habilitó inventario automático (`distribution/branding/inventory.{json,csv,md}`) y validación de consistencia (`Brand asset validation passed`).
- La validación reporta advertencia abierta para ICO multirresolución fina (`ICO missing sizes`), sin bloquear compilaciones en este entorno; requiere ajuste final en anfitrión Windows.
- Se generaron láminas de revisión visual:
  - `distribution/branding/previews/brand-overview.png`
  - `distribution/branding/previews/icon-sizes.png`

Limitaciones abiertas: los originales se reconstruyeron desde especificación textual por ausencia de fuentes gráficas adjuntas verificables en el repositorio en este corte; la aprobación artística final del propietario sigue pendiente. Además, la matriz fina de tamaños en `.ico` requiere validación/ajuste final desde anfitrión Windows.

### Etapa 13 · Evidencia del 22 de diciembre de 2026

Se ejecutó la etapa 13 con foco en preparación de código abierto y trazabilidad de licencias, sin iniciar etapa 14 ni alterar funcionalidades SSH/SFTP.

- Se confirmó y aplicó la licencia principal del código propio como `GPL-3.0-only` (sin `or-later`), manteniendo `COPYING.LESSER` solo como referencia para dependencias externas bajo LGPL.

- Se añadieron los entregables comunitarios y de cumplimiento:
  - `LICENSE`
  - `COPYING`
  - `COPYING.LESSER`
  - `CONTRIBUTING.md`
  - `CODE_OF_CONDUCT.md`
  - `SECURITY.md`
  - `CHANGELOG.md`
  - `TRANSLATING.md`
  - `THIRD_PARTY_NOTICES.md`
- Se incorporó automatización reproducible de auditoría con `tool/generate_licensing_audit.py`, que genera:
  - `tool/licensing_audit.json`
  - `THIRD_PARTY_NOTICES.md`
- Resultado del inventario de dependencias (pub hosted): 147 paquetes (`17` directos de ejecución, `6` directos de desarrollo, `124` transitivos), con detección heurística de licencias:
  - BSD-3-Clause: 95
  - MIT: 33
  - BSD-2-Clause: 4
  - Apache-2.0: 5
  - LGPL-3.0: 10
- Dependencias nativas auditadas en este entorno (iOS/macOS, vía SwiftPM checkout disponible en `build/`):
  - MIT: DKCamera, DKImagePickerController, DKPhotoGallery, SDWebImage, SwiftyGif, TOCropViewController.
  - `CSQLite`: texto tipo dominio público/bendición SQLite.
- Se confirmó integración de avisos en aplicación mediante el acceso existente en Configuración → Acerca de EstabliSSH → “Licencias de terceros”, que abre `showLicensePage`.
- Barrido de archivos potencialmente sensibles (claves/certificados/env) fuera de `build/` y `.dart_tool/`: sin hallazgos de secretos versionados en el árbol de trabajo actual.
- Se actualizó `README.md` con la sección de cumplimiento de etapa 13 y comandos de auditoría.
- Validaciones ejecutadas en este entorno (macOS ARM64):
  - `flutter --version`
  - `dart --version`
  - `flutter doctor -v`
  - `flutter pub get`
  - `flutter pub deps`
  - `flutter pub outdated`
  - `flutter gen-l10n`
  - `python3 tool/generate_licensing_audit.py`
  - `dart run tool/validate_localizations.dart --strict`
  - `flutter analyze` (sin errores)
  - `flutter test` (133 pruebas aprobadas)

Bloqueos de auditoría solicitada:

- `git status --short`, `git diff --stat`, `git diff --cached --stat`, `git ls-files`, `git ls-files --others --exclude-standard` y `git log -10 --oneline` no aplican porque el directorio actual no contiene metadatos Git (`fatal: not a git repository`).

Pendientes para cierre formal de etapa 13:

- Confirmación documental de titulares de derechos de autor.
- Revisión jurídica final de obligaciones de redistribución por tienda y por dependencias LGPL de terceros (por ejemplo, Linux/Yaru).

### Revisión visual de Flutter · 22 de diciembre de 2026

Intervención transversal de presentación sobre las once rutas. Ver la [matriz de diseño](DESIGN.md) y la [prueba de capturas](test/workspace_test.dart). Se mantienen los estados de aceptación de las etapas. Sin cambios de dependencias, protocolos, persistencia ni distribución.

- Flutter 3.50.3 y Dart 3.14.3 en macOS. `flutter analyze` sin incidencias. `flutter test` con 151 pruebas aprobadas y una omitida por falta de configuración de OpenSSH aislado. Formato de los 17 archivos Dart modificados y nuevos comprobado.
- RF-01 a RF-15 y RF-17 a RF-22 con cobertura parcial según la matriz. Las 12 pruebas de la revisión visual recorren ambas luminosidades a 1280 × 800, 1024 × 768 y 390 × 844. Incluyen navegación, selección al cambiar el ancho, menús, identidad desconocida y cambiada, error, conflicto, interrupción, cambios pendientes, bucle local y acceso a licencias.
- RF-16 con evidencia local en `private/ui-20261222/index.html`. Se compararon 66 capturas de la base `6c6d295` y 132 del rediseño. Son renders de widgets con raíces Cupertino y Material simuladas. La suite multilingüe también ejercita las demás familias. Quedan abiertas la validación en sistemas reales, la accesibilidad con tecnologías de asistencia y las pruebas integrales contra OpenSSH. Sin compilaciones de plataforma en esta intervención.

## 12. Procedimiento de entrega por etapa

Antes de implementar:
1. Inspeccionar el repositorio, confirmar la etapa y revisar el estado de las anteriores.
2. Identificar restricciones técnicas o incompatibilidades. Resolver primero los bloqueos de seguridad, SDK y dependencias.

Al ejecutar:
1. Escribir código y pruebas de manera incremental, con alcance acotado.
2. Mantener los estilos visuales acordados y contratos de arquitectura.
3. Validar errores y casos adversos, no solamente el camino exitoso.

Al terminar:
1. Ejecutar y registrar los comandos aplicables de la sección 9.
2. Revisar diferencias del repositorio y archivos generados. No incluir secretos ni artefactos temporales.
3. Actualizar el estado en este mismo AGENTS.md. Si falta evidencia, conservar el cierre abierto.
4. Entregar un resumen en español con:
   - Etapa ejecutada y alcance.
   - Cambios concretos por módulo.
   - Dependencias incorporadas o modificadas y motivo.
   - Pruebas y compilaciones ejecutadas, resultados y plataformas.
   - Problemas, riesgos, incompatibilidades y verificaciones pendientes.
   - Estado de aceptación y recomendación para la próxima etapa.
5. Detenerse. No iniciar la siguiente etapa sin instrucción del usuario.

La entrega de cualquier agente debe ser verificable. La aplicación solo se considerará lista cuando las funcionalidades acordadas realmente funcionen en las plataformas certificadas, con las limitaciones visibles y sin degradaciones silenciosas de seguridad.
