# EstabliSSH · Seguridad

Aplicar estas reglas desde el primer prototipo. Los [requisitos RF-03 a RF-06](01_requisitos_funcionales.md) cubren identidades y sesiones. Los datos del servidor, los nombres de archivos y la salida de terminal se consideran entradas externas.

## Decisión de confianza

Antes de entregar credenciales a un servidor, validar la negociación SSH y comparar su clave pública con el registro del destino efectivo y puerto. Usar las funciones verificadas de la versión instalada de [DartSSH2](https://pub.dev/packages/dartssh2). Mantener la comprobación de firma activa. Probar que el mecanismo elegido interrumpe la autenticación antes de enviar secretos.

| Resultado | Acción obligatoria |
|---|---|
| Clave revocada | Rechazar incluso si existe una entrada de confianza contradictoria |
| Clave válida conocida | Continuar con la autenticación autorizada |
| Destino desconocido | Mostrar servidor, puerto, algoritmo y huella SHA-256 completa. Pedir comparación por canal independiente y confirmación explícita |
| Destino conocido con clave distinta o algoritmo nuevo sin validar | Bloquear la sesión. Mostrar huellas anterior y nueva. Iniciar la revisión desde la gestión local de confianza |
| Firma inválida, verificación fallida o registro inaccesible | Cerrar y explicar el fallo. No degradar la verificación |

**Rotación legítima.** Obtener la huella del administrador mediante un canal de confianza independiente de la conexión cuestionada. Compararla íntegramente. Registrar la sustitución y revocar la clave retirada en una transacción. Crear una conexión nueva. Las tareas anteriores requieren conciliación del destino y de los parciales. Un alias nuevo no hereda decisiones de confianza automáticamente.

## Credenciales y dispositivo

- Para conexiones temporales solicitar el secreto en memoria y liberar referencias al terminar. Recordarlo exige elección explícita. Nunca conservar respuestas de un solo uso.
- Usar el almacén protegido de la plataforma detrás de `CredentialStore`. Guardar en SQLite solo referencias opacas según el [diccionario](03_diccionario_datos.md). Si el almacén falla, ofrecer introducción manual o cancelar.
- Importar únicamente formatos admitidos. Validar la clave con la biblioteca, conservar su protección y evitar copias temporales. No registrar la frase de contraseña. Separar claramente una clave privada personal de una clave pública de servidor.
- Ocultar secretos en pantalla y evitar su inclusión en volcados, argumentos, rutas, diagnósticos, exportaciones y copias de prueba. Interrumpir reintentos automáticos ante rechazo de credenciales.
- Los metadatos locales pueden revelar infraestructura. Limitar su conservación, ofrecer limpieza del historial y filtrar nombres de usuario, rutas y destinos al exportar diagnósticos. Evitar telemetría automática.

## Límites operativos

| Riesgo | Medida | Verificación |
|---|---|---|
| Escritura fuera del destino | Validar componentes, autorización efectiva y enlaces al abrir y antes de reemplazar. Fallar si no puede asegurarse el límite | Nombres con separadores, rutas absolutas inesperadas y enlaces cambiantes |
| Ejecución accidental | Gestionar archivos mediante SFTP y confirmar pegados multilínea. No ejecutar comandos a partir de nombres | Probar caracteres especiales en un entorno aislado |
| Salida de terminal no confiable | Restringir solicitudes de portapapeles, apertura de enlaces y acciones del sistema | Una secuencia remota no lee el portapapeles ni abre aplicaciones |
| Exposición de un túnel | Enlazar por defecto solo a bucle local. Exigir consentimiento separado para otra interfaz | Inspeccionar dirección efectiva y liberación del puerto |
| Pérdida de datos | Validar versión de origen, destino y parcial. Confirmar acciones destructivas | Modificar el destino entre la vista previa y la escritura |
| Privilegios insuficientes | Mostrar el error con la operación afectada | La denegación no provoca escalada ni reintentos indefinidos |

## Validación antes de distribuir

Usar un servidor desechable, cuentas sin privilegios y secretos de prueba efímeros. Probar la matriz de confianza, suspensión, bloqueo del almacén, cancelación y desconexión. Revisar SQLite, registros y temporales con datos sintéticos identificables. Conservar resultados saneados por plataforma. Si se expone un secreto real, detener su uso, comunicar el alcance sin reproducirlo y coordinar su revocación y sustitución con el responsable.

Referencias de contraste para la implementación [OpenSSH](https://man.openbsd.org/ssh_config), [DartSSH2](https://pub.dev/packages/dartssh2) y [almacenamiento seguro](https://pub.dev/packages/flutter_secure_storage).

## Controles implementados en la etapa 2

- Los secretos nunca se guardan en SQLite: `profiles.secret_ref` e `identities.secret_ref` almacenan sólo referencias opacas.
- El reemplazo de secretos usa operación compensatoria: se escribe primero en almacenamiento seguro, luego se confirma en SQLite y se agenda limpieza en `secret_cleanup` si corresponde.
- La limpieza diferida verifica referencias activas antes de eliminar un secreto físico.
- El estado de disponibilidad del almacén seguro se expone en configuración para evitar falsas garantías de persistencia.
- La confianza de host se administra localmente con prioridad de revocación sobre entradas de confianza conflictivas.

## Controles implementados en la etapa 3

- La verificación de identidad del servidor se ejecuta durante el handshake SSH antes de autenticar, con bloqueo explícito ante revocación o cambio no aprobado.
- El flujo de conexión exige decisión del usuario para hosts desconocidos y registra la confianza aprobada por host y puerto.
- El adaptador de sesiones encapsula `SSHClient`/`SSHSocket` y cierra conexiones al finalizar cada sesión o al liberar el administrador.

## Controles implementados en la etapa 4

- El explorador remoto usa exclusivamente canales SFTP abiertos sobre sesiones SSH autenticadas existentes (`withSftpClient`), sin reconectar ni relanzar autenticación.
- Las operaciones de archivos remotos no usan comandos de shell ni rutas construidas para ejecución remota.
- La eliminación en ambos lados exige una acción explícita del usuario desde la interfaz, con mensaje de confirmación por lote.
- La modificación de permisos locales se declara como capacidad no disponible cuando el entorno no puede garantizar una API segura y portable.

## Controles implementados en las etapas 8 y 9

- Los túneles se crean sobre sesiones SSH autenticadas existentes y no abren una conexión adicional implícita para el mismo perfil.
- La configuración predeterminada de túnel utiliza loopback (`127.0.0.1`) y rechaza exposición externa salvo consentimiento explícito.
- El inicio de túnel valida puertos, direcciones y duplicados activos por combinación de tipo/dirección/puerto.
- La sincronización exige vista previa antes de escritura y revalida evidencia de origen/destino en ejecución; si cambió tras la aprobación pasa a conflicto en lugar de sobrescribir.
- La planificación de sincronización no escribe en disco local ni remoto; solo genera acciones para la cola existente de transferencias.

## RF-19, RF-26 y RF-27

Tratar catálogos locales como datos. No enviar contenido a traductores. Traducir categorías de error sin exponer excepciones ni interpretar instrucciones remotas. Mostrar huellas íntegras y avisos completos. En distribución futura, validar firmas, origen, canal, versión e integridad antes de instalar y rechazar manifiestos alterados.

Los borradores lingüísticos se preparan fuera de la aplicación con textos estáticos. El cliente no necesita traductor, modelo ni conexión para mostrar los recursos. Mantener diagnósticos por código y un mensaje genérico para códigos desconocidos. Las pruebas OpenSSH requieren cotejar la huella suministrada con la del servidor aislado y rechazar cambios. Verificar la autorización de red saliente del sandbox antes de acreditar conectividad en macOS.

La prueba de continuidad RF-18 usa escucha local en 127.0.0.1, prohíbe exposición externa y solicita detener el túnel al salir del bloque de prueba. Requiere un servidor aislado. En la revisión lingüística cotejar la diferencia entre clave desconocida, cambiada y revocada, la comprobación por canal independiente y el consentimiento para exponer un túnel.
