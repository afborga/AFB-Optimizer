# AFB Suite

Monitor y lanzador de aplicaciones para Windows 11 x64 con poca memoria. Incluye una herramienta de diagnóstico en PowerShell 7. La interfaz está en español.

## Uso rápido

Descargá y extraé la carpeta completa. Cerrá cualquier versión anterior del monitor desde su icono. En PowerShell 7, dentro de la carpeta, ejecutá como usuario habitual

```powershell
.\Instalar.ps1 -WhatIf
.\Instalar.ps1
```

El instalador copia la suite a `%LOCALAPPDATA%\AFB-Recursos`, respalda los archivos que reemplaza y crea tres accesos en el escritorio. El ejecutable se distribuye sin firma digital. Revisá el código antes de ejecutarlo.

| Acceso | Función |
|---|---|
| AFB - Monitor | Muestra el consumo en la bandeja cada cinco segundos. Hacé clic para cambiar de perfil o salir. |
| AFB - Abrir programa | Permite elegir un EXE y avisa antes de superar un límite. |
| AFB-Optimizer | Ofrece mediciones, revisión del inicio, errores de Windows y ajustes visuales reversibles. |

Las alertas son orientativas. El monitor agrupa procesos conocidos por nombre y permite abrir una aplicación aunque se supere el límite. Las aperturas externas al lanzador solo se detectan después de iniciarse. No se habilita el inicio automático.

| Perfil | Pesadas | Moderadas | Aviso RAM | Alerta RAM |
|---|---:|---:|---:|---:|
| ECO | 1 | 2 | 65 % | 80 % |
| NORMAL | 3 | 4 | 75 % | 85 % |
| DESARROLLO | 3 | 5 | 80 % | 90 % |
| EXCLUSIVO | 1 | 1 | 85 % | 92 % |

## Diagnóstico y privacidad

La opción 0 guarda una referencia local y la 10 compara mediciones. Usá una carga de trabajo similar. La opción 99 restaura los ajustes visuales. Guardá el trabajo antes de solicitar cierres desde la opción 8. Apagar WSL interrumpe todas las distribuciones y sus procesos.

Los informes pueden contener nombres de aplicaciones, rutas y mensajes del sistema. Revisalos antes de compartirlos. El monitor nativo lee el perfil junto al EXE y el script usa la carpeta de instalación.

## Desarrollo

Para compilar desde la carpeta del proyecto con Zig 0.14.1 en Windows x64 y probar el binario generado en forma independiente

```powershell
zig cc -x c++ -std=c++17 -fno-exceptions -fno-rtti -Os -s "-Wl,--subsystem,windows" AFB.cpp -luser32 -lshell32 -lgdi32 -lcomdlg32 -o AFB-local.exe
$prueba = Start-Process .\AFB-local.exe -ArgumentList '--test' -Wait -PassThru
$prueba.ExitCode
```

El código de salida esperado es 0. El instalador comprueba el SHA-256 del EXE distribuido. Una compilación propia puede tener un hash distinto.
