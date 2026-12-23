# Lucia look mod v1.2 for GTA VI 1.0.2.1 - face, hair, eyes, skin, body shape and height of Lucia
# Works with LoserWays, VODKA and LARP. Two ways to install:
#   GameFile   : writes into the game files (packs.rpf, anim.rpf, two ttpf texture stores); one install serves every launcher using that game folder
#   ModsFolder : EXPERIMENTAL. Leaves the game files alone; the open source loader VODKA-CarPacks serves the changed data while the game runs
# Check : read only.  Install : (GameFile) backs up the original data first.  Uninstall : puts everything back.
param([ValidateSet('Check','Install','Uninstall')][string]$Mode='Check',
  [ValidateSet('','LoserWays','VODKA','LARP')][string]$Launcher='',[ValidateSet('','GameFile','ModsFolder')][string]$Method='',[string]$LauncherDir='',[string]$Game='')
$ErrorActionPreference='Stop'
$here=$PSScriptRoot
Write-Host "Lucia mod v1.2 - $Mode" -ForegroundColor Cyan
$exeNames=@{LoserWays='loserways.exe';VODKA='vodka.exe';LARP='larp.exe'}
function Ask([string]$title,[string[]]$items){
  Write-Host ''; Write-Host $title -ForegroundColor Cyan
  for($i=0;$i -lt $items.Count;$i++){ Write-Host ("  [{0}] {1}" -f ($i+1),$items[$i]) }
  for($n=0;$n -lt 5;$n++){ $a=(Read-Host 'พิมพ์ตัวเลขแล้วกด Enter / Type a number').Trim(); $v=0
    if([int]::TryParse($a,[ref]$v) -and $v -ge 1 -and $v -le $items.Count){return $v} }
  throw 'ไม่ได้เลือก / Nothing was chosen' }
# folder that holds the launcher's exe (LARP keeps it in bin)
function Exe-Folder([string]$dir,[string]$name){
  if(!$dir){return $null}
  foreach($s in '','bin'){ try{ $f=if($s){[IO.Path]::Combine($dir,$s)}else{$dir}; if([IO.File]::Exists([IO.Path]::Combine($f,$name))){return $f} }catch{} }
  return $null }
function Find-Launcher([bool]$must){
  $name=$exeNames[$Launcher]; $hit=New-Object 'System.Collections.Generic.List[string]'
  if($LauncherDir){ $f=Exe-Folder $LauncherDir $name; if($f){return $f}; throw "ไม่พบ / Not found: $name in $LauncherDir" }
  $mark=Join-Path $PSScriptRoot ('launcher-'+$Launcher+'.txt')
  if(Test-Path -LiteralPath $mark){ $f=Exe-Folder ([IO.File]::ReadAllText($mark).Trim()) $name; if($f){return $f} }
  $dir=$PSScriptRoot
  while($dir){ $f=Exe-Folder $dir $name; if($f){return $f}; $dir=Split-Path -Parent $dir }
  Write-Host "กำลังหา / Looking for $name ..."
  $level=New-Object 'System.Collections.Generic.List[string]'
  foreach($d in [IO.DriveInfo]::GetDrives()){ try{ if($d.IsReady -and $d.DriveType -eq 'Fixed'){$level.Add($d.RootDirectory.FullName)} }catch{} }
  foreach($p in [Environment]::GetFolderPath('LocalApplicationData'),[Environment]::GetFolderPath('Desktop'),([IO.Path]::Combine([Environment]::GetFolderPath('UserProfile'),'Downloads'))){ if($p -and [IO.Directory]::Exists($p)){$level.Add($p)} }
  for($n=0;$n -lt 4 -and $level.Count;$n++){ $next=New-Object 'System.Collections.Generic.List[string]'
    foreach($p in $level){ $f=Exe-Folder $p $name; if($f -and !$hit.Contains($f)){$hit.Add($f)}
      if($n -lt 3){ try{ foreach($c in [IO.Directory]::GetDirectories($p)){ $b=[IO.Path]::GetFileName($c); if($b -notmatch '^(\$|\.|Windows$|ProgramData$|Recovery$|System Volume|node_modules$|proc$|sys$|dev$)'){$next.Add($c)} } }catch{} } }
    $level=$next }
  if($hit.Count -eq 1){return $hit[0]}
  if($hit.Count -gt 1){ return $hit[(Ask "เจอ $Launcher หลายที่ เลือกอันที่ใช้เล่น / Several copies found, pick yours" $hit.ToArray())-1] }
  if(!$must){return $null}
  $t=(Read-Host "หา $name ไม่เจอ วางที่อยู่โฟลเดอร์ของ $Launcher / Paste your $Launcher folder").Trim().Trim('"')
  $f=Exe-Folder $t $name; if($f){return $f}; throw "ไม่พบ $name ในโฟลเดอร์นั้น / $name not found there" }
function Root-Of([string]$exeDir){ if($Launcher -eq 'LARP' -and [IO.Path]::GetFileName($exeDir) -eq 'bin'){return [IO.Path]::GetDirectoryName($exeDir)}; return $exeDir }
# the game folder the chosen launcher is set to
function Launcher-Game([string]$exeDir){
  $out=New-Object 'System.Collections.Generic.List[string]'
  if($Launcher -eq 'LARP'){
    if($exeDir){ foreach($p in (Root-Of $exeDir),$exeDir){ $f=[IO.Path]::Combine($p,'game-dir.txt'); if([IO.File]::Exists($f)){ foreach($l in [IO.File]::ReadAllLines($f)){ $l=$l.Trim().Trim('"'); if($l){$out.Add($l)} } } } }
  } else {
    $cfgs=New-Object 'System.Collections.Generic.List[string]'
    if($exeDir){$cfgs.Add([IO.Path]::Combine($exeDir,'launcher-config.json'))}
    $app=[Environment]::GetFolderPath('ApplicationData')
    if($app -and $Launcher -eq 'VODKA'){$cfgs.Add([IO.Path]::Combine($app,'app.skuza.vodka','launcher-config.json'))}
    foreach($c in $cfgs){ if([IO.File]::Exists($c)){ try{ $j=[IO.File]::ReadAllText($c)|ConvertFrom-Json; if($j.paths.gameDir){$out.Add($j.paths.gameDir)}
      if($j.launch.disableNativeMods){$script:modsOff=$true} }catch{} } }
  }
  return ,$out }
$modsOff=$false
function Game-Folder([string]$exeDir){
  foreach($t in (Launcher-Game $exeDir)){ foreach($s in '','game'){ $f=if($s){[IO.Path]::Combine($t,$s)}else{$t}
    if([IO.File]::Exists([IO.Path]::Combine($f,'packs.rpf')) -and [IO.File]::Exists([IO.Path]::Combine($f,'anim.rpf'))){return $f} } }
  return '' }
function Pack-Folder([string]$exeDir){ return [IO.Path]::Combine($exeDir,'cars','LuciaMod') }
function Install-Pack([string]$exeDir){
  $dll=[IO.Path]::Combine($here,'loader','VODKA-CarPacks.dll'); $src=[IO.Path]::Combine($here,'pack')
  if(![IO.File]::Exists($dll)){throw 'ไม่พบ loader\VODKA-CarPacks.dll (โปรแกรมป้องกันไวรัสอาจลบไป) / The loader is missing, an antivirus may have removed it'}
  if(![IO.File]::Exists([IO.Path]::Combine($src,'patches.txt'))){throw 'ไม่พบโฟลเดอร์ pack / The pack folder is missing'}
  $pack=Pack-Folder $exeDir; $mods=[IO.Path]::Combine((Root-Of $exeDir),'mods')
  if([IO.Directory]::Exists($pack)){[IO.Directory]::Delete($pack,$true)}
  $null=[IO.Directory]::CreateDirectory([IO.Path]::Combine($pack,'data')); $null=[IO.Directory]::CreateDirectory($mods)
  foreach($f in [IO.Directory]::GetFiles([IO.Path]::Combine($src,'data'))){ [IO.File]::Copy($f,[IO.Path]::Combine($pack,'data',[IO.Path]::GetFileName($f))) }
  $to=[IO.Path]::Combine($mods,'VODKA-CarPacks.dll'); $ours=[IO.Path]::Combine($pack,'loader-added-by-lucia.txt')
  if(![IO.File]::Exists($to)){ [IO.File]::Copy($dll,$to); [IO.File]::WriteAllText($ours,$to) }
  [IO.File]::Copy([IO.Path]::Combine($src,'patches.txt'),[IO.Path]::Combine($pack,'patches.txt')) }
function Remove-Pack([string]$exeDir){
  $pack=Pack-Folder $exeDir; if(![IO.Directory]::Exists($pack)){return $false}
  $ours=[IO.Path]::Combine($pack,'loader-added-by-lucia.txt'); $dll=''
  if([IO.File]::Exists($ours)){$dll=[IO.File]::ReadAllText($ours).Trim()}
  [IO.Directory]::Delete($pack,$true)
  $cars=[IO.Path]::GetDirectoryName($pack)
  if([IO.Directory]::GetFileSystemEntries($cars).Length -eq 0){ [IO.Directory]::Delete($cars)
    if($dll -and [IO.File]::Exists($dll)){[IO.File]::Delete($dll)} }
  return $true }
function Run-GameFile([string]$m,[string]$g){
  # runs in this window (no child process), so its questions and messages show at once
  & ([IO.Path]::Combine($here,'LuciaGameFile.ps1')) -Mode $m -Game $g
  exit $LASTEXITCODE }
try{
  if($Mode -ne 'Check' -and (Get-Process -Name loserways,loserways-launcher,vodka,larp,game_scarlett_master -ErrorAction SilentlyContinue)){throw 'กรุณาปิดเกมและ launcher ก่อน แล้วรันใหม่ / Close the game and the launcher first'}
  if(!$Launcher){ $Launcher=@('LoserWays','VODKA','LARP')[(Ask 'ใช้ตัวไหนเล่นเกม / Which one do you play with?' @('LoserWays','VODKA','LARP (LarpCity / CNF)'))-1] }
  if($Mode -eq 'Install' -and !$Method){ $Method=@('GameFile','ModsFolder')[(Ask 'ติดตั้งแบบไหน / How should it be installed?' @('เขียนลงไฟล์เกม (แนะนำ) / Into the game files (recommended)','โฟลเดอร์ mods ไม่แตะไฟล์เกม (ทดลอง) / Mods folder, game files untouched (experimental)'))-1] }
  $exeDir=Find-Launcher ($Method -eq 'ModsFolder')
  if($exeDir){ Write-Host "$Launcher : $exeDir"; [IO.File]::WriteAllText((Join-Path $here ('launcher-'+$Launcher+'.txt')),$exeDir) }
  if(!$Game -and $exeDir){ $Game=Game-Folder $exeDir }
  $hasPack=$exeDir -and [IO.File]::Exists([IO.Path]::Combine((Pack-Folder $exeDir),'patches.txt'))
  if($Mode -eq 'Install' -and $Method -eq 'ModsFolder'){
    Install-Pack $exeDir
    Write-Host "ติดตั้งลงโฟลเดอร์ mods ของ $Launcher แล้ว ไม่ได้แก้ไฟล์เกม / Installed for $Launcher, game files untouched" -ForegroundColor Green
    if($modsOff){ Write-Host 'ต้องเปิด Native mods ในหน้า Mods ของ launcher ก่อน / Turn Native mods on in the launcher first' -ForegroundColor Yellow }
    Write-Host 'ถ้า Lucia ไม่เปลี่ยน ดู mods\VODKA-CarPacks.log แล้วใช้แบบเขียนลงไฟล์เกมแทน / If Lucia does not change, see mods\VODKA-CarPacks.log and use the game file way' -ForegroundColor Yellow
    exit 0 }
  if($Mode -eq 'Install'){ Run-GameFile 'Install' $Game }
  if($Mode -eq 'Uninstall'){
    if($hasPack){ $null=Remove-Pack $exeDir; Write-Host "ลบออกจากโฟลเดอร์ mods ของ $Launcher แล้ว / Removed from the $Launcher mods folder" -ForegroundColor Green }
    if([IO.File]::Exists([IO.Path]::Combine($here,'lucia-mod-backup.dat'))){ Run-GameFile 'Uninstall' $Game }
    if(!$hasPack){ Write-Host 'ไม่พบการติดตั้ง / Nothing installed by this folder was found' -ForegroundColor Yellow }
    exit 0 }
  if($exeDir){ Write-Host ($(if($hasPack){"โฟลเดอร์ mods ของ ${Launcher}: ติดตั้งอยู่ / Mods folder: installed"}else{"โฟลเดอร์ mods ของ ${Launcher}: ไม่ได้ติดตั้ง / Mods folder: not installed"})) }
  Run-GameFile 'Check' $Game
} catch { Write-Host ('ผิดพลาด / Error: '+$_.Exception.Message) -ForegroundColor Red; exit 1 }
