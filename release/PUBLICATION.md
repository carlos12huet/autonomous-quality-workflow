# Plan de publicación de AQW

El candidato experimental se prepara con repositorio GitHub inicialmente privado y sin archivos autogenerados. Cualquier operación Git o GitHub indicada aquí queda pendiente de autorización explícita.

## Metadatos

| Campo | Valor |
| --- | --- |
| Repositorio | `autonomous-quality-workflow` |
| Visibilidad inicial | Privada |
| Rama inicial | `main` |
| Descripción | Risk-based quality engineering framework for AI coding agents, with automated bootstrap, testing policies, evidence-based verification and bounded execution. |
| Topics | `codex`, `ai-agents`, `software-quality`, `quality-engineering`, `automated-testing`, `developer-tools`, `test-automation`, `powershell`, `ci-cd`, `agentic-development` |
| Licencia | [MIT local](../LICENSE) |
| Versión interna | `0.1.0` en `VERSION` y `install-manifest.json` |
| Etiqueta sugerida | `v0.1.0-alpha.1` para un GitHub Release experimental marcado como prerelease |

## Revisión del índice y primer commit

Tras autorización, desde la raíz del repositorio, con Gitleaks 8.24.3 disponible en PATH:

```powershell
$inventory = 'release/distribution-files.txt'
$expected = @(Get-Content -LiteralPath $inventory)
git status --short --branch
git symbolic-ref --short HEAD
if ($LASTEXITCODE -ne 0) { throw 'No se pudo identificar HEAD.' }
if ((git symbolic-ref --short HEAD) -cne 'main') { throw 'Se esperaba main.' }
git --literal-pathspecs add --pathspec-from-file=$inventory
if ($LASTEXITCODE -ne 0) { throw 'Falló el staging.' }
$staged = @(git -c core.quotePath=false diff --cached --name-only)
if ($LASTEXITCODE -ne 0) { throw 'No se pudo leer el índice.' }
if (Compare-Object -ReferenceObject $expected -DifferenceObject $staged -CaseSensitive) {
    throw 'El índice difiere del inventario autorizado.'
}
git diff --cached --check
if ($LASTEXITCODE -ne 0) { throw 'El diff contiene errores.' }
git diff --cached
```

Revisa el diff completo. Exporta el índice exacto a un directorio temporal nuevo para escanear los bytes que entrarían en el commit. Conserva la salida redactada y retira después el directorio de inspección según tu procedimiento local.

```powershell
$scan = Join-Path ([IO.Path]::GetTempPath()) ('aqw-staged-' + [Guid]::NewGuid())
@'
from pathlib import Path
import subprocess
import sys

root = Path(sys.argv[1])
root.mkdir()
inventory = subprocess.check_output(
    ["git", "show", ":release/distribution-files.txt"]
).decode("utf-8").splitlines()
for name in inventory:
    destination = root / name
    destination.parent.mkdir(parents=True, exist_ok=True)
    destination.write_bytes(subprocess.check_output(["git", "show", ":" + name]))
'@ | python - $scan
if ($LASTEXITCODE -ne 0) { throw 'No se pudo exportar el índice.' }
gitleaks dir --redact=100 --exit-code 1 $scan
if ($LASTEXITCODE -ne 0) { throw 'El escaneo del índice requiere revisión.' }
git commit -m 'feat: initial release candidate of Autonomous Quality Workflow'
```

## Repositorio privado y primer push

1. Crea el repositorio vacío como privado en GitHub. Deja desactivada la generación de README, `.gitignore` y licencia.
2. Revisa el propietario y la URL de ese repositorio. Una vez autorizado el primer push, configura `origin` y confirma su destino.
3. Inspecciona el workflow Windows de GitHub Actions. Registra los resultados de ambas ediciones y revisa omisiones, cobertura, artefactos y códigos de salida. Corrige y verifica solo los fallos concretos que aparezcan.

```powershell
$approvedUrl = Read-Host 'URL aprobada del repositorio privado'
git remote add origin $approvedUrl
if ($LASTEXITCODE -ne 0) { throw 'No se pudo configurar origin.' }
git remote get-url origin
```

Después de comprobar visualmente que `origin` apunta al repositorio privado aprobado, ejecuta `git push -u origin main`.

## Decisión posterior de release

- **`v0.1.0-alpha.1`** · Revisa CI remoto, privacidad, seguridad y las limitaciones del piloto. Obtén aceptación expresa de los riesgos residuales y autorización independiente para etiqueta, prerelease y cualquier cambio de visibilidad. Usa las [notas alfa](NOTES-v0.1.0-alpha.1.md).
- **`v0.1.0`** · Requiere piloto satisfactorio en ambos modos, CI remoto satisfactorio, revisión de seguridad y privacidad y resolución de los pendientes incompatibles con el alcance anunciado. Usa las [notas de versión validada](NOTES-v0.1.0.md).
- Conserva `0.1.0` como versión interna. El parser actual admite tres componentes numéricos. La etiqueta Git y la designación de GitHub Release se administran por separado.

[Inventario](distribution-files.txt) · [Exclusiones](EXCLUSIONS.md) · [Procedencia](PROVENANCE.md) · [Borradores de issues](ISSUES.md)
