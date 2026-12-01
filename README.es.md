# Autonomous Quality Workflow

**Risk-based quality engineering for AI coding agents.**

[English](README.md) · [Documentación](docs/README.md) · [Ejemplos](examples/README.md)

Autonomous Quality Workflow (AQW) da a los agentes de programación una forma repetible de determinar qué evidencia necesita un cambio. Combina políticas basadas en riesgo, perfiles tecnológicos, procedimientos para preparar infraestructura reproducible y reportes que registran qué controles se ejecutaron. Ayuda a evitar tanto la verificación insuficiente de cambios sensibles como la repetición de comprobaciones costosas ante cambios menores. La revisión humana del cambio y de sus evidencias sigue siendo necesaria.

## Inicio rápido

Desde el directorio del paquete, usa una ubicación de Codex con permisos de escritura. La instalación se probó en Windows PowerShell 5.1 y PowerShell 7.6.9. Los controles de cada proyecto requieren sus herramientas, entornos y servicios reales.

```powershell
.\install.ps1 -WhatIf
.\install.ps1
.\install.ps1 -WhatIf
```

1. Revisa el primer plan y resuelve los conflictos antes de aplicar cambios. El destino se resuelve a partir de `-CodexHome`, luego `CODEX_HOME` y finalmente `%USERPROFILE%\.codex`.
2. Con el mismo paquete y destino, la última previsualización debe mostrar la versión instalada e indicar que AQW ya está en el estado solicitado. El bloque administrado y `.aqw/state.json` aportan evidencia adicional.
3. Abre el repositorio en Codex e invoca `$quality-bootstrap`. Indica **PROJECT** si quieres una configuración compartida o **LOCAL_COLLABORATOR** si quieres verificación privada.
4. Sigue trabajando con Codex normalmente. Por ejemplo, pídele clasificar el riesgo y verificar un cambio con los comandos registrados, y reportar la evidencia y los controles bloqueados.

Para actualizar una instalación administrada, ejecuta `.\install.ps1 -Update -WhatIf` y luego `.\install.ps1 -Update` desde el paquete nuevo. Para desinstalar, previsualiza con `.\uninstall.ps1 -WhatIf` y aplica con `.\uninstall.ps1`. Usa el mismo `-CodexHome` si trabajas con un destino alternativo. La [guía de instalación en español](docs/WINDOWS-INSTALL.md) describe los respaldos y la recuperación.

## Flujos y modos

**AQW** define la política. **`$quality-bootstrap`** es la skill de Codex que inspecciona el repositorio y guía la configuración de infraestructura de calidad. Selecciona el modo, identifica herramientas y propone o prepara comandos y configuración dentro del alcance autorizado. Un proyecto ya configurado puede aplicar las políticas durante el trabajo habitual. Cuando existe una configuración inicializada, pide a Codex `quality fast`, `quality normal` o `quality deep` para que resuelva y ejecute sus comandos registrados. Son solicitudes a Codex.

| Modo | Cuándo elegirlo | Dónde vive la infraestructura |
| --- | --- | --- |
| **PROJECT** | El equipo controla el repositorio y quiere compartir los controles. | `QUALITY.md` y herramientas o CI autorizados en el repositorio. |
| **LOCAL_COLLABORATOR** | Se requiere verificación privada en un repositorio compartido o externo. | Espacio privado verificado con `QUALITY.local.md` y `metadata.json`. Una comprobación de limpieza de Git protege el trabajo existente. |

En un proyecto nuevo, establece el baseline aplicable dentro de la configuración autorizada. En legacy, registra los hallazgos existentes y utiliza el ratchet para impedir regresiones. Combina todos los perfiles aplicables a cada aplicación o servicio. React/Vite con TypeScript usa el perfil React/Vite. Una app Next.js independiente añade el suyo. Si se detecta Electron, se activan los controles correspondientes del perfil React/Vite.

AQW incluye perfiles de [PHP/Laravel](quality/profiles/php-laravel.md), [TypeScript/Next.js](quality/profiles/typescript-next.md), [C#/.NET](quality/profiles/dotnet.md), [Java/Spring](quality/profiles/java-spring.md), [Python/FastAPI](quality/profiles/python-fastapi.md) y [React/Vite con controles condicionales de Electron](quality/profiles/react-vite.md).

## Riesgo, controles y evidencia

Clasifica cada cambio como **LOW**, **NORMAL**, **HIGH** o **CRITICAL**. Selecciona los controles aplicables de pruebas, lint, análisis, compilación, cobertura, seguridad, arquitectura y E2E críticos. Los umbrales base incluyen **90 % de líneas cambiadas**, **85 % de ramas cambiadas**, **80 % de MSI** y **90 % de Covered MSI** cuando corresponda. Consulta la [política de calidad](docs/quality-policy.md) y los [niveles de riesgo](docs/risk-levels.md).

- **Bucle de desarrollo.** Ejecuta pruebas focalizadas y comprobaciones del alcance afectado mientras implementas.
- **Bucle de certificación.** Con el cambio estable, pasa por FAST, NORMAL y los controles DEEP aplicables. Para mutación, empieza con un piloto pequeño y concéntrate en la lógica crítica cambiada.
- **Eficiencia.** Aplica presupuestos de tiempo y reutiliza evidencia mientras su alcance y sus entradas sigan vigentes. El límite por defecto es una ejecución inicial y hasta dos reintentos correctivos por control, cada uno con información nueva. Mutación tiene un aviso a los 30 minutos acumulados y un corte interactivo predeterminado a los 45.
- **Quality Report.** Registra riesgo, controles, alcance, resultados, evidencia faltante, CI y tiempos. `PASS` exige evidencia de los controles aplicables. Consulta la [política de ejecución](docs/execution-policy.md) y los [reportes de ejemplo](examples/README.md).

## Límites actuales

El paquete implementa la instalación y el control de propiedad. Los controles de cada proyecto dependen de herramientas del repositorio o de una configuración autorizada. Un control aporta evidencia tras ejecutarse y producir un resultado verificable. El instalador se validó en Windows. La actualización rechaza configuraciones AQW manuales y archivos administrados editados. [Context Mode](docs/context-mode.md) es una integración externa opcional. Este candidato para Windows es experimental. El CI histórico de Windows aprobó los controles de instalación y distribución. Quality se mantiene en PARTIAL. Consulta las limitaciones de los pilotos autenticados en [problemas conocidos](docs/known-issues.md) y [notas de la versión preliminar](release/NOTES-v0.1.0-alpha.1.md). El contenido original de AQW se distribuye bajo [MIT](LICENSE).
