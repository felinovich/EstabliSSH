# Guía de traducciones

EstabliSSH incluye 17 catálogos locales y funciona sin conexión para la capa
de texto de la aplicación.

## Alcance

- Idioma base: español (`app_es.arb`).
- Cada idioma debe conservar:
  - claves,
  - placeholders,
  - pluralización ICU,
  - semántica de mensajes de seguridad.

## Flujo de trabajo

1. Ejecutar:
   - `flutter pub get`
2. Editar el catálogo `lib/l10n/app_<código>.arb`.
3. Regenerar localizaciones:
   - `flutter gen-l10n`
4. Validar:
   - `dart run tool/validate_localizations.dart`
   - `dart run tool/validate_localizations.dart --strict`
5. Ejecutar verificaciones del proyecto:
   - `flutter analyze`
   - `flutter test`

## Reglas de calidad

- No cambiar nombres de placeholders.
- No borrar categorías ICU obligatorias (`other` y las que aplique el idioma).
- No traducir tokens técnicos sensibles (rutas, huellas, códigos de error) si
  altera su interpretación operativa.
- Verificar advertencias de seguridad con hablantes competentes.

## Cobertura y revisión humana

La presencia de una clave en ARB no equivale a validación lingüística final.
Registrar por separado:

- cobertura técnica,
- revisión por hablantes,
- incidencias de terminología.

## Referencias

- Estado de catálogos y evidencia: `AGENTS.md` (etapa 11).
- Reglas de localización y fallback: `README.md` y `docs/01_requisitos_funcionales.md`.
