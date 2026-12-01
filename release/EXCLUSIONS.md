# Exclusiones del candidato de release

El [inventario positivo](distribution-files.txt) establece los únicos archivos autorizados para el ZIP y el futuro índice inicial.

| Exclusión | Motivo |
| --- | --- |
| `.git/`, índices, objetos y refs locales | Metadatos internos e historial fuera del paquete fuente. |
| `.codex/`, `.aqw/`, `auth.json`, archivos `.env`, registros o sesiones | Estado de instalación, autenticación o configuración privada. |
| `quality-projects/`, workspaces, fixtures ejecutados, backups, `reports/` y evidencia cruda | Resultados y datos específicos del entorno de validación. El código para recrear fixtures genéricos sí figura en el inventario. |
| Informes `WO-0001-REPORT.md` a `WO-0005-REPORT.md`, `docs/WO-0004-EVIDENCE.md` y reportes de cierre y release | Evidencia operativa interna. El resumen distribuible está en las [notas alfa](NOTES-v0.1.0-alpha.1.md) y los [problemas conocidos](../docs/known-issues.md). |
| Binarios, paquetes descargados, dependencias instaladas, cachés, entornos virtuales, ZIP históricos y sus hashes | Artefactos generados o herramientas externas. |
