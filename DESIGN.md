# EstabliSSH · Diseño e interacción

La tarea principal es transferir un archivo entre dos ubicaciones sin confundir el origen, el destino ni la sesión activa. La interfaz debe mantener visibles esas tres referencias durante la operación. Ver [requisitos](docs/01_requisitos_funcionales.md) y [arquitectura](docs/02_arquitectura_modulos.md).

## Sistema visual

| Destino | Biblioteca | Convenciones |
|---|---|---|
| Windows | `fluent_ui` | Panel lateral, barra de acciones, menús contextuales, Ctrl y F2 |
| Linux | `yaru` | Cabecera Yaru, selección múltiple y atajos de escritorio |
| macOS | `cupertino_ui` | Barra lateral, herramientas por ventana, menús y Cmd |
| iOS | `cupertino_ui` | Navegación por profundidad, acciones táctiles y áreas seguras |
| iPadOS | `cupertino_ui` | Columnas adaptables, puntero y teclado externo |
| Android | `material_ui` | Navegación Material, botón Atrás y acciones contextuales |

Usar tipografía y colores semánticos del sistema. Reservar letra monoespaciada para terminal, editor, huellas y rutas cuando facilite su lectura. Admitir tema del sistema, claro y oscuro. Conservar el contraste del texto seleccionado, los indicadores de foco y los errores. Comunicar cada estado con texto e icono además del color.

## Espacio de trabajo

```text
[Conexiones]    [Sesión activa] [Otra sesión] [+]
                [Archivos] [Terminal] [Editor]
                Local                  Remoto · alias
                Ruta local             Ruta remota
                Selección              Selección
                Subir →                ← Descargar
                Transferencias · progreso y acciones
```

Esquema para ventanas amplias. Mostrar el dispositivo local y el servidor remoto con etiquetas persistentes. Cada panel conserva ruta, orden, selección y desplazamiento por sesión. La barra de acciones opera sobre el panel con foco. El menú contextual identifica su elemento antes de aplicar una acción colectiva.

Elegir dos paneles cuando ambos puedan mostrar nombre, acciones y ruta sin recortes críticos. Plegar primero la barra lateral y después pasar a un panel con selector Local/Remoto. En modo compacto, al pulsar Subir o Descargar, mostrar destino, cantidad y política de conflictos antes de confirmar. Conservar la selección al cambiar la distribución. El cambio de tamaño nunca crea otra sesión.

## Pantallas y mensajes

| Vista | Acción principal | Estado alternativo |
|---|---|---|
| Conexiones | Nuevo perfil o Conectar | Sin perfiles, ofrecer crear el primero |
| Perfil | Guardar o conectar una vez | Indicar el campo inválido y conservar datos válidos |
| Identidad del servidor | Comparar huella completa y decidir | Si cambió, bloquear y dirigir a Servidores de confianza |
| Archivos | Abrir, seleccionar y transferir | Distinguir carpeta vacía, permiso denegado y desconexión |
| Cola | Consultar destino y progreso | Mostrar motivo y recuperación segura por tarea |
| Terminal | Escribir y seleccionar | Indicar sesión cerrada y ofrecer una nueva |
| Editor | Guardar | Marcar cambios pendientes y ofrecer comparar si cambió el original |
| Túneles | Iniciar o detener | Mostrar enlace local, destino y error de puerto |
| Sincronización | Revisar plan y confirmar | Separar conflictos y elementos omitidos |
| Ajustes | Tema, claves y confianza | Mostrar si el almacén seguro está inaccesible |

Al perder una conexión, mantener visibles las rutas anteriores como información desactualizada y desactivar escrituras hasta volver a comprobarlas. En acciones destructivas, nombrar el destino y el número de elementos. Usar verbos precisos como “Eliminar 3 archivos” y enfocar inicialmente Cancelar. Reservar avisos breves para resultados que no exijan decisión.

## Pruebas de interacción

- Verificar ejemplos de 360, 768 y 1440 píxeles lógicos de ancho, además de redimensionamiento continuo, texto al doble y ambas orientaciones. Son medidas de prueba, sin imponer cortes fijos.
- Recorrer con teclado toda la conexión y una transferencia. Devolver el foco al control de origen al cerrar un diálogo. En terminal, respetar las combinaciones que corresponden al servidor.
- Comprobar que un lector de pantalla identifica nombre, tipo, selección, dirección de copia y estado final. Evitar anuncios por cada bloque transferido.
- Probar nombres largos, Unicode, rutas profundas, teclado visible y ventanas divididas. Permitir consultar el nombre completo cuando se acorte visualmente.
- Verificar claro y oscuro en las cuatro familias. Probar por separado macOS, iPhone e iPad.

## Implementación base de la Etapa 1

La raíz visual se resuelve desde `AppPlatform`: Windows usa Fluent, Linux usa Material con Yaru, macOS e iOS/iPadOS usan Cupertino UI y Android usa Material UI. El tamaño disponible se clasifica en compacta, media y ampliada mediante `DeviceCapabilities`; las páginas no consultan `Platform` directamente.

## Implementación actual de la Etapa 2

- Conexiones: lista reactiva de perfiles con búsqueda, alta, edición y eliminación confirmada.
- Identidades SSH: listado local, importación de clave privada con `file_picker`, renombrado y eliminación con bloqueo cuando existe vinculación.
- Servidores de confianza: listado de claves registradas y revocación explícita de entradas confiables.
- Ajustes: persistencia de tema, idioma y límites de concurrencia con recuperación al reiniciar.

Los formularios muestran validaciones de host, puerto, usuario, ruta POSIX y consistencia de autenticación. La opción de recordar secreto se mantiene desactivada por defecto y sólo se habilita con consentimiento explícito.

## Implementación actual de la Etapa 4

- Se añadió la vista `/files` con dos paneles simultáneos (local y remoto) en ventanas amplias.
- El panel remoto requiere seleccionar una sesión SSH conectada y reutiliza su transporte para abrir canales SFTP.
- Ambos paneles mantienen ruta actual, historial de navegación, filtros, ordenación, selección múltiple y estado de carga/error.
- Las acciones de administración se muestran de forma explícita (crear, renombrar, mover, eliminar, permisos) y nunca simulan capacidades ausentes.
- Se incorporó acceso a marcadores persistentes por lado (local/remoto) para saltar a rutas frecuentes.

## Implementación actual de las Etapas 8 y 9

- Se añadió la vista `/tunnels` para administrar configuraciones de túnel por sesión, con estados visibles y acciones de inicio/detención.
- La interfaz de túneles muestra tipo, escucha efectiva y destino; la exposición externa requiere confirmación explícita.
- Se añadió la vista `/synchronization` con comparación previa obligatoria, selección de operaciones y ejecución posterior.
- La vista previa de sincronización distingue conservar/copiar/actualizar/excluir/conflicto con etiqueta textual, sin depender solo de color.

## RF-17 a RF-22

Junto al tema, ofrecer idioma del sistema y autoglotónimos sin banderas, búsqueda y selección accesible con teclado. Permitir varias líneas y desplazamiento en ventanas estrechas. Conservar avisos completos, foco y edición. Probar textos expandidos, fuentes del sistema con sustitución local, marcas combinadas, griego y cirílico. Anunciar acciones y errores en el idioma activo y formatear cantidades según región. Validar de 320 a 1920 píxeles y texto al doble. La futura identidad de EstabliSSH y Felmabit abarca inicio, iconos, Acerca de y capturas accesibles por plataforma sin sustituir las raíces.

El selector de Configuración muestra la búsqueda y las opciones en la misma pantalla. La selección sigue la preferencia guardada. Los formularios deben conservar los valores al traducirse, permitir ajustar las etiquetas y desplazar el contenido cuando crece. Verificar especialmente el formulario de perfiles y el panel de sesiones a 320 píxeles con escala de texto 2. Comprobar glifos, foco y lectura de los controles de respaldo en cada sistema real.

Al probar el selector, filtrar por código y recorrer con Tab y Entrar los resultados. Verificar la etiqueta semántica del nombre nativo y el estado seleccionado. Comprobar también la posición del listado y las casillas de archivos tras cambiar de idioma. Una prueba automatizada del árbol semántico debe complementarse con lectura en dispositivo.

## Identidad visual oficial (Etapa 12.1)

Variante principal activa: símbolo de terminal (`assets/branding/symbols/establissh-symbol-terminal.png`).  
Variante alternativa oficial: símbolo de red (`assets/branding/symbols/establissh-symbol-network.png`).

Paleta base de marca:

| Rol | HEX | RGB |
|---|---|---|
| Azul oscuro principal | `#0B2A4A` | `11, 42, 74` |
| Verde azulado | `#1AB7B3` | `26, 183, 179` |
| Turquesa claro | `#7EECEA` | `126, 236, 234` |
| Fondo claro | `#F4FAFF` | `244, 250, 255` |
| Fondo oscuro | `#071B2E` | `7, 27, 46` |
| Monocromo oscuro | `#0A1D33` | `10, 29, 51` |

Reglas de uso:

- Logotipo horizontal: fondos claros `assets/branding/logos/light/`, fondos oscuros `assets/branding/logos/dark/`, monocromo en `assets/branding/logos/monochrome/`.
- Icono de aplicación: `assets/branding/icons/app-icon-master-1024.png`; no incluir texto dentro del icono.
- Símbolo en estados vacíos y secciones de producto: preferir `EstabliSSHSymbol` y evitar repetición decorativa.
- Pantallas de inicio: usar símbolo centrado con fondo de marca, sin animaciones artificiales.
- No sustituir colores semánticos de control de cada plataforma por colores de marca.

Usos incorrectos:

- Estirar o recortar el logotipo.
- Mezclar símbolo terminal y símbolo de red en un mismo lockup.
- Incrustar la lámina original completa como icono.
- Recolorear el logotipo fuera de variantes claras/oscuras/monocromas definidas.

## Espacio de trabajo adaptativo de Flutter

La paleta de las superficies se aplica desde [workspace.dart](lib/core/ui/adaptive/workspace.dart). La identidad gráfica de la etapa 12.1 mantiene sus variantes. Cada ejecución conserva su raíz visual y sus selectores de plataforma. El tema Material que reciben los controles compartidos y los diálogos también sigue la luminosidad elegida bajo Fluent y Cupertino.

| Función | Claro | Oscuro |
|---|---|---|
| Fondo y panel | `#F3F6F8` y `#FFFFFF` | `#101A26` y `#142331` |
| Texto y borde | `#182938` y `#D7E2E9` | `#E8F1F5` y `#2A4052` |
| Acción y selección | `#0B6458` y `#D9F6ED` | `#79EED8` y `#20453F` |

A 1280 × 800 con texto normal, la barra lateral ocupa 232 píxeles lógicos. La cabecera mide 61 y la barra de estado 32. Los paneles tienen radio 12, márgenes horizontales de 28 y separación de 14. Las filas del explorador parten de 38 con separador y crecen según el contenido. En ventanas compactas se puede alternar entre Local y Remoto. El menú de cada panel contiene operaciones, marcadores y archivos ocultos. El selector de orden está junto a la búsqueda.

La navegación inferior da acceso directo a Conexiones, Explorador, Terminal y Transferencias. El menú de más opciones incluye Sesiones SSH. Configuración se puede cerrar para regresar al contexto previo. Si desde allí se elige otro módulo, el editor original comprueba los cambios pendientes antes de salir.

### Matriz de revisión visual

| Referencias | Rutas y estados de la aplicación | RF |
|---|---|---|
| 01–05, 20–21, M01–02 | `/connections` administra perfiles y autenticación. `/keys` administra identidades. `/sessions` conecta, solicita la verificación y muestra el error. Ante una clave cambiada solo se permite rechazar. | 02–06 |
| 06–07, 22, M03, T01 | `/files` muestra una o dos ubicaciones, selección, filtro y ausencia de sesión. | 01, 07–08, 15 |
| 08–09, M05 | `/transfers` muestra progreso confirmado, conflicto, fallo y acciones de la cola. El conflicto queda en la cola según la política existente. | 09–10 |
| 10–12, M04, M06 | `/terminal` conserva Xterm3. `/editor` muestra el documento y confirma antes de descartar cambios. | 11–12 |
| 13–15, M07–08 | `/tunnels` permite configurar el túnel. `/synchronization` conserva comparación y ejecución separadas. | 13–15 |
| 16–18, M09 | `/settings` incluye idioma, apariencia, concurrencia, disponibilidad del almacén, Acerca de y acceso a licencias de Flutter. `/known-hosts` conserva la revocación explícita. | 04, 17–22 |
| 19 | El monitor opcional queda fuera del encargo. | — |

Para reproducir las capturas locales en macOS, crear la carpeta de salida y ejecutar la [prueba de widgets](test/workspace_test.dart) desde la raíz.

```sh
mkdir -p private/revision
flutter test --dart-define=UI_OUTPUT=private/revision test/workspace_test.dart
```

El nombre de cada PNG combina ancho, tema y escenario. Las pruebas usan fuentes locales de sustitución, datos sintéticos y adaptadores en memoria. La prueba de licencias abre la vista del paquete y regresa. Las capturas se conservan fuera de Git. Revisar por separado fuentes del sistema, teclado, lectores de pantalla y selectores de archivos en dispositivos reales.
