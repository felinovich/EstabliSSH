# Política de seguridad

## Alcance

Esta política aplica al código fuente y artefactos de EstabliSSH.

## Qué reportar

- Fallos de verificación de identidad SSH.
- Exposición de credenciales, secretos o rutas sensibles.
- Bypass de permisos en archivos locales/remotos.
- Errores que permitan ejecutar acciones fuera de alcance.
- Dependencias con vulnerabilidades conocidas.

## Cómo reportar

Mientras no exista una dirección dedicada publicada por el propietario:

1. Reportar de forma privada por un canal acordado con el mantenedor.
2. No publicar pruebas de concepto explotables en canales públicos.
3. Incluir versión, plataforma, pasos de reproducción y severidad estimada.

## Respuesta esperada

- Confirmación de recepción.
- Clasificación del impacto.
- Plan de remediación o mitigación.
- Publicación de aviso cuando la corrección esté disponible.

## Buenas prácticas para reportes

- Usar datos de prueba, no secretos reales.
- Redactar logs para ocultar credenciales y rutas sensibles.
- Evitar escaneo destructivo de infraestructura real.
