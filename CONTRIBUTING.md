# Contribuir a EstabliSSH

Gracias por colaborar con EstabliSSH.

## Alcance del proyecto

Antes de proponer cambios, lee y respeta:

- `AGENTS.md`
- `README.md`
- `DESIGN.md`
- `docs/01_requisitos_funcionales.md`
- `docs/02_arquitectura_modulos.md`
- `docs/03_diccionario_datos.md`
- `docs/04_seguridad.md`
- `docs/05_protocolos_y_transferencias.md`

La arquitectura, seguridad SSH/SFTP y límites por etapa son obligatorios.

## Flujo recomendado

1. Abrir una propuesta describiendo objetivo, alcance y etapa afectada.
2. Mantener cambios acotados, verificables y sin mezclar etapas no aprobadas.
3. Ejecutar validaciones locales mínimas aplicables:
   - `flutter analyze`
   - `flutter test`
4. Documentar evidencia real (resultado, entorno y limitaciones).

## Reglas de seguridad y privacidad

- No subir secretos, claves privadas, contraseñas ni datos sensibles.
- No desactivar verificación de identidad del servidor SSH.
- No introducir telemetría ni canales externos sin aprobación explícita.
- No usar infraestructura real de usuarios para pruebas automáticas.

## Dependencias y licencias

- Justifica cada dependencia nueva.
- Verifica compatibilidad técnica y de licenciamiento.
- Actualiza `THIRD_PARTY_NOTICES.md` y, cuando aplique, el inventario generado
  por `tool/generate_licensing_audit.py`.

## Traducciones

Para contribuciones lingüísticas, seguir `TRANSLATING.md`.

## Conducta y seguridad

- Conducta comunitaria: `CODE_OF_CONDUCT.md`
- Reporte de vulnerabilidades: `SECURITY.md`
