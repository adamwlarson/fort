param(
    [string]$Executable="build/Fort41/Fort.exe",
    [ValidateSet("solo","offline","tiers","host","home","roads")][string]$Mode="offline",
    [ValidateRange(1,8)][int]$Players=4,
    [string]$Label="",
    [switch]$Live,
    [switch]$Captures
)
$ErrorActionPreference="Stop"
$project=(Resolve-Path (Join-Path $PSScriptRoot "..")).Path
$exe=(Resolve-Path (Join-Path $project $Executable)).Path
$scenario="performance41"
if($Mode -eq "home"){$scenario="home40_perf"}
if($Mode -eq "roads"){$scenario="roads39_perf"}
if($Mode -eq "solo" -or $Mode -eq "tiers"){$Players=1}
if(!$Label){$Label="$Mode$Players-$(Get-Date -Format 'yyyyMMdd-HHmmss')"}
if($Label -notmatch '^[a-zA-Z0-9_-]+$'){throw 'Use a simple label'}
$out=Join-Path $project "build/perf41/$Label"
if(Test-Path -LiteralPath $out){throw "Choose a new label to preserve results in $out"}
[IO.Directory]::CreateDirectory($out)|Out-Null
$gd=Join-Path $PSScriptRoot "$scenario.gd"
$common=' --script "'+$gd+'" -- "--out='+($out -replace '\\','/')+'" --crew='+$Players
if($Live){$common+=' --live'}
if($Captures){$common+=' --captures'}
if($Mode -in @('home','roads')){$common+=' --fort-test'}
$processes=@()
$originalAppData=$env:APPDATA
try {
    $n=if($Mode -eq 'host'){$Players}else{1}
    foreach($i in 1..$n){
        $env:APPDATA=Join-Path $out "settings$i"
        [IO.Directory]::CreateDirectory($env:APPDATA)|Out-Null
        $prefix=if($i -eq 1){'bench'}else{"peer$i"}
        $argsGame=if($i -eq 1){'--windowed --borderless --disable-vsync --resolution 1920x1080'+$common+" --mode=$Mode"}else{'--headless --max-fps 60'+$common+' --mode=peer'}
        $p=Start-Process -FilePath $exe -WorkingDirectory $project -ArgumentList $argsGame -PassThru -WindowStyle Hidden -RedirectStandardOutput "$out/$prefix.log" -RedirectStandardError "$out/$prefix.err"
        $handle=$p.Handle
        $processes+=$p
        if($i -eq 1 -and $n -gt 1){
            $limit=(Get-Date).AddSeconds(40)
            while(-not (Test-Path "$out/listening.txt")){
                if($p.HasExited -or (Get-Date) -gt $limit){Get-Content "$out/bench.err" -First 6;throw "Host failed"}
                Start-Sleep -Milliseconds 150
            }
        }elseif($i -gt 1){Start-Sleep -Milliseconds 550}
    }
    $failed=$false
    foreach($p in $processes){
        if(!$p.WaitForExit(215000)){throw "Timeout in $out"}
        if($p.ExitCode -ne 0){$failed=$true}
    }
    Get-Content "$out/bench.log" | Select-String 'BENCH|DISPLAY|DIRECTOR |TIER |RESULT|_PERF PASS|EXPANSION '
    foreach($file in Get-ChildItem "$out/*.err"){
        if(Select-String -Path $file.FullName -Pattern 'ERROR:|CHECK FAILED'){
            Get-Content $file.FullName -First 8
            $failed=$true
        }
    }
    if($n -gt 1){Get-Content "$out/peer*.log" | Select-String 'PEER_FINAL'}
    if($failed -or !(Select-String -Path "$out/bench.log" -Pattern 'RESULT PASS|_PERF PASS')){throw "Incomplete run in $out"}
}finally{
    $env:APPDATA=$originalAppData
    foreach($process in $processes){if(!$process.HasExited){Stop-Process -Id $process.Id}}
}
