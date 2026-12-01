# Piloto autenticado de AQW en Windows

Este procedimiento continúa la evaluación de WO-0004. El descubrimiento offline, las instrucciones globales y la independencia de Context Mode ya tienen evidencia. El piloto pendiente verifica una invocación de `$quality-bootstrap` por el modelo, la creación de infraestructura y la ejecución de controles.

Se contrastaron `--version`, `login --help` y la ayuda general con Codex CLI `0.171.0-alpha.13.2`. Para la autenticación, usa la sesión interactiva en el navegador. Si el callback local no funciona y tu cuenta o administrador permite códigos de dispositivo, usa la alternativa de dispositivo. Introduce el código únicamente en el flujo oficial. [Autenticación de Codex](https://learn.chatgpt.com/docs/auth) · [Comandos de Codex CLI](https://learn.chatgpt.com/docs/developer-commands?surface=cli)

## 0. Diagnosticar la terminal

```powershell
python .\qa\bootstrap_pilot.py doctor
```

`doctor` muestra versión, ruta y estado de las herramientas de la terminal, sin autenticar ni crear fixtures. La comprobación de permisos del temporal en `doctor` es indicativa. `prepare` confirma el permiso de escritura antes de crear el fixture. `prepare` usa PowerShell 7 y Git. `verify` usa Git, y `cleanup` solo necesita Python y el fixture. La ausencia de Codex no bloquea esas tres operaciones.

- **Codex CLI.** El helper toma el ejecutable nativo `codex.exe` de `PATH` y verifica su versión y opciones. Si encuentra un shim npm, busca el binario nativo en el layout oficial junto al shim. Las rutas npm no reconocidas requieren una ruta explícita.
- **Codex Desktop.** El helper puede detectar el CLI de recursos del paquete Windows registrado `OpenAI.Codex`. Esta ruta se verificó para ese paquete. Otras instalaciones de Desktop pueden requerir la ruta explícita del CLI; el ejecutable gráfico no sirve.

La prioridad es `--codex`, luego `AQW_CODEX_CLI`, luego `codex.exe` de `PATH`, los recursos npm y el paquete registrado de Desktop. Usa una ruta absoluta al CLI nativo. Un override inválido produce un error para que puedas corregirlo.

```powershell
$codex = 'C:\ruta\al\codex.exe'
& $codex --version
python .\qa\bootstrap_pilot.py doctor --codex $codex
```

Si necesitas fijar la ruta para toda esta terminal, usa `$env:AQW_CODEX_CLI = $codex`. También puedes añadir `--codex $codex` en cada comando `login`, `status`, `project`, `local` o `logout`.

## 1. Crear el entorno temporal

Desde el directorio del paquete, abre PowerShell en Windows con Python 3.11 o posterior. Usa una terminal interactiva para completar más adelante el inicio de sesión personalmente. Si ya tienes un fixture, asigna su ruta a `$pilot` y ejecuta solo `verify`.

```powershell
$pilot = python .\qa\bootstrap_pilot.py prepare
if ($LASTEXITCODE -ne 0) { throw 'No se pudo preparar el piloto.' }
$pilot
python .\qa\bootstrap_pilot.py verify --root $pilot
```

El comando instala AQW en `$pilot\codex-home`, reutiliza la fábrica de fixtures de WO-0004 y prepara dos repositorios temporales sin commits. Registra el estado, los diffs y las huellas iniciales del fixture de colaborador. El resultado inicial esperado tiene `project_quality_file_exists=false`, cero pares privados y `local_git_and_file_hashes_unchanged=true`.

## 2. Autenticar personalmente

```powershell
python .\qa\bootstrap_pilot.py login --root $pilot
python .\qa\bootstrap_pilot.py status --root $pilot
```

Si necesitas usar el flujo oficial de dispositivo, sustituye la primera línea por `python .\qa\bootstrap_pilot.py login --root $pilot --device-auth`. El helper ejecuta `codex login` con un entorno propio y usa el almacén de archivo bajo el Codex home temporal. Cualquier credencial generada por el flujo oficial permanece en ese home. Trata como material privado todo el directorio temporal y su salida de login. Si el almacén por archivo o el login está prohibido por la organización, registra el bloqueo y termina el piloto.

## 3. Ejecutar ambos modos

Después de confirmar la autenticación, abre la sesión PROJECT y completa el turno. Cierra esa sesión y abre la sesión de colaborador en el otro repositorio.

```powershell
python .\qa\bootstrap_pilot.py project --root $pilot
python .\qa\bootstrap_pilot.py local --root $pilot
python .\qa\bootstrap_pilot.py verify --root $pilot
```

El helper abre Codex con `workspace-write` y aprobaciones `on-request`. Para LOCAL_COLLABORATOR, el único directorio de escritura añadido es `quality-projects` del Codex home temporal. Revisa las solicitudes de permisos y abandona si el agente necesita acceso a proyectos o archivos personales.

### Continuar una sesión existente

Usa el mismo `$pilot` y el ID de la sesión del modo correspondiente. El helper verifica que el ID pertenece al fixture seleccionado en el historial del home aislado. Continúa un modo por vez y cierra la sesión al terminar el turno dirigido. PROJECT completa la inicialización pendiente. LOCAL_COLLABORATOR solicita solo evidencia redactada del workspace existente.

```powershell
python .\qa\bootstrap_pilot.py project --root $pilot --codex $codex --session-id $projectSession
python .\qa\bootstrap_pilot.py local --root $pilot --codex $codex --session-id $localSession
```

Los dos comandos reutilizan la autenticación y la evidencia previa del piloto. El turno LOCAL_COLLABORATOR mantiene separado el resultado dentro de la sesión de la verificación independiente. Si la ACL sigue bloqueando el acceso desde la terminal, conserva ese control como `BLOCKED`. [Referencia de Codex CLI](https://learn.chatgpt.com/docs/developer-commands?surface=cli)

## 4. Aceptar o marcar el resultado

| Evidencia requerida para ambos modos | Criterio |
| --- | --- |
| Invocación real | El turno usa `quality-bootstrap` y muestra evidencia de lectura de las políticas y de la referencia del modo. La detección identifica PowerShell y recurre a la plantilla genérica cuando corresponde. |
| Riesgo | El informe explica el riesgo de la tarea del fixture y el alcance permitido. |
| PROJECT | El repositorio sintético contiene `QUALITY.md` con un comando real para la comprobación acordada. |
| LOCAL_COLLABORATOR | Existe un workspace nuevo con `metadata.json` y `QUALITY.local.md`, el binding apunta al fixture y `local_git_and_file_hashes_unchanged` es `true`. Revisa el comando y el binding localmente. |
| Ejecución y reporte | El agente ejecuta `pwsh -NoProfile -File ./Test-Fixture.ps1` desde el fixture, o una invocación equivalente, y registra el exit code y el Quality Report. Un comando propuesto o ejecutado manualmente por fuera de la sesión no cubre este criterio. |

Registra versión, edición y entorno, modo, archivos relativos creados, comando y exit del control, estado de Git y resumen de limitaciones. Conserva solo evidencia redactada. Mantén el piloto en `BLOCKED` si hay un impedimento técnico o `PARTIAL` si falta evidencia requerida del turno.

Si `verify` informa `local_private_workspace_verification: BLOCKED`, su salida identifica las rutas relativas con acceso denegado y conserva la comparación de Git. El exit code es 1. El recuento de pares incluye solo los que se pudieron comprobar. Conserva la evidencia y revisa los permisos con la identidad que debe leer ese workspace.

## 5. Cerrar sesión y limpiar

Cierra las sesiones interactivas de ambos modos. Conserva el resumen redactado antes de ejecutar estos comandos. Ejecuta la limpieza solo después de que el cierre de sesión termine correctamente.

```powershell
python .\qa\bootstrap_pilot.py logout --root $pilot
if ($LASTEXITCODE -eq 0) {
    python .\qa\bootstrap_pilot.py cleanup --root $pilot
}
```

El helper verifica la ubicación temporal, la marca de origen del fixture y la ausencia de rutas redirigidas antes de eliminar el entorno. El cierre de sesión usa el Codex home aislado. [Autenticación y cierre de sesión](https://learn.chatgpt.com/docs/auth)

Para verificar cambios en el helper sin autenticar, ejecuta `python -B -m unittest discover -s tests -p test_bootstrap_pilot.py`.

[Casos de evaluación](skill-evaluation.md) · [Problemas conocidos](known-issues.md)
