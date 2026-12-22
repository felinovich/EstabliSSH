# Avisos de terceros

Este archivo se genera para trazabilidad técnica de etapa 13.

- Generado: `2026-12-22T17:22:42.153267+00:00`
- Licencia principal del código propio: `GPL-3.0-only`.
- Paquetes hosted detectados: `147`
- Paquetes transitivos hosted: `124`

## Resumen de licencias detectadas (paquetes hosted)

| Licencia detectada | Cantidad |
|---|---:|
| Apache-2.0 | 5 |
| BSD-2-Clause | 4 |
| BSD-3-Clause | 95 |
| LGPL-3.0 | 10 |
| MIT | 33 |

## Dependencias directas de ejecución

| Componente | Versión | Licencia detectada | Tipo |
|---|---|---|---|
| crypto | 3.0.8 | BSD-3-Clause | pub (direct main) |
| cupertino_ui | 1.1.8 | BSD-3-Clause | pub (direct main) |
| dartssh2 | 2.22.5 | MIT | pub (direct main) |
| drift | 2.34.4 | MIT | pub (direct main) |
| file_picker | 10.2.4 | MIT | pub (direct main) |
| fluent_ui | 4.18.2+1 | BSD-3-Clause | pub (direct main) |
| flutter_riverpod | 3.5.0 | MIT | pub (direct main) |
| flutter_secure_storage | 9.2.4 | BSD-3-Clause | pub (direct main) |
| freezed_annotation | 3.1.0 | MIT | pub (direct main) |
| go_router | 18.2.1 | BSD-3-Clause | pub (direct main) |
| intl | 0.20.3 | BSD-3-Clause | pub (direct main) |
| json_annotation | 4.12.0 | BSD-3-Clause | pub (direct main) |
| material_ui | 1.14.0 | BSD-3-Clause | pub (direct main) |
| path | 1.9.1 | BSD-3-Clause | pub (direct main) |
| path_provider | 2.1.7 | BSD-3-Clause | pub (direct main) |
| sqlite3_flutter_libs | 0.5.42 | MIT | pub (direct main) |
| yaru | 12.0.0 | LGPL-3.0 | pub (direct main) |

## Dependencias directas de desarrollo

| Componente | Versión | Licencia detectada | Tipo |
|---|---|---|---|
| build_runner | 2.15.1 | BSD-3-Clause | pub (direct dev) |
| drift_dev | 2.34.0 | MIT | pub (direct dev) |
| flutter_lints | 6.0.0 | BSD-3-Clause | pub (direct dev) |
| freezed | 3.2.5 | MIT | pub (direct dev) |
| json_serializable | 6.15.2 | BSD-3-Clause | pub (direct dev) |
| mocktail | 1.0.5 | MIT | pub (direct dev) |

## Dependencias nativas detectadas (iOS/macOS)

| Componente | Licencia detectada | Evidencia |
|---|---|---|
| csqlite | Public-Domain-like (SQLite blessing) | `build/ios/SourcePackages/checkouts/CSQLite/LICENSE.md` |
| dkcamera | MIT | `build/ios/SourcePackages/checkouts/DKCamera/LICENSE` |
| dkimagepickercontroller | MIT | `build/ios/SourcePackages/checkouts/DKImagePickerController/LICENSE` |
| dkphotogallery | MIT | `build/ios/SourcePackages/checkouts/DKPhotoGallery/LICENSE` |
| sdwebimage | MIT | `build/ios/SourcePackages/checkouts/SDWebImage/LICENSE` |
| swiftygif | MIT | `build/ios/SourcePackages/checkouts/SwiftyGif/LICENSE` |
| tocropviewcontroller | MIT | `build/ios/SourcePackages/checkouts/TOCropViewController/LICENSE` |

## Obligaciones generales a verificar antes de publicar

- Conservar avisos de copyright y licencia de terceros.
- Incluir textos legales requeridos por los componentes redistribuidos.
- Confirmar compatibilidad de distribución en tiendas (especialmente iOS/macOS/Android).
- Confirmar titularidad jurídica del proyecto y revisión legal final de redistribución por plataforma.
- Verificar obligaciones específicas de dependencias LGPL de terceros (por ejemplo, yaru).

## Limitaciones de esta auditoría

- Detección basada en heurística local de textos de licencia.
- El resultado **no sustituye** revisión jurídica formal.
- Dependencias nativas se auditan con la evidencia disponible en este entorno.

## Reproducción

```bash
python3 tool/generate_licensing_audit.py
```
