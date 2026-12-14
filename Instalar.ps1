#requires -Version 7.0
[CmdletBinding(SupportsShouldProcess)]
param()
$ErrorActionPreference = 'Stop'
$destino = Join-Path $env:LOCALAPPDATA 'AFB-Recursos'
$escritorio = [Environment]::GetFolderPath('Desktop')
$pwsh = (Get-Command pwsh.exe -CommandType Application | Select-Object -First 1).Source
$exe = Join-Path $destino 'AFB.exe'
$script = Join-Path $destino 'AFB-Optimizer.ps1'
$origen = Join-Path $PSScriptRoot 'AFB.exe'
$hash = (Get-FileHash -LiteralPath $origen).Hash
if ($hash -ne 'C5575B483B1E92402AD330F5212F778E36107689ECEA35993EC4EAE22CECF754') {
    throw 'El ejecutable no coincide con la versión distribuida.'
}
if (!(Test-Path -LiteralPath "$PSScriptRoot\AFB-Optimizer.ps1")) {throw 'Falta AFB-Optimizer.ps1'}
if (!$PSCmdlet.ShouldProcess($destino,'Instalar AFB y crear tres accesos en el escritorio')) {return}
$null = New-Item -Path $destino -ItemType Directory -Force
$respaldo = Join-Path $destino ('respaldo-' + (Get-Date -Format yyyyMMdd-HHmmss-fff))
$null = New-Item -Path $respaldo -ItemType Directory
foreach ($archivo in 'AFB.exe','AFB-Optimizer.ps1') {
    $ruta = Join-Path $destino $archivo
    $src = Join-Path $PSScriptRoot $archivo
    if (Test-Path -LiteralPath $ruta) {
        if ((Get-FileHash $ruta).Hash -eq (Get-FileHash $src).Hash) {continue}
        Copy-Item -LiteralPath $ruta -Destination $respaldo
    }
    Copy-Item -LiteralPath $src -Destination $ruta -Force
}
$shell = New-Object -ComObject WScript.Shell
foreach ($nombre in 'AFB - Monitor','AFB - Abrir programa','AFB-Optimizer') {
    $ruta = Join-Path $escritorio "$nombre.lnk"
    if (Test-Path -LiteralPath $ruta) {Copy-Item -LiteralPath $ruta -Destination $respaldo}
    $link = $shell.CreateShortcut($ruta)
    $link.WorkingDirectory = $HOME
    $link.TargetPath = $exe
    $link.Arguments = ''
    if ($nombre -eq 'AFB - Abrir programa') {$link.Arguments = '--open'}
    if ($nombre -eq 'AFB-Optimizer') {
        $link.TargetPath = $pwsh
        $link.Arguments = "-NoProfile -STA -File `"$script`""
    }
    $link.Save()
}
Write-Host "AFB instalado en $destino. Respaldo en $respaldo."
