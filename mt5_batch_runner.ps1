# MT5 batch tester runner. Runs Strategy Tester jobs one at a time on a DEDICATED MetaTrader 5 install (never your trading terminal).
# A job = an .ini (and an optional .set of the same name) dropped into .\jobs. Reports land in .\out, finished jobs move to .\done. Sources in .\src are compiled automatically.
param([Parameter(Mandatory=$true)][string]$TerminalDir, [Parameter(Mandatory=$true)][string]$DataDir)   # e.g. "C:\Program Files\MetaTrader 5 TESTER" and its data folder under %APPDATA%\MetaQuotes\Terminal\<id>
$root=$PSScriptRoot; $jobs="$root\jobs"; $out="$root\out"; $src="$root\src"; $done="$root\done"
$home5=$TerminalDir
$exe=Join-Path $home5 'terminal64.exe'; $me=Join-Path $home5 'metaeditor64.exe'
if(-not (Test-Path $exe)){ 'Tester terminal not found - stopping.'; Start-Sleep 20; exit 1 }
$data=$DataDir
New-Item -ItemType Directory -Force $jobs,$out,$src,$done,"$data\ltest_rep","$data\MQL5\Profiles\Tester" | Out-Null
'MT5 batch tester runner is running. Leave this window open. Close it to stop.'
"$(Get-Date -f 'HH:mm:ss') runner started" | Add-Content "$out\runner.log"
while($true){
  Get-ChildItem $src -Filter *.mq5 | ForEach-Object {
    $dst=Join-Path "$data\MQL5\Experts" $_.Name; $ex=[IO.Path]::ChangeExtension($dst,'.ex5')
    if(-not (Test-Path $ex) -or (Get-Item $ex).LastWriteTime -lt $_.LastWriteTime){
      Copy-Item $_.FullName $dst -Force; $p=Start-Process $me -ArgumentList "/compile:`"$dst`"","/log:`"$out\compile_$($_.BaseName).log`"" -PassThru; $p.WaitForExit(120000) | Out-Null
      "$(Get-Date -f 'HH:mm:ss') compiled $($_.Name) ex5=$(Test-Path $ex)" | Add-Content "$out\runner.log" } }
  $j=Get-ChildItem $jobs -Filter *.ini | Sort-Object Name | Select-Object -First 1
  if($j){
    $set=[IO.Path]::ChangeExtension($j.FullName,'.set')
    if(Test-Path $set){ Copy-Item $set (Join-Path "$data\MQL5\Profiles\Tester" ([IO.Path]::GetFileName($set))) -Force }
    "$(Get-Date -f 'HH:mm:ss') start $($j.BaseName)" | Add-Content "$out\runner.log"
    Get-Process terminal64 -ErrorAction SilentlyContinue | Where-Object { $_.Path -eq $exe } | ForEach-Object { $null=$_.CloseMainWindow(); if(-not $_.WaitForExit(20000)){ try{ $_.Kill() }catch{} } }   # only the dedicated tester terminal
    Start-Sleep 2
    $p=Start-Process $exe -ArgumentList "/config:`"$($j.FullName)`"" -PassThru
    if(-not $p.WaitForExit(1500000)){ try{ $p.Kill() }catch{} ; "$(Get-Date -f 'HH:mm:ss') TIMEOUT $($j.BaseName)" | Add-Content "$out\runner.log" }
    $rep=@(Get-ChildItem "$data\ltest_rep" -Filter "$($j.BaseName)*" -ErrorAction SilentlyContinue); "$(Get-Date -f 'HH:mm:ss') report files $($rep.Count)" | Add-Content "$out\runner.log"
    Get-ChildItem "$data\ltest_rep" -Filter "$($j.BaseName)*" -ErrorAction SilentlyContinue | Move-Item -Destination $out -Force
    Move-Item $j.FullName $done -Force; if(Test-Path $set){ Move-Item $set $done -Force }
    "$(Get-Date -f 'HH:mm:ss') done $($j.BaseName)" | Add-Content "$out\runner.log"
  } else { Start-Sleep 5 }
}
