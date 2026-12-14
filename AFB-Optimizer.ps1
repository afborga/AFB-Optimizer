# AFB para PowerShell 7
param([ValidateSet('Menu','Diagnostico','Comparar','Prueba','Monitor','Errores','Lanzar')][string]$Modo='Menu')
$ErrorActionPreference='Stop'
$base=Join-Path $env:LOCALAPPDATA 'AFB-Recursos'
$null=New-Item -ItemType Directory -Force -Path $base
$perfilFile="$base\perfil.txt"
$inicio="$base\inicial.csv"
$backup="$base\visual.json"
$wslFile="$env:USERPROFILE\.wslconfig"
$pesadas='chrome','brave','msedge','claude','ChatGPT','codex','Cursor','Code','blender','vmmemWSL'
$medias='vlc','paintdotnet','filezilla','draw.io','Arduino IDE','GitHubDesktop','GoogleDriveFS','WindowsTerminal'
# Pesadas, moderadas, aviso RAM, alerta RAM
$perfiles=[ordered]@{ECO=@(1,2,65,80);NORMAL=@(3,4,75,85);DESARROLLO=@(3,5,80,90);EXCLUSIVO=@(1,1,85,92)}
$ajustes=@(
 @('HKCU:\Software\Microsoft\Windows\CurrentVersion\Themes\Personalize','EnableTransparency','DWord',0),
 @('HKCU:\Control Panel\Desktop\WindowMetrics','MinAnimate','String','0'),
 @('HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer\Advanced','TaskbarAnimations','DWord',0)
)
function Perfil {
 if(Test-Path $perfilFile){$p=(Get-Content $perfilFile -Raw).Trim();if($perfiles.Contains($p)){return $p}}
 'NORMAL'
}
function Confirmar($msg){(Read-Host "$msg [S/N]") -eq 'S'}
function Medir {
 if(!('AfbStats' -as [type])){
 Add-Type -TypeDefinition @'
using System;
using System.Runtime.InteropServices;
public static class AfbStats {
 [DllImport("kernel32.dll")] static extern bool GetSystemTimes(out long idle,out long kernel,out long user);
 [DllImport("kernel32.dll")] static extern bool GlobalMemoryStatusEx(ref Memory m);
 [StructLayout(LayoutKind.Sequential)] public struct Memory {
 public uint size,load; public ulong total,free,page,freePage,virt,freeVirt,ext;
 }
 public static Memory Read(){
 Memory m = new Memory(); m.size=(uint)Marshal.SizeOf(typeof(Memory));
 if(!GlobalMemoryStatusEx(ref m))throw new Exception("Error RAM");
 return m;
 }
 static long prev,unused;
 public static int Cpu(){
 long idle,k,u;
 if(!GetSystemTimes(out idle,out k,out u))throw new Exception("Error CPU");
 long delta=k+u-prev,rest=idle-unused;
 bool first=prev==0; prev=k+u; unused=idle;
 if(first){System.Threading.Thread.Sleep(400);return Cpu();}
 return delta<=0 ? 0 : (int)Math.Round(100.0*(delta-rest)/delta);
 }
}
'@
 }
 $cpu=[AfbStats]::Cpu()
 $os=[AfbStats]::Read()
 $nombres=(Get-Process -ErrorAction SilentlyContinue).ProcessName
 $a=@($pesadas | Where-Object {$_ -in $nombres})
 $b=@($medias | Where-Object {$_ -in $nombres})
 [pscustomobject]@{Hora=(Get-Date -Format s);CPU=[int]$cpu;RAM=[math]::Round(100-100*$os.free/$os.total,1)
 LibreMiB=[int]($os.free/1MB);Pesadas=$a.Count;Moderadas=$b.Count;Activas=($a+$b -join ', ')}
}
function Resumen($datos){
 foreach($campo in 'CPU','RAM','LibreMiB'){
  $m=$datos | ForEach-Object {[double](([string]$_.$campo).Replace(',','.'))} | Measure-Object -Average -Minimum -Maximum
  [pscustomobject]@{Indicador=$campo;Promedio=[math]::Round($m.Average,1);Min=$m.Minimum;Max=$m.Maximum}
 }
}
function Muestrear([bool]$comparar){
 if($comparar -and !(Test-Path $inicio)){throw 'Primero ejecutar etapa 0'}
 $archivo="$base\muestras-$(Get-Date -Format yyyyMMdd-HHmmss).csv"
 $datos=foreach($i in 1..12){
  $s=Medir
  Write-Host "$i/12 CPU $($s.CPU)% RAM $($s.RAM)% Libre $($s.LibreMiB) MiB"
  $s
  if($i -lt 12){Start-Sleep 5}
 }
 $datos | Export-Csv $archivo -Encoding UTF8
 if(!(Test-Path $inicio)){Copy-Item $archivo $inicio}
 if($comparar){Write-Host 'Referencia original';Resumen (Import-Csv $inicio) | Format-Table | Out-Host}
 Write-Host "Actual: $archivo"
 Resumen $datos | Format-Table | Out-Host
}
function LeerVisual {
 foreach($a in $ajustes){
  $key=Get-Item -LiteralPath $a[0]
  [pscustomobject]@{Nombre=$a[1];Existe=($key.GetValueNames() -contains $a[1]);Valor=$key.GetValue($a[1])}
 }
}
function Respaldar {
 if(!(Test-Path $backup)){
  $v=@(LeerVisual)
  $v | ConvertTo-Json | Out-File $backup -Encoding UTF8 -NoClobber
 }
 Write-Host "Respaldo original: $backup"
}
function Visual([bool]$restaurar){
 if(!$restaurar){Respaldar}
 $v=@(Get-Content $backup -Raw | ConvertFrom-Json)
 if($v.Count -ne $ajustes.Count){throw 'Respaldo incompleto'}
 for($i=0;$i -lt $v.Count;$i++){if($v[$i].Nombre -ne $ajustes[$i][1]){throw 'Revisar respaldo'}}
 if(!(Confirmar 'Confirmar cambio de transparencias y animaciones')){return}
 for($i=0;$i -lt $v.Count;$i++){
  $a=$ajustes[$i];$valor=$a[3]
  if($restaurar){
   if(!$v[$i].Existe){
    if((Get-Item $a[0]).GetValueNames() -contains $a[1]){Remove-ItemProperty -LiteralPath $a[0] -Name $a[1]}
    continue
   }
   $valor=$v[$i].Valor
  }
  New-ItemProperty -LiteralPath $a[0] -Name $a[1] -PropertyType $a[2] -Value $valor -Force | Out-Null
 }
 Write-Host 'Algunos efectos requieren cerrar sesion.'
}
function Errores {
 $f="$base\errores-$(Get-Date -Format yyyyMMdd-HHmmss).csv"
 $ev=Get-WinEvent -FilterHashtable @{LogName='System';Level=1,2;StartTime=(Get-Date).AddDays(-7)} -MaxEvents 500
 $ev | Select-Object TimeCreated,ProviderName,Id,Message | Export-Csv $f -Encoding UTF8
 $ev | Group-Object ProviderName,Id | Sort-Object Count -Descending | Format-Table Count,Name | Out-Host
 Get-Service Tailscale,AnyDesk -ErrorAction SilentlyContinue | Format-Table Name,Status | Out-Host
 Write-Host $f
}
function Avisos($s,$p,$app=''){
 $l=$perfiles[$p]
 $lista=$s.Activas -split ', '
 if($s.RAM -ge $l[3] -or $s.LibreMiB -lt 1024){'RAM critica'}elseif($s.RAM -ge $l[2]){'RAM alta'}
 if($s.Pesadas -gt $l[0] -or ($app -in $pesadas -and $app -notin $lista -and $s.Pesadas -ge $l[0])){'Limite de pesadas'}
 if($s.Moderadas -gt $l[1] -or ($app -in $medias -and $app -notin $lista -and $s.Moderadas -ge $l[1])){'Limite de moderadas'}
}
function Lanzar {
 if(Test-Path -LiteralPath "$base\AFB.exe"){
  Start-Process -FilePath "$base\AFB.exe" -ArgumentList '--open'
  return
 }
 Add-Type -AssemblyName System.Windows.Forms
 $d=New-Object Windows.Forms.OpenFileDialog
 try{
  $d.Filter='Programas|*.exe'
  if($d.ShowDialog() -ne 'OK'){return}
  $ruta=$d.FileName
 }finally{$d.Dispose()}
 $s=Medir
 $s | Format-List | Out-Host
 $motivos=@(Avisos $s (Perfil) ([IO.Path]::GetFileNameWithoutExtension($ruta)))
 if($motivos.Count -and !(Confirmar "$($motivos -join ', '). Abrir igualmente")){return}
 Start-Process -FilePath $ruta
}
function Monitor([bool]$prueba){
 if(Test-Path -LiteralPath "$base\AFB.exe"){
  if($prueba){
   $test=Start-Process -FilePath "$base\AFB.exe" -ArgumentList '--test' -WindowStyle Hidden -Wait -PassThru
   if($test.ExitCode -ne 0){throw "Fallo AFB nativo: $($test.ExitCode)"}
  }else{
   Start-Process -FilePath "$base\AFB.exe" -WindowStyle Hidden
   Write-Host 'Monitor nativo en bandeja. Podes salir del menu de PowerShell.'
  }
  return
 }
 Add-Type -AssemblyName System.Windows.Forms
 Add-Type -AssemblyName System.Drawing
 $t=New-Object Windows.Forms.NotifyIcon
 $menuTray=New-Object Windows.Forms.ContextMenuStrip
 $estado=@{activo=$true}
 try{
  $t.Icon=[Drawing.SystemIcons]::Information
  $linea=$menuTray.Items.Add('Midiendo...');$linea.Enabled=$false
  $menuTray.Items.Add('Administrador de tareas').add_Click({Start-Process taskmgr.exe})
  $menuTray.Items.Add('Salir del monitor').add_Click({$estado.activo=$false})
  $t.ContextMenuStrip=$menuTray
  $t.Visible=!$prueba
  $ultimo=[datetime]::MinValue;$alta=$null
  while($estado.activo){
   $s=Medir;$p=Perfil;$l=$perfiles[$p]
   $avisos=@(Avisos $s $p)
   if($s.CPU -ge 90){
    if(!$alta){$alta=Get-Date}
    if(((Get-Date)-$alta).TotalSeconds -ge 20){$avisos+='CPU alta'}
   }else{$alta=$null}
   $t.Text="$p CPU $($s.CPU)% RAM $($s.RAM)% Apps $($s.Pesadas)/$($l[0])"
   $linea.Text="$($s.LibreMiB) MiB libres | $($s.Activas)"
   if($prueba){Write-Host $t.Text;break}
   if($avisos.Count){
    $t.Icon=[Drawing.SystemIcons]::Warning
    if(((Get-Date)-$ultimo).TotalMinutes -ge 3){
     $t.ShowBalloonTip(5000,'AFB',($avisos -join ', '),[Windows.Forms.ToolTipIcon]::Warning)
     $ultimo=Get-Date
    }
   }else{$t.Icon=[Drawing.SystemIcons]::Information}
   for($i=0;$i -lt 25 -and $estado.activo;$i++){[Windows.Forms.Application]::DoEvents();Start-Sleep -Milliseconds 200}
  }
 }finally{$t.Dispose();$menuTray.Dispose()}
}
function Recuperar {
 $apps=@(Get-Process | Where-Object {$_.MainWindowHandle -ne 0 -and $_.ProcessName -in ($pesadas+$medias) -and $_.ProcessName -notin 'WindowsTerminal','GoogleDriveFS','vmmemWSL'})
 $apps | Format-Table Id,Name,MainWindowTitle | Out-Host
 $idElegido=Read-Host 'ID para solicitar cierre, W para revisar WSL, ENTER para volver'
 if($idElegido -eq 'W'){
  wsl.exe --list --verbose
  if((Read-Host 'Se interrumpiran TODOS los trabajos Linux. Escribi APAGAR WSL para confirmar') -ceq 'APAGAR WSL'){wsl.exe --shutdown}
  return
 }
 foreach($app in $apps){
  if("$($app.Id)" -eq $idElegido -and (Confirmar "Guardaste el trabajo y queres cerrar $($app.Name)")){
   if(!$app.HasExited){Write-Host "Solicitud enviada: $($app.CloseMainWindow())"}
  }
 }
}
switch($Modo){
 'Lanzar'{Lanzar;return}
 'Diagnostico'{Muestrear $false;return}
 'Comparar'{Muestrear $true;return}
 'Errores'{Errores;return}
 'Monitor'{Monitor $false;return}
 'Prueba'{
  LeerVisual | Format-Table | Out-Host
  $sim=[pscustomobject]@{RAM=40;LibreMiB=4096;Pesadas=3;Moderadas=0;Activas='Code, brave, codex'}
  if('Limite de pesadas' -notin @(Avisos $sim 'NORMAL' 'claude')){throw 'Error de limite'}
  if(@(Avisos $sim 'NORMAL' 'Code').Count){throw 'Error al contar duplicados'}
  Monitor $true
  Write-Host 'Prueba OK';return
 }
}
while($true){
 Write-Host "AFB | Perfil $(Perfil) | $base" -ForegroundColor Cyan
 Write-Host @'
 0 Medir rendimiento (1 min)      1 Guardar respaldo visual
 2 Reducir efectos visuales       3 Consultar inicio automatico
 4 Revisar WSL                    5 Abrir programa con control
 6 Elegir perfil                  7 Monitor en bandeja (clic derecho para salir)
 8 Solicitar cierre de apps       9 Errores y servicios
10 Comparar con primera medicion 99 Restaurar ajustes visuales
 X Salir
'@
 try{
  $op=Read-Host 'Etapa'
  switch($op){
   '0'{Muestrear $false}
   '1'{Respaldar}
   '2'{Visual $false}
   '3'{Get-CimInstance Win32_StartupCommand | Format-Table Name,Location -Wrap | Out-Host}
   '4'{if(Test-Path $wslFile){Get-Content $wslFile | Out-Host};wsl.exe --list --verbose}
   '5'{Lanzar}
   '6'{
    foreach($p in $perfiles.Keys){Write-Host "$p (pesadas, moderadas, aviso %, alerta %): $($perfiles[$p])"}
    $nuevo=(Read-Host 'Nombre del perfil').Trim().ToUpperInvariant()
    if($perfiles.Contains($nuevo)){Set-Content $perfilFile $nuevo -Encoding ASCII}
   }
   '7'{Monitor $false}
   '8'{Recuperar}
   '9'{Errores}
   '10'{Muestrear $true}
   '99'{Visual $true}
   'X'{return}
  }
 }catch{Write-Warning $_.Exception.Message}
}
