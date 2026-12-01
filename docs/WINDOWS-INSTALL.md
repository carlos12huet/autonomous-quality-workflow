# Instalar y administrar AQW en Windows

Ejecuta los comandos desde el directorio del paquete con Windows PowerShell 5.1 o PowerShell 7 en Windows. Usa una cuenta de usuario con permisos de escritura en la ubicación elegida.

[English installation guide](installation.md) · [Solución de problemas](troubleshooting.md)

| Operación | Comando |
| --- | --- |
| Previsualizar instalación | .\install.ps1 -WhatIf |
| Instalar o comprobar una instalación idéntica | .\install.ps1 |
| Previsualizar actualización | .\install.ps1 -Update -WhatIf |
| Actualizar una instalación administrada | .\install.ps1 -Update |
| Previsualizar desinstalación | .\uninstall.ps1 -WhatIf |
| Desinstalar archivos intactos administrados por AQW | .\uninstall.ps1 |

Ambos scripts aceptan **-CodexHome** y **-Confirm**. Por ejemplo, ejecuta **.\install.ps1 -CodexHome 'C:\Sandbox\Codex local' -WhatIf** para revisar un destino alternativo. El argumento explícito tiene prioridad sobre **CODEX_HOME** y el valor predeterminado del perfil de Windows. El destino debe usar una ruta absoluta con letra de unidad y su directorio padre debe existir.

## Archivos administrados

Para verificar una instalación, vuelve a ejecutar `.\install.ps1 -WhatIf` con el mismo paquete y destino. El plan debe mostrar la versión instalada e indicar que no se necesitan cambios. Comprueba además el bloque AQW en `AGENTS.md`, el estado en `.aqw/state.json` y el recibo en `.aqw/transaction.json`.

El instalador valida los hashes SHA-256 de las 19 entradas del manifiesto. Los hashes comprueban integridad frente al manifiesto distribuido y carecen de una firma del publicador. Para regenerarlos tras editar el payload, ejecuta **.\scripts\Update-InstallManifest.ps1**. Git preserva los bytes del payload para mantener los hashes entre checkouts.

AQW agrega un bloque delimitado al inicio de **AGENTS.md** y conserva el contenido previo, la codificación y los finales de línea. Admite UTF-8 con o sin BOM y UTF-16 LE/BE con BOM. Un archivo preexistente vacío sigue existiendo al desinstalar. Un archivo creado por AQW se conserva si contiene instrucciones externas.

El estado en **.aqw/state.json** registra la versión y el hash de cada archivo o bloque bajo gestión. La presencia de un nombre coincidente, de un bloque sin estado válido o de un encabezado AQW legacy genera un conflicto. Una actualización exige propiedad verificable y rechaza modificaciones locales y downgrades. La desinstalación conserva archivos y bloques editados, mantiene sus registros y devuelve un código distinto de cero si quedan elementos pendientes. La administración de Context Mode y de la configuración de Codex se hace por separado.

## Respaldos y recuperación

Antes de cambiar los archivos administrados, AQW guarda copias de los bytes afectados y un inventario de hashes en **.aqw/backups/&lt;id&gt;/**. Cada transacción deja un recibo en su directorio y el último se registra en **.aqw/transaction.json**. Los respaldos pueden incluir instrucciones privadas de AGENTS.md o estado local. Guárdalos dentro de tu entorno privado.

Ante un error durante las escrituras, AQW trata de revertirlas y registra **rolled-back** o **rollback-partial**. Un estado **prepared** después de una interrupción o un **rollback-partial** requiere revisar el diario y los respaldos con atención antes de intentar otra operación. La actualización y la desinstalación dejan los respaldos y recibos disponibles.

## Pruebas

La [configuración de calidad del proyecto](../QUALITY.md) describe cómo ejecutar la suite con Pester 4.10.1 aislado. La suite crea y limpia sus propios homes temporales de Codex.
