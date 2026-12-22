# EstabliSSH · Encargo de rediseño integral Flutter para Codex

Ejecuta este encargo desde la raíz del repositorio **Flutter** de EstabliSSH. Usa la carpeta `pantallas/` de este paquete como referencia. Son maquetas privadas, no capturas del programa actual ni activos que deban publicarse. Esta intervención no modifica la web, no inicia etapas de empaquetado y no cambia las funciones ni las reglas de seguridad.

## 1. Inventario antes de tocar código

Lee `AGENTS.md`, `DESIGN.md`, `README.md`, `pubspec.yaml` y los requisitos vigentes. Revisa `git status`; preserva cambios del propietario. Relaciona cada pantalla de referencia con rutas, diálogos, estados y componentes de Flutter existentes. Si una referencia muestra un control sin equivalente documentado, conserva el flujo real en vez de inventar una función. Si hay vistas reales no representadas, rediseñalas con el mismo sistema y añádelas a la matriz de verificación. Si existe una navegación o biblioteca aprobada por plataforma, consérvala. No la sustituyas para forzar el parecido con la maqueta.

## 2. Qué copiar y qué adaptar

- **Copiar:** estructura, jerarquía, distribución, densidad y tratamiento de estados. **Adaptar:** controles nativos, atajos, menús, barras del sistema y selectores de archivos de cada plataforma.
- Referencia principal: `06-explorador-claro.png` y `07-explorador-oscuro.png`. A **1280 × 800**: barra lateral de **232 px lógicos**, barra superior de **61**, de estado de **32**, margen interior horizontal de **28**, separación de **14** entre paneles y filas de archivos de **38 px** en escritorio. Usa escala de espaciado 4/8/12/16/24/32 y radios de panel de 11–12. Conserva densidad, no la altura fija cuando aumente el texto.
- Claro: base `#F3F6F8`, panel `#FFFFFF`, tinta `#182938`, texto secundario `#4F6576`, bordes `#D7E2E9`, acento `#0B6458`, selección `#D9F6ED`. Barra lateral `#101C2B`, menta `#72EFDA` para selección en oscuro o marca. Oscuro: base `#101A26`, panel `#142331`, superficie secundaria `#1C2F40`, tinta `#E8F1F5`, bordes `#2A4052`, acento `#79EED8`, selección `#20453F`. Buen contraste antes que fidelidad decorativa. Usa fuente de sistema y monoespaciada para rutas, huellas, puertos y terminal. Título principal 33/37, texto 14, tablas 12–13.
- Construye componentes compartidos para shell de navegación, encabezados, botones, paneles, barras de ruta, tabla/filas, estados, diálogos, campos, avisos y selección. No agregues tarjetas, degradados ni sombras grandes para rellenar. No dibujes textos como imágenes. Usa el activo oficial autorizado, no lo recortes desde la captura, y mantén independiente el fallo seguro o recurso genérico de la edición comunitaria. No añadas branding privado al repo público.
- **Ancho amplio:** paneles local y remoto simultáneos. **Intermedio:** adapta pesos, oculta columnas secundarias si falta espacio y mantén accesibles sus datos. **Compacto:** vista de uno de los dos lados con selector Local/Remoto; selección y ubicación de cada lado se conservan. Conexiones, Archivos, Terminal, Transferencias y Más en navegación compacta, según el router real. En una tableta que no tenga espacio suficiente usa la misma estrategia compacta; no escales toda la ventana. Aplica áreas seguras, teclado en pantalla, scroll y objetivos táctiles cómodos. Compara contra `M*.png` (390 × 844) y `T01-explorador-tablet.png` (1024 × 768).
- Respeta tema claro, oscuro y sistema, traducciones existentes, plurales, textos largos, escalado, orden de foco, navegación con teclado y semántica. Nunca transmitas estado solo con color. Conserva las decisiones de arquitectura y los adaptadores vigentes para Windows, Linux, macOS, Android, iOS e iPadOS.

## 3. Flujos que se conservan

| Referencia | Qué representa |
|---|---|
| 01–05 y 20–21 | Perfiles, primera sesión, conexión, selección de clave, identidad conocida/desconocida/cambiada y error. Ante un cambio de huella, no dar un atajo que evite la verificación. |
| 06–07 y 22 | Explorador local/remoto, selección y estados de sesión interrumpida. |
| 08–09 | Cola, avance, errores, cancelación y conflicto. No agregues acciones que no existan; nunca sobrescribas automáticamente. |
| 10 | Terminal interactiva; conserva ANSI, entrada, selección y redimensionado. |
| 11–12 | Editor remoto, archivo modificado, guardado y confirmación antes de perder cambios. |
| 13–14 | Lista, configuración y estado de los túneles existentes, sin cambiar su configuración por defecto. |
| 15 | Comparación previa de directorios, dirección, resultados y conflictos; no cambies reglas de sincronización ni elimines automáticamente. |
| 16–18 | Tema, idioma, accesibilidad, privacidad, servidores conocidos, información y licencias. Los ajustes decorativos de ejemplo solo se incluyen si ya existen o están autorizados. |
| 19 | Boceto **opcional** del monitor en vivo. No lo implementes como parte de este encargo salvo que ya exista y esté documentado; no añadas agente ni servicios externos. |
| M01–M09, T01 | Adaptaciones de teléfono y tableta; aplica sus patrones al resto de los flujos existentes. |

Preserva la separación entre presentación y dominio. Mantén intactos SSH, SFTP, conexiones, terminal, transferencias, editor, túneles, sincronización, persistencia, controles de identidad y reglas de confirmación. No guardes contraseñas ni agregues telemetría o tráfico hacia Felmabit. Usa datos ficticios locales o adaptadores de prueba para las capturas; no uses producción, credenciales reales ni claves del usuario. No agregues contenido ficticio al build del usuario final.

## 4. Implementación y cierre

1. Genera capturas de referencia del **estado inicial de Flutter** en entorno de prueba si arranca. Implementa el shell y los componentes comunes; aplícalos a todo el inventario cubierto en esta misma intervención de UI.
2. Captura la app real con un juego de datos representativo a **1280 × 800**, **1024 × 768** y **390 × 844** según plataforma. Entrega comparación lado a lado o en pares con nombres equivalentes. Además del camino normal, captura falta de perfiles, error de conexión, verificación de huella, conflicto de archivos, cambios sin guardar y transferencias interrumpidas. Prueba claro y oscuro.
3. Corrige diferencias visibles de jerarquía, densidad, legibilidad y navegación. Verifica que no haya textos cortados ni acciones inaccesibles a 390 px o con texto ampliado. No ocultes diferencias funcionales ni declares capturas de plataformas que no pudiste ejecutar.
4. Ejecuta `flutter analyze` y `flutter test` con la configuración real. Añade pruebas de widgets y, donde encaje con la suite, capturas comparables o pruebas golden con datos sintéticos. Verifica navegación, foco, estados asíncronos y preservación de acciones. Actualiza la documentación de diseño existente si corresponde. Devuelve cambios por módulo, pruebas ejecutadas, capturas, diferencias justificadas y bloqueos reales. No realices commit, push, publicación ni pruebas en servidores reales.
