# EstabliSSH · Requisitos funcionales

Los identificadores RF vinculan las funciones con las [etapas](../AGENTS.md) y las pruebas. Las capacidades dependen de los permisos locales, de la cuenta remota y del servidor. No existe una cuenta central de EstabliSSH.

## Catálogo de aceptación

| ID | Etapa | Comportamiento esperado | Prueba observable |
|---|---:|---|---|
| RF-01 | 1 | Seleccionar raíz visual por plataforma y distribución por espacio | Al reducir la ventana se mantiene la pestaña y cambia el número de paneles cuando sea necesario |
| RF-02 | 2 | Crear, buscar, modificar y borrar perfiles con alias, destino, usuario, puerto y método | Tras reiniciar se conserva el perfil. Se rechazan host vacío y puerto fuera de 1–65535 |
| RF-03 | 2 | Importar identidades compatibles y recordar secretos solo por elección | Al cancelar la importación no quedan referencias huérfanas. Una identidad compartida sobrevive al borrado de un perfil |
| RF-04 | 2–3 | Administrar confianza por servidor y puerto | Una clave desconocida requiere decisión. Una clave modificada impide autenticar |
| RF-05 | 3 | Conectar con contraseña, clave o diálogo interactivo si está disponible | Probar aceptación, rechazo, cancelación y tiempo agotado con diagnósticos diferenciados |
| RF-06 | 3 | Mantener varias sesiones del mismo perfil | Cerrar una no altera el directorio ni los canales de la otra |
| RF-07 | 4 | Explorar, ordenar, filtrar el listado, mostrar ocultos y guardar marcadores | La búsqueda solo considera el directorio cargado. Si caduca el acceso local se solicita de nuevo |
| RF-08 | 4 | Crear carpetas, renombrar, mover, eliminar y gestionar permisos o enlaces compatibles | Un fallo de permisos conserva la fila y explica la causa. Eliminar un enlace preserva su destino |
| RF-09 | 5 | Subir y descargar archivos y árboles con seguimiento por lote | Comparar contenido de ida y vuelta con archivos vacíos, grandes y nombres Unicode |
| RF-10 | 5 | Cancelar, resolver colisiones y recuperar tareas interrumpidas | Tras cerrar abruptamente y cambiar la fuente, el parcial no se reutiliza sin validación |
| RF-11 | 6 | Operar una terminal interactiva por canal y ajustar sus dimensiones | Verificar acentos, redimensionado, pegado de varias líneas y cierre con una transferencia activa |
| RF-12 | 7 | Abrir, modificar y guardar texto remoto | Un cambio externo bloquea el reemplazo automático y preserva la edición local |
| RF-13 | 8 | Administrar túneles autorizados | Un puerto ocupado produce un error recuperable. Detener libera el puerto |
| RF-14 | 9 | Comparar y sincronizar en un sentido con exclusiones | La vista previa no escribe. Los archivos exclusivos del destino permanecen intactos |
| RF-15 | 9 | Preservar contexto ante suspensión, rotación o pérdida de permisos | Revalidar acceso y sesión al regresar. Marcar interrupciones sin declarar éxito |
| RF-16 | 10 | Entregar evidencia por destino, versión y función | Cada prueba indica resultado, entorno y limitaciones. Distinguir pendiente de aprobado |

## Flujos de referencia

### Primera conexión

1. Elegir perfil o conexión temporal. Proponer el puerto 22 y validar los campos.
2. Verificar la identidad según [seguridad](04_seguridad.md). Si se cancela, cerrar el transporte y conservar intacto el registro de confianza.
3. Autenticar y solicitar SFTP. Si solo está disponible la terminal, indicarlo y permitir usarla. Si la cuenta solo admite SFTP, mantener el explorador operativo.
4. Abrir la ruta inicial autorizada. Si falla, ofrecer el directorio inicial de la cuenta.

### Transferencia con colisión

Al seleccionar varios archivos, identificar la carpeta de destino y mostrar los conflictos. Preguntar por defecto. Permitir omitir, renombrar o reemplazar. Aplicar una decisión al resto únicamente por petición explícita y dentro del lote. Resumir éxitos, omisiones, cancelaciones y errores por separado. El reintento de fallidos conserva los éxitos.

### Cierre con trabajo activo

Cerrar una vista mantiene las tareas independientes. Al desconectar una sesión, enumerar ediciones pendientes, transferencias y túneles afectados. Permitir volver, esperar las tareas o confirmar la interrupción tras resolver las ediciones. En una interrupción forzada, seguir el [procedimiento de recuperación](05_protocolos_y_transferencias.md).

## Alcance

La primera entrega cubre SSH y SFTP directos. Las variantes de túneles dependen de pruebas de capacidad. Quedan fuera la versión web, los demás protocolos, la sincronización bidireccional automática y la ejecución con privilegios elevados. El estado de avance se registra solamente en [AGENTS.md](../AGENTS.md).

## Estado de implementación verificado (Etapa 2)

- **RF-02:** implementado con persistencia Drift, validación de formulario y pruebas unitarias/integración local de repositorios.
- **RF-03:** implementado para importación, deduplicación por huella y administración local de identidades con secretos opcionales.
- **RF-04 (alcance de etapa 2):** implementado el almacenamiento, evaluación y revocación local de confianza; la verificación durante conexión real queda para etapa 3.

## Estado de implementación verificado (Etapa 3)

- **RF-04 (alcance de etapa 3):** implementada la verificación de identidad durante la negociación SSH, con bloqueo por revocación, rechazo por cambio no aprobado y confirmación explícita de servidores desconocidos.
- **RF-05:** implementado el establecimiento de sesión real con `dartssh2` para autenticación por contraseña, clave privada y flujo interactivo cuando el servidor lo exige.
- **RF-06:** implementado el administrador de sesiones concurrentes, con sesiones independientes por perfil y ciclo de vida completo de conexión, reconexión y cierre.

## Estado de implementación verificado (Etapa 4)

- **RF-07:** implementado el explorador local/remoto con navegación por directorios, historial, ordenación, filtro local por nombre, visibilidad de ocultos y marcadores persistentes.
- **RF-08:** implementadas operaciones de administración en ambos lados (crear carpeta, renombrar, mover y eliminar) con confirmación en acciones destructivas; permisos y enlaces simbólicos expuestos según capacidad real del adaptador.

## Estado de implementación verificado (Etapas 5, 6 y 7)

- **RF-09:** implementadas transferencias SFTP encoladas para subida/descarga de archivos y directorios desde la UI, con progreso en bytes y persistencia local del estado.
- **RF-10:** implementadas cancelación y reintento de tareas desde la cola; se conservan parciales `.establissh.part` durante la transferencia y se publica destino final mediante rename al completar.
- **RF-11:** implementada terminal SSH interactiva en `/terminal` sobre la sesión activa, con lectura/escritura de flujo y cierre independiente del canal.
- **RF-12:** implementado editor remoto en `/editor` con lectura/escritura de texto, detección de binario y bloqueo de guardado ante conflicto por cambio remoto detectado.

## Estado de implementación verificado (Etapas 8, 9 y 10)

- **RF-13:** implementada administración de túneles en `/tunnels` con creación, edición, inicio y detención de túneles locales/remotos/dinámicos sobre sesiones SSH existentes; validación de puertos y direcciones; y bloqueo de exposición externa sin consentimiento explícito.
- **RF-14:** implementada sincronización unidireccional con comparación previa, exclusiones, clasificación de acciones y ejecución sobre la cola de transferencias existente; la vista previa no realiza escrituras.
- **RF-15:** implementada revalidación de condiciones antes de ejecutar cada acción de sincronización (sesión activa, evidencia de origen/destino y cambios posteriores a la vista previa) con paso a conflicto cuando la evidencia no coincide.
- **RF-16:** implementada trazabilidad de evidencia en AGENTS y documentación técnica actualizada para etapas 1–10; se mantiene distinción explícita entre verificado y pendiente en plataformas o entornos no disponibles.

## Ampliación del catálogo

| ID | Etapa | Clase | Descripción | Conducta esperada | Aceptación y evidencia | Restricción |
|---|---|---|---|---|---|---|
| RF-17 | 11 | funcional | Detección y selección | Recorrer preferencias en orden y admitir elección manual | Prueba de variantes y segundo idioma compatible | Español al agotar opciones |
| RF-18 | 11 | funcional | Persistencia y cambio dinámico | Restaurar la elección Drift y actualizar en vivo | Reinicio y prueba OpenSSH con canal, cola, edición y plan intactos | Sin recrear servicios ni enrutador |
| RF-19 | 11 | funcional | Cobertura integral | Traducir todos los módulos y avisos | Inventario, ARB completos y revisión de significado | Sin traducir datos externos |
| RF-20 | 11 | técnico | Formatos y plurales | Aplicar región y categorías ICU | Casos numéricos incluidos 11, 21 y 22 en ruso y ucraniano | Mantener unidades y UTC |
| RF-21 | 11 | técnico | Compatibilidad lingüística | Cargar 17 idiomas en cuatro familias | Matriz de controles, Unicode, lectores y escalas sin errores | Respaldo por componente |
| RF-22 | 12 | funcional | Identidad visual | Presentar EstabliSSH y Felmabit coherentemente | Capturas aprobadas de inicio, iconos y Acerca de por destino | Conservar raíces |
| RF-23 | 13 | legal | GPL-3.0-only y código abierto | Determinar derechos y entregar fuentes y avisos | Inventario compatible y aprobación documentada | Sin inventar titulares |
| RF-24 | 14 | legal | Documentación y web | Ofrecer guías y políticas localizables | Revisar enlaces y contrastar privacidad con tráfico real | Sitio independiente |
| RF-25 | 15 | distribución | Empaquetado | Instalar artefactos de cada destino | Registro de instalación limpia y arranque | Permisos mínimos |
| RF-26 | 15 | técnico | Firma e integridad | Verificar procedencia de cada paquete | Informe de firmas y rechazo de copia alterada | Custodia externa de claves |
| RF-27 | 16 | funcional | Actualizaciones | Confirmar versión autorizada por canal | Prueba de rechazo de manifiesto inválido | Respetar tiendas |
| RF-28 | 16 | distribución | Pruebas de distribución | Recuperar tras interrupciones | Matriz de migración y reinstalación sin pérdida inesperada | Datos desechables |
| RF-29 | 17 | técnico | Auditoría final | Contrastar etapas 1 a 16 con evidencia | Informe por plataforma sin hallazgos bloqueantes abiertos | No extrapolar simulaciones |
| RF-30 | 17 | distribución | Publicación oficial | Entregar fuentes y paquetes aprobados | Acta de autorización y cotejo de artefactos | Nunca publicar automáticamente |

### Verificación de RF-17 a RF-21

Usar `test/localization_test.dart` para preferencias, reapertura de Drift, cambios en vivo, conservación de estado, formatos, plurales, Unicode y raíces simuladas. Complementar RF-19 con `test/catalog_test.dart`, el validador estricto y revisión humana por idioma. RF-18 exige además `integration_test/locale_openssh_test.dart` con servidor aislado y comprobar continuidad real en dispositivo. Para RF-21 comprobar también lectores, teclado, foco y glifos nativos. La [matriz de avance](../AGENTS.md) separa las comprobaciones automáticas de estas verificaciones.

En RF-18 verificar que un archivo seleccionado y la posición de desplazamiento sobreviven al cambio. Para el túnel local comprobar el mismo servicio, la misma instancia activa y el cierre controlado tras la prueba. En RF-19 distinguir presencia de claves, equivalencia semántica y aprobación de las variantes lingüísticas. En RF-21 probar selección filtrada mediante teclado y el respaldo de cada delegado.
