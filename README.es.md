<div align="center">

[English](README.md)　·　**Español**

# AFB Optimizer

**¿Da para abrir otra aplicación? Mirá cuánta memoria te queda antes de decidir.**

Windows 11 x64　·　C++ / Win32　·　PowerShell 7　·　[MIT](LICENSE)

**[Descargar ZIP](https://github.com/afborga/AFB-Optimizer/archive/refs/heads/main.zip)**　·　[Primeros pasos](#primeros-pasos)　·　[Mediciones](#mediciones)　·　[Informar un problema](https://github.com/afborga/AFB-Optimizer/issues)

</div>

Tenés abiertos el navegador, VS Code y WSL en una computadora con 8 GB de RAM. Querés abrir Blender. ¿Cuánto margen te queda?

AFB muestra el uso de CPU, la memoria disponible y las aplicaciones activas desde la bandeja de Windows. Con el perfil **NORMAL**, el lanzador te avisa antes de abrir una cuarta aplicación pesada. Podés continuar o cancelar. Las aplicaciones que ya tenías abiertas siguen funcionando.

> **Todo en español** — El monitor, el lanzador y el menú de diagnóstico están en español.

## Primeros pasos

**Probá el monitor sin instalar.** Extraé el ZIP y hacé doble clic en `AFB.exe`. Tocá el punto de color junto al reloj para ver el consumo, cambiar de perfil o salir. Si no lo ves, buscá entre los iconos ocultos.

**Instalá la suite completa.** Primero cerrá el monitor portátil. Abrí PowerShell 7 en la carpeta extraída con tu usuario habitual. El primer comando muestra qué haría el instalador y el segundo lo ejecuta.

```powershell
.\Instalar.ps1 -WhatIf
.\Instalar.ps1
```

| Acceso del escritorio | Para qué sirve |
|---|---|
| **AFB - Monitor** | Mide el consumo cada cinco segundos. Elegí **Ver consumo y aplicaciones** en el icono de la bandeja. |
| **AFB - Abrir programa** | Elegí un EXE para comprobar los límites antes de abrirlo. |
| **AFB-Optimizer** | Compará mediciones, revisá el inicio y los errores del sistema o ajustá los efectos visuales. |

El instalador respalda los archivos que reemplaza y usa `%LOCALAPPDATA%\AFB-Recursos`. El inicio automático queda desactivado. El ejecutable se distribuye sin firma digital. Revisá el [instalador](Instalar.ps1) y el [código fuente](AFB.cpp) antes de ejecutarlos.

## Elegí un perfil

| Perfil | Uso sugerido | Pesadas | Moderadas | RAM aviso → crítica |
|---|---|---:|---:|---:|
| ECO | Lectura y correo | 1 | 2 | 65 % → 80 % |
| **NORMAL** | Uso diario | 3 | 4 | 75 % → 85 % |
| DESARROLLO | Editor, terminal y WSL | 3 | 5 | 80 % → 90 % |
| EXCLUSIVO | Una tarea exigente | 1 | 1 | 85 % → 92 % |

🟢 Dentro del límite　 🟡 Aviso de RAM　 🟠 Exceso de aplicaciones　 🔴 Memoria crítica o CPU alta sostenida

El monitor agrupa los procesos que reconoce por nombre. Cinco procesos de Chrome cuentan como una aplicación. Los nombres desconocidos quedan fuera del conteo, pero su consumo sí se refleja en la RAM. Solo el lanzador de AFB puede avisarte **antes** de abrir un EXE. El monitor detecta las aplicaciones conocidas abiertas por otros medios en la próxima medición.

## Mediciones

AFB nació en una PC con un Intel Celeron J3060 de dos núcleos y 8 GB de RAM. El primer monitor en PowerShell consumía tanta CPU que competía con los programas que medía. Por eso reescribimos el monitor en C++ nativo.

| Monitor | Memoria residente | CPU promedio |
|---|---:|---:|
| Prototipo PowerShell | 178 MiB | 6,51 % |
| **C++ nativo** | **9,64 MiB** | **0,13 %** |

Medimos el consumo del propio monitor en una PC. Para la versión nativa tomamos 12 muestras de memoria en 60 segundos. Calculamos la CPU dividiendo el tiempo de procesador del proceso por el tiempo transcurrido y la cantidad de procesadores lógicos. El dato de memoria del prototipo es una lectura puntual. Los resultados varían según la carga del equipo.

**Medí tu equipo.** En AFB-Optimizer, la opción `0` guarda la primera referencia. Repetí la misma carga de trabajo y elegí `10` para comparar. La opción `99` restaura los ajustes visuales respaldados.

## Privacidad y seguridad

Los informes quedan en tu PC y pueden incluir rutas, nombres de aplicaciones y mensajes del sistema. Revisalos antes de compartirlos. Guardá el trabajo antes de solicitar un cierre desde la opción `8`. Apagar WSL interrumpe **todas** las distribuciones y tareas Linux activas.

<details>
<summary><strong>Compilar y probar desde el código fuente</strong></summary>

Desde la carpeta del proyecto, usá PowerShell 7 en Windows x64 con Zig 0.14.1.

```powershell
zig cc -x c++ -std=c++17 -fno-exceptions -fno-rtti -Os -s "-Wl,--subsystem,windows" AFB.cpp -luser32 -lshell32 -lgdi32 -lcomdlg32 -o AFB-local.exe
$prueba = Start-Process .\AFB-local.exe -ArgumentList '--test' -Wait -PassThru
$prueba.ExitCode
```

El código de salida esperado es `0`. El instalador verifica el SHA-256 del ejecutable distribuido. Una compilación local puede tener un hash diferente.

</details>

**¿Falta una aplicación?** [Abrí un issue](https://github.com/afborga/AFB-Optimizer/issues) con el nombre del proceso y la categoría que sugerís.
