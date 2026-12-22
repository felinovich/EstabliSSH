# EstabliSSH · Protocolos y transferencias

La conexión SSH transporta canales independientes para SFTP, terminal y redirección de puertos. Negociar capacidades por sesión. No deducir permisos a partir del sistema operativo remoto. Aplicar siempre la [política de confianza](04_seguridad.md).

## Ciclo de sesión

```text
desconectada → conectando → verificando identidad → autenticando → conectada
conectada → reconectando → conectando
cualquier estado activo → cerrando → desconectada
fallo → error → cierre o nuevo intento autorizado
```

Asignar un identificador por sesión y una generación por conexión. Rechazar respuestas tardías de generaciones anteriores. Aplicar tiempos máximos configurables por operación. Limitar la espera creciente a fallos transitorios. Un rechazo de autenticación o de identidad requiere intervención. Tras reconectar, abrir canales nuevos, consultar permisos y volver a leer los directorios. Nunca reproducir pulsaciones, comandos ni escrituras de resultado incierto.

## Operaciones SFTP

Mantener rutas remotas POSIX y ubicaciones locales independientes. Para cada directorio, enumerar por lotes cuando la biblioteca lo permita y reutilizar atributos disponibles. Distinguir archivo, directorio, enlace y tipo desconocido. Consultar el enlace sin seguirlo antes de eliminar o recorrer. Una operación no admitida devuelve un error de capacidad. Las funciones de renombrado con reemplazo y preservación de atributos requieren comprobación específica.

## Cola persistente

Una tarea representa un archivo y pertenece a un lote. Registrar directorios vacíos como operaciones de creación dentro del plan. Usar límites configurables, inicialmente dos archivos por servidor y cuatro en total como propuesta para medir. Respetar la equidad entre sesiones y reservar capacidad para navegación. Ver [campos y restricciones](03_diccionario_datos.md).

| Estado persistido | Significado y transición |
|---|---|
| `pending` | Espera capacidad. Pasa a `preparing` o `cancelling` |
| `preparing` | Verifica acceso, versiones y colisiones. Pasa a `running`, `attention`, `skipped`, `failed` o `cancelling` |
| `running` | Transfiere bloques. Puede pasar a `paused`, `attention`, `failed`, `cancelling` o `completed` |
| `paused` | Se conserva un punto comprobable. Volver mediante `preparing` o cancelar |
| `attention` | Requiere decisión o nueva autorización. Permite preparar, omitir o cancelar |
| `cancelling` | Detener nuevas operaciones y cerrar recursos. Conciliar resultado antes de `cancelled` o `attention` |
| `failed` | Conservar código de error. Un reintento explícito vuelve a `pending` |
| `completed`, `skipped`, `cancelled` | Estados finales distintos. Una repetición crea otra tarea |

### Escritura y confirmación

1. Resolver el destino y permisos. Detectar colisiones por normalización, mayúsculas, nombres reservados y coincidencia con la fuente. Si hay ambigüedad, pasar a `attention`.
2. Comprobar las versiones de origen y destino. Registrar evidencia y crear un parcial exclusivo asociado a la tarea dentro de la carpeta autorizada. Nunca truncar un parcial ajeno.
3. Transferir por bloques con memoria acotada. Esperar confirmación de las escrituras antes de avanzar el contador. Guardar puntos de recuperación periódicos. No confundir bytes enviados con bytes confirmados.
4. Cerrar y verificar el parcial, el tamaño esperado y la integridad adicional que pueda demostrarse. Volver a comprobar origen y destino. Si alguno cambió, guardar el parcial y pedir intervención.
5. Publicar mediante renombrado seguro cuando esté disponible. Si el servidor no garantiza reemplazo seguro, explicar el riesgo y ofrecer otro nombre o cancelación. Evitar borrar previamente el original.
6. Verificar el destino final y persistir el resultado antes de actualizar el explorador. Eliminar únicamente parciales propios cuya limpieza sea segura.

### Recuperación tras interrupción

Al arrancar, revisar tareas en preparación, ejecución o cancelación. Si el destino pudo publicarse antes del fallo, comprobarlo primero. Declarar éxito solo con evidencia suficiente. Revalidar perfil, identidad del servidor, permisos, versión de fuente, destino y contenido del prefijo parcial. El tamaño coincidente por sí solo resulta insuficiente. Ante duda ofrecer reinicio desde cero con confirmación o guardar con otro nombre.

Ejemplo de prueba con una fuente de 100 MiB, 40 MiB confirmados y un parcial de 44 MiB. Verificar los bytes disponibles y el registro. Reanudar desde 40 MiB solo si se valida ese prefijo y puede descartarse o reescribirse con seguridad el excedente propio. Si cambió la fuente, pasar a `attention`.

### Progreso

Mostrar bytes confirmados divididos por tamaño conocido. Ante tamaño desconocido, mostrar bytes y velocidad sin porcentaje. Un archivo vacío termina al verificarse su creación. Calcular velocidad con diferencias de bytes sobre tiempo monotónico y estimar duración solo con velocidad positiva y total conocido. Mostrar fallos y omisiones por separado.

## Terminal, editor y túneles

- **Terminal.** Solicitar pseudoterminal, sincronizar filas y columnas, decodificar UTF-8 de forma incremental y acotar el historial en memoria. Al cerrar, liberar solo ese canal. La desconexión deja la pestaña en estado final legible.
- **Editor.** Registrar versión base y codificación al abrir. Conservar saltos de línea y detectar binarios. Si cambia la versión, ofrecer comparar, recargar con confirmación o guardar una copia. Reutilizar el procedimiento de escritura segura.
- **Túneles.** Mostrar sentido, dirección de escucha efectiva y destino. Controlar puertos ocupados, cierre y permisos. Habilitar variantes remotas o dinámicas únicamente si se han probado. No restablecer exposiciones externas automáticamente.

## Sincronización unidireccional

Comparar rutas relativas bajo dos raíces autorizadas. Aplicar exclusiones antes del recorrido, omitir enlaces y detectar colisiones. Clasificar cada entrada como crear, copiar, actualizar, conservar, excluir o resolver conflicto. Una fecha distinta no demuestra por sí sola qué contenido debe prevalecer. Mostrar sentido, acciones, bytes conocidos y conflictos antes de escribir. Mantener lo exclusivo del destino. Tras aprobar el plan, volver a validar cada entrada y enviar las operaciones a la cola.

Prueba mínima con cuatro archivos. Uno idéntico debe conservarse, uno nuevo debe copiarse, uno modificado en el destino tras la aprobación debe quedar en conflicto y uno exclusivo del destino debe permanecer intacto. Repetir la comparación tras completar el lote para comprobar que no se vuelven a copiar archivos ya conciliados.

## Estado actual respecto a las etapas 3 a 7

En esta etapa ya se activan sesiones SSH reales con verificación de identidad y autenticación sobre perfiles persistidos, además del explorador SFTP, cola de transferencias, terminal y editor remoto.

Implementado:

- conexión SSH real por perfil con estados de ciclo de vida y sesiones concurrentes;
- verificación de host key integrada al flujo de conexión, con aprobación explícita para servidor desconocido y reemplazo deliberado para rotación de clave;
- autenticación por contraseña, clave privada y modo interactivo cuando aplica;
- desconexión y reconexión controladas por sesión.

Implementado en etapa 4:

- explorador remoto SFTP con listado, atributos y operaciones básicas (crear directorio, renombrar, mover y eliminar según tipo);
- resolución de directorio inicial remoto y navegación por rutas POSIX;
- canales SFTP de vida corta sobre la sesión SSH activa, cerrados al terminar cada operación.

Implementado en etapa 5:

- cola persistente de transferencias en SQLite con estados y progreso;
- subida/descarga en segundo plano desde selección local/remota;
- cancelación y reintento de tareas desde la vista `/transfers`.

Implementado en etapa 6:

- apertura de canal shell por sesión (`openShellSession`) con entrada/salida en tiempo real;
- cierre independiente del canal de terminal sin cerrar la sesión SSH completa.

Implementado en etapa 7:

- apertura y guardado de archivos remotos de texto;
- guardado seguro por archivo temporal y rename, con detección de conflicto remoto por tamaño/fecha.

Implementado en etapa 8:

- gestión de túneles locales/remotos/dinámicos sobre sesiones SSH activas;
- validación de puertos y direcciones, más bloqueo de exposición externa sin consentimiento explícito;
- detención de túneles y liberación de recursos al cerrar la sesión asociada.

Implementado en etapa 9:

- comparación y vista previa unidireccional local→remoto y remoto→local;
- exclusiones por patrón básico y preservación predeterminada de elementos exclusivos del destino;
- ejecución del plan reutilizando la cola de transferencias existente con revalidación previa.

Pendiente para validación de entorno:

- pruebas E2E OpenSSH de túneles y sincronización (requieren `ESTABLISSH_TEST_SSH_*`);
- verificación formal multiplataforma fuera del anfitrión disponible (Windows/Linux y dispositivos iOS/iPadOS/Android reales).

## RF-18 a RF-21

Localizar en presentación los estados de conexión y cola y las categorías de fallo. Mantener códigos, UTC, bytes enteros, puertos, rutas, comandos, respuestas del servidor y documentos originales. Formatear fechas, porcentajes, tamaños, velocidades y estimaciones regionalmente sin confundir unidades binarias y decimales. El idioma no debe alterar canales, progreso ni planes.

La terminal decodifica UTF-8 en flujo para conservar caracteres partidos entre paquetes. LocaleFormats convierte UTC a hora local para mostrar fechas y utiliza intl con respaldo español por tipo de dato. Diferencia kB y KiB, conserva los bytes exactos y omite estimaciones sin tasa positiva finita. Los formatos de velocidad y tiempo restante requieren mediciones reales para mostrarse. La cola no sintetiza esas mediciones. Los plurales ICU de elementos, eliminaciones, sesiones y transferencias se generan desde ARB. En ruso y ucraniano comprobar one, few, many y other.

Para comprobar RF-18, listar por SFTP antes y después del cambio con el túnel local activo. Verificar también que el archivo transferido conserva sus bytes y que la edición sin guardar no cambia el contenido remoto. El estado activo del túnel no demuestra por sí mismo el paso de tráfico. Comprobarlo por separado en el entorno aislado.
