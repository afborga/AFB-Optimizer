<div align="center">

**English**　·　[Español](README.es.md)

# AFB Optimizer

**Know when to open one more app on a low-spec Windows PC.**

Windows 11 x64　·　C++ / Win32　·　PowerShell 7　·　[MIT](LICENSE)

**[Download ZIP](https://github.com/afborga/AFB-Optimizer/archive/refs/heads/main.zip)**　·　[Quick start](#quick-start)　·　[Benchmarks](#benchmarks)　·　[Report an issue](https://github.com/afborga/AFB-Optimizer/issues)

</div>

You have a browser, VS Code and WSL open on an 8 GB laptop. You’re about to start Blender. Do you have room?

AFB puts CPU, available memory and active apps in the Windows notification area. In the **NORMAL** profile, the launcher warns you before opening a fourth heavy app. You can continue or cancel. Your running apps stay open.

> **Interface language** — The app and installer are in Spanish. The table below maps the shortcuts to their functions.

## Quick start

**Try the monitor first.** Extract the ZIP and double-click `AFB.exe`. Click the colored dot near the clock to see resource usage, switch profiles or quit. Check the hidden icons menu if you don’t see it.

**Install the full suite.** Quit the portable monitor first. Open PowerShell 7 in the extracted folder as your regular user. The first command previews the installation. The second installs it.

```powershell
.\Instalar.ps1 -WhatIf
.\Instalar.ps1
```

| Desktop shortcut | What it does |
|---|---|
| **AFB - Monitor** | Samples usage every five seconds. Click the tray icon and choose **Ver consumo y aplicaciones** for details. |
| **AFB - Abrir programa** | Pick an EXE to check resource limits before launching it. |
| **AFB-Optimizer** | Compare measurements, review startup entries and system errors, or adjust visual effects. |

The installer backs up files it replaces and uses `%LOCALAPPDATA%\AFB-Recursos`. It leaves automatic startup off. The executable is unsigned. Review the [installer](Instalar.ps1) and [source](AFB.cpp) before running them.

## Pick a profile

| Profile | Best for | Heavy apps | Medium apps | RAM warning → critical |
|---|---|---:|---:|---:|
| ECO | Reading and email | 1 | 2 | 65% → 80% |
| **NORMAL** | Everyday work | 3 | 4 | 75% → 85% |
| DESARROLLO | Editor, terminal and WSL | 3 | 5 | 80% → 90% |
| EXCLUSIVO | One demanding task | 1 | 1 | 85% → 92% |

🟢 Within limits　 🟡 RAM warning　 🟠 App limit exceeded　 🔴 Critical memory or sustained CPU load

The monitor groups known process names. Five Chrome processes count as one app. Unknown names don’t count toward the app limits, but their memory still affects the RAM gauge. Only the AFB launcher can warn you **before** opening an EXE. Apps opened elsewhere are detected at the next sample.

## Benchmarks

AFB started on a two-core Intel Celeron J3060 with 8 GB of RAM. The first PowerShell monitor used enough CPU to compete with the apps it was watching. That prompted a rewrite in native C++.

| Monitor | Resident memory | Average CPU |
|---|---:|---:|
| PowerShell prototype | 178 MiB | 6.51% |
| **Native C++** | **9.64 MiB** | **0.13%** |

These are measurements of the monitor itself on one PC. The native run sampled memory 12 times over 60 seconds. CPU is process CPU time divided by elapsed time and logical processor count. The prototype memory figure is a single reading. Results vary with system load.

**Test your PC.** In AFB-Optimizer, option `0` saves the first baseline. Repeat the same workload and choose `10` to compare. Option `99` restores the backed-up visual settings.

## Privacy and safety

Reports stay on your PC and can include paths, app names and system messages. Review them before sharing. Save your work before requesting a close in option `8`. Shutting down WSL interrupts **all** running Linux distributions and jobs.

<details>
<summary><strong>Build and test from source</strong></summary>

Run in PowerShell 7 on Windows x64 with Zig 0.14.1 from the project folder.

```powershell
zig cc -x c++ -std=c++17 -fno-exceptions -fno-rtti -Os -s "-Wl,--subsystem,windows" AFB.cpp -luser32 -lshell32 -lgdi32 -lcomdlg32 -o AFB-local.exe
$prueba = Start-Process .\AFB-local.exe -ArgumentList '--test' -Wait -PassThru
$prueba.ExitCode
```

Expected exit code is `0`. The installer validates the SHA-256 of the distributed executable. Locally built binaries may have a different hash.

</details>

**Want to add an app?** [Open an issue](https://github.com/afborga/AFB-Optimizer/issues) with the process name and your suggested category.
