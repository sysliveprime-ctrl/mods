# LuciaMod.ps1 - GTA VI Lucia look mod (face, hair, eyes, skin, body shape, height).
# Modes: Check (read only), Install, Uninstall. Close the game and the emulator before Install / Uninstall.
param([ValidateSet('Check','Install','Uninstall')][string]$Mode='Check',[string]$Game='')
$ErrorActionPreference='Stop'
$here=$PSScriptRoot
$pkg=Join-Path $here 'lucia-mod.dat'
$bak=Join-Path $here 'lucia-mod-backup.dat'
$cfg=Join-Path $here 'game-folder.txt'
$files=@('packs.rpf','data\ttdb\peds\ttdb_peds_1_3.ttpf','data\ttdb\peds\ttdb_peds_2_3.ttpf','anim.rpf','data\ttdb\peds\ttdb_peds_3_3.ttpf','data\ttdb\peds\ttdb_peds_0_3.ttpf')
function Test-Game($g){ $g -and (Test-Path (Join-Path $g 'packs.rpf')) -and (Test-Path (Join-Path $g 'anim.rpf')) }
if(-not $Game -and (Test-Path $cfg)){ $Game=(Get-Content $cfg -Raw).Trim() }
if(-not (Test-Game $Game)){
  foreach($d in (Get-PSDrive -PSProvider FileSystem).Root){
    foreach($s in @('Games\Grand Theft Auto VI\game','Grand Theft Auto VI\game','GTA VI\game','GTA6\game')){
      $c=Join-Path $d $s; if(Test-Game $c){ $Game=$c; break } }
    if(Test-Game $Game){ break } }
}
while(-not (Test-Game $Game)){
  $Game=(Read-Host 'วางที่อยู่โฟลเดอร์เกม (ที่มี packs.rpf และ anim.rpf) / Paste the game folder (the one with packs.rpf and anim.rpf)').Trim('"',' ')
}
Set-Content -Path $cfg -Value $Game
Write-Host "โฟลเดอร์เกม / Game folder: $Game"
function Read-Pkg($path,$magic){
  $b=[IO.File]::ReadAllBytes($path)
  if([Text.Encoding]::ASCII.GetString($b,0,8) -ne $magic){ throw "Bad file $path" }
  $n=[BitConverter]::ToInt32($b,8); $p=12; $list=New-Object System.Collections.ArrayList
  for($i=0;$i -lt $n;$i++){
    $fid=$b[$p]; $off=[BitConverter]::ToInt64($b,$p+4); $size=[BitConverter]::ToInt32($b,$p+12)
    $old=[BitConverter]::ToString($b,$p+16,32).Replace('-',''); $new=[BitConverter]::ToString($b,$p+48,32).Replace('-','')
    $p+=80; [void]$list.Add([pscustomobject]@{Fid=$fid;Off=$off;Size=$size;Old=$old;New=$new;DataPos=$p;Buf=$b}); $p+=$size
  }
  return $list
}
$sha=[Security.Cryptography.SHA256]::Create()
function Read-At($fs,$off,$size){ $fs.Position=$off; $buf=New-Object byte[] $size; $r=0
  while($r -lt $size){ $k=$fs.Read($buf,$r,$size-$r); if($k -le 0){break}; $r+=$k }
  if($r -ne $size){ throw 'File is shorter than expected (different game version?)' }
  return ,$buf }
function Hash($buf){ [BitConverter]::ToString($sha.ComputeHash($buf)).Replace('-','') }
if($Mode -ne 'Check'){
  $running=Get-Process -ErrorAction SilentlyContinue | Where-Object { $_.ProcessName -match 'loserways|game_scarlett|gta' }
  if($running){ Write-Host "ปิดเกมและ launcher ก่อน / Close the game and launcher first: $($running.ProcessName -join ', ')" -ForegroundColor Red; exit 2 }
}
$recs=@(Read-Pkg $pkg 'LUCIAMD1')
$streams=@{}
try{
  $access= if($Mode -eq 'Check'){'Read'}else{'ReadWrite'}
  foreach($fid in ($recs | ForEach-Object { [int]$_.Fid } | Sort-Object -Unique)){
    $path=Join-Path $Game $files[$fid]; if(-not (Test-Path $path)){ throw "Missing game file: $path" }
    $streams[$fid]=[IO.File]::Open($path,'Open',$access,'ReadWrite') }
  $state=@(); $cO=0;$cN=0;$cX=0; $orig=@()
  foreach($r in $recs){ $buf=Read-At $streams[[int]$r.Fid] $r.Off $r.Size; $h=Hash $buf
    if($h -eq $r.Old){$state+='orig';$cO++;$orig+=,$buf} elseif($h -eq $r.New){$state+='new';$cN++;$orig+=,$null} else {$state+='other';$cX++;$orig+=,$null} }
  Write-Host ("บล็อก / Blocks: เดิม/original {0}  ม็อด/mod {1}  อื่นๆ/other {2}  (ทั้งหมด/of {3})" -f $cO,$cN,$cX,$recs.Count)
  if($Mode -eq 'Check'){ if($cN -eq $recs.Count){'สถานะ: ติดตั้งม็อดแล้ว / Status: mod installed'} elseif($cO -eq $recs.Count){'สถานะ: เกมต้นฉบับ ยังไม่ได้ติดตั้ง / Status: original game, not installed'} else {'สถานะ: ข้อมูลไม่ตรง (มีม็อดอื่น อัปเดตเกม หรือเกมคนละเวอร์ชัน) / Status: mixed or unknown (another mod, a game update, or another game version)'}; exit 0 }
  if($cX -gt 0){ Write-Host 'บางจุดไม่ตรงทั้งเกมต้นฉบับและม็อดนี้ (มีม็อดอื่น อัปเดตเกม หรือเกมคนละเวอร์ชัน) ไม่ได้แก้อะไร / Some blocks match neither the original game nor this mod (another mod, a game update, or another game version). Nothing was written.' -ForegroundColor Red; exit 3 }
  if($Mode -eq 'Install'){
    if($cN -eq $recs.Count){ Write-Host 'ติดตั้งอยู่แล้ว / The mod is already installed.' -ForegroundColor Green; exit 0 }
    # back up the original bytes first (only blocks still original), merged with any existing backup
    $ms=New-Object IO.MemoryStream; $bw=New-Object IO.BinaryWriter($ms)
    $bw.Write([Text.Encoding]::ASCII.GetBytes('LUCIABK1')); $bw.Write([int]$recs.Count)
    $prev=$null; if(Test-Path $bak){ $prev=@(Read-Pkg $bak 'LUCIABK1') }
    for($i=0;$i -lt $recs.Count;$i++){ $r=$recs[$i]
      if($orig[$i]){ $data=$orig[$i] } elseif($prev -and $prev.Count -eq $recs.Count){ $q=$prev[$i]; $data=New-Object byte[] $q.Size; [Array]::Copy($q.Buf,$q.DataPos,$data,0,$q.Size) } else { throw 'No backup of the original game data for a block that is already modded. Nothing was written.' }
      if((Hash $data) -ne $r.Old){ throw 'Backup does not match the original game data. Nothing was written.' }
      $bw.Write([byte]$r.Fid); $bw.Write([byte[]](0,0,0)); $bw.Write([long]$r.Off); $bw.Write([int]$r.Size)
      $bw.Write([byte[]]::new(64)); $bw.Write($data) }
    $bw.Flush(); [IO.File]::WriteAllBytes($bak,$ms.ToArray())
    $w=0
    for($i=0;$i -lt $recs.Count;$i++){ if($state[$i] -ne 'orig'){continue}; $r=$recs[$i]; $fs=$streams[[int]$r.Fid]; $fs.Position=$r.Off; $fs.Write($r.Buf,$r.DataPos,$r.Size); $w++ }
    foreach($s in $streams.Values){ $s.Flush() }
    $bad=0; foreach($r in $recs){ if((Hash (Read-At $streams[[int]$r.Fid] $r.Off $r.Size)) -ne $r.New){$bad++} }
    if($bad){ Write-Host "ตรวจหลังเขียนไม่ผ่าน $bad จุด ให้รัน 2-Uninstall.cmd / $bad blocks failed verification, run 2-Uninstall.cmd" -ForegroundColor Red; exit 4 }
    Write-Host "ติดตั้งเสร็จ เขียน $w จุด ตรวจครบ $($recs.Count) จุด สำรองไว้ที่ lucia-mod-backup.dat ห้ามลบ / Installed: $w blocks written, all $($recs.Count) verified. Keep lucia-mod-backup.dat to uninstall." -ForegroundColor Green
  } else {
    if($cO -eq $recs.Count){ Write-Host 'เป็นเกมต้นฉบับอยู่แล้ว / The game is already original.' -ForegroundColor Green; exit 0 }
    if(-not (Test-Path $bak)){ throw 'ไม่พบ lucia-mod-backup.dat คืนข้อมูลเดิมไม่ได้ ไม่ได้แก้อะไร / lucia-mod-backup.dat is missing, so the original data cannot be restored. Nothing was written.' }
    $b=@(Read-Pkg $bak 'LUCIABK1'); if($b.Count -ne $recs.Count){ throw 'Backup does not match this mod. Nothing was written.' }
    for($i=0;$i -lt $recs.Count;$i++){ $q=$b[$i]; $r=$recs[$i]; $data=New-Object byte[] $q.Size; [Array]::Copy($q.Buf,$q.DataPos,$data,0,$q.Size)
      if($q.Off -ne $r.Off -or (Hash $data) -ne $r.Old){ throw 'Backup is damaged. Nothing was written.' } }
    $w=0
    for($i=0;$i -lt $recs.Count;$i++){ if($state[$i] -ne 'new'){continue}; $q=$b[$i]; $fs=$streams[[int]$q.Fid]; $fs.Position=$q.Off; $fs.Write($q.Buf,$q.DataPos,$q.Size); $w++ }
    foreach($s in $streams.Values){ $s.Flush() }
    $bad=0; foreach($r in $recs){ if((Hash (Read-At $streams[[int]$r.Fid] $r.Off $r.Size)) -ne $r.Old){$bad++} }
    if($bad){ Write-Host "ตรวจหลังเขียนไม่ผ่าน $bad จุด / $bad blocks failed verification" -ForegroundColor Red; exit 4 }
    Write-Host "ถอนม็อดแล้ว คืน $w จุด ตรวจครบ $($recs.Count) จุด / Uninstalled: $w blocks restored, all $($recs.Count) verified." -ForegroundColor Green
  }
} finally { foreach($s in $streams.Values){ if($s){$s.Close()} } }
