#Requires -Version 5.1
<#
.SYNOPSIS
  check_umber_finch.ps1 — read-only local check for Claude Desktop "umber-finch" artifacts (v1.0.0)
  Part of ddukbg/devsecops.kr · 125_claude_umber_finch_dec2026 (Post 125, 2026-12-29)

.DESCRIPTION
  READ ONLY — no network, no admin, changes nothing.
    1. Finds Claude Desktop's resources folder (umber-finch.bin sits next to app.asar)
    2. Reports whether resources\umber-finch.bin exists and its size
    3. Counts umber-finch identifiers inside app.asar:
         umber-finch · umberFinch · sendUmberFinch · umberFinchAsk · device_check_token · 4002574122
    4. Lists local trace files (umber-finch*.json) in the Claude user-data folder and
       "[umber-finch] worker forked" lines in its logs folder

  Exit codes: 0 = no umber-finch artifacts found
              1 = something was found (file, app.asar string, or trace file/log line)
              2 = could not locate a Claude Desktop folder

  Note: having umber-finch.json (or even umber-finch.bin) does NOT by itself prove a report
  was collected — Anthropic's FAQ says the file is created before anything is collected, and
  Team/Enterprise plans never ran the check. A missing file is not proof either (logs rotate).

.PARAMETER ResourcesDir
  Override the resources folder to scan (use for custom installs or testing).

.PARAMETER UserDataDir
  Override the Claude user-data folder to scan.

.PARAMETER Quiet
  Print nothing; only set the exit code.

.PARAMETER SelfTest
  Run built-in checks against synthetic temp folders.

.EXAMPLE
  powershell -ExecutionPolicy Bypass -File .\check_umber_finch.ps1
.EXAMPLE
  powershell -ExecutionPolicy Bypass -File .\check_umber_finch.ps1 -SelfTest
#>
[CmdletBinding()]
param(
  [string]$ResourcesDir,
  [string]$UserDataDir,
  [switch]$Quiet,
  [switch]$SelfTest
)

$ErrorActionPreference = 'Stop'
$script:Version = '1.0.0'
$script:Needles = @('umber-finch', 'umberFinch', 'sendUmberFinch', 'umberFinchAsk', 'device_check_token', '4002574122')
$script:Found = $false
$script:Scanned = 0
$script:UdScanned = 0
$script:TotalHits = 0
$script:LastRc = 0
$script:QuietMode = [bool]$Quiet

function Write-Say {
  param([string]$Message)
  if (-not $script:QuietMode) { Write-Output $Message }
}

function Get-ResourceCandidates {
  if ($ResourcesDir) { return @($ResourcesDir) }
  $list = New-Object System.Collections.Generic.List[string]
  $list.Add('/Applications/Claude.app/Contents/Resources')
  if ($HOME) { $list.Add((Join-Path $HOME 'Applications/Claude.app/Contents/Resources')) }
  $list.Add('/usr/lib/claude-desktop/resources')
  $list.Add('/usr/share/claude-desktop/resources')
  $list.Add('/opt/Claude/resources')
  $list.Add('/opt/claude-desktop/resources')
  if ($env:LOCALAPPDATA) {
    $base = Join-Path $env:LOCALAPPDATA 'AnthropicClaude'
    if (Test-Path -LiteralPath $base) {
      $apps = @(Get-ChildItem -LiteralPath $base -Directory -Filter 'app-*' -ErrorAction SilentlyContinue)
      foreach ($a in $apps) { $list.Add((Join-Path $a.FullName 'resources')) }
    }
    $list.Add((Join-Path $env:LOCALAPPDATA 'Programs\Claude\resources'))
    $list.Add((Join-Path $env:LOCALAPPDATA 'Claude\resources'))
  }
  return @($list | Select-Object -Unique)
}

function Get-UserDataCandidates {
  if ($UserDataDir) { return @($UserDataDir) }
  $list = New-Object System.Collections.Generic.List[string]
  if ($HOME) {
    $list.Add((Join-Path $HOME 'Library/Application Support/Claude'))
    $list.Add((Join-Path $HOME '.config/Claude'))
  }
  if ($env:APPDATA) { $list.Add((Join-Path $env:APPDATA 'Claude')) }
  return @($list | Select-Object -Unique)
}

function Count-Occurrences {
  param([string]$Text, [string]$Needle)
  $count = 0
  $idx = 0
  while ($true) {
    $i = $Text.IndexOf($Needle, $idx, [System.StringComparison]::Ordinal)
    if ($i -lt 0) { break }
    $count = $count + 1
    $idx = $i + 1
  }
  return $count
}

function Scan-ResourcesDir {
  param([string]$Res)
  if (-not (Test-Path -LiteralPath $Res -PathType Container)) { return }
  $asar = Join-Path $Res 'app.asar'
  $bin = Join-Path $Res 'umber-finch.bin'
  $ion = Join-Path $Res 'ion-dist.asar'
  if (-not (Test-Path -LiteralPath $asar) -and -not (Test-Path -LiteralPath $bin) -and -not (Test-Path -LiteralPath $ion)) { return }

  $script:Scanned = $script:Scanned + 1
  $parent = Split-Path -Parent $Res
  $folder = Split-Path -Leaf $parent
  Write-Say "== resources: $Res  [$folder]"

  if (Test-Path -LiteralPath $bin) {
    $script:Found = $true
    $size = (Get-Item -LiteralPath $bin).Length
    Write-Say ("  [FOUND] umber-finch.bin  ({0:N0} bytes)" -f $size)
  } else {
    Write-Say '  [ ok ]  umber-finch.bin not present'
  }

  if (Test-Path -LiteralPath $asar) {
    $size = (Get-Item -LiteralPath $asar).Length
    Write-Say ("  app.asar ({0:N0} bytes)" -f $size)
    $latin1 = [System.Text.Encoding]::GetEncoding(28591)
    $text = [System.IO.File]::ReadAllText($asar, $latin1)
    foreach ($n in $script:Needles) {
      $c = Count-Occurrences -Text $text -Needle $n
      if ($c -gt 0) {
        $script:Found = $true
        $script:TotalHits = $script:TotalHits + $c
        Write-Say "  [FOUND] $n x $c"
      } else {
        Write-Say "  [ ok ]  $n x 0"
      }
    }
    $text = $null
  } else {
    Write-Say "  [ -- ]  app.asar not found next to $Res"
  }
}

function Scan-UserDataDir {
  param([string]$Du)
  if (-not (Test-Path -LiteralPath $Du -PathType Container)) { return }
  $script:UdScanned = $script:UdScanned + 1
  Write-Say "== user data: $Du"
  foreach ($f in @('umber-finch.json', 'umber-finch-2.json', 'umber-finch-3.json')) {
    $p = Join-Path $Du $f
    if (Test-Path -LiteralPath $p) {
      $script:Found = $true
      $size = (Get-Item -LiteralPath $p).Length
      Write-Say ("  [FOUND] {0} ({1} bytes)" -f $f, $size)
    } else {
      Write-Say "  [ ok ]  $f not present"
    }
  }
  $logs = Join-Path $Du 'logs'
  if (Test-Path -LiteralPath $logs) {
    $hits = @()
    $files = @(Get-ChildItem -LiteralPath $logs -File -Recurse -ErrorAction SilentlyContinue)
    foreach ($lf in $files) {
      $m = Select-String -LiteralPath $lf.FullName -SimpleMatch -Pattern '[umber-finch] worker forked' -List -ErrorAction SilentlyContinue
      if ($m) { $hits += $lf.FullName }
    }
    if ($hits.Count -gt 0) {
      $script:Found = $true
      Write-Say "  [FOUND] log line '[umber-finch] worker forked' in:"
      foreach ($h in $hits) { Write-Say "           $h" }
    } else {
      Write-Say "  [ ok ]  no '[umber-finch] worker forked' line under logs/"
    }
  } else {
    Write-Say "  [ -- ]  no logs folder under $Du"
  }
}

function Invoke-Check {
  param([string[]]$ResDirs, [string[]]$UdDirs)
  $script:Found = $false
  $script:Scanned = 0
  $script:UdScanned = 0
  $script:TotalHits = 0

  Write-Say "Claude Desktop umber-finch check (read-only) · $($script:Version)"
  foreach ($r in $ResDirs) { if ($r) { Scan-ResourcesDir -Res $r } }
  foreach ($u in $UdDirs) { if ($u) { Scan-UserDataDir -Du $u } }

  if ($script:Scanned -eq 0 -and $script:UdScanned -eq 0) {
    Write-Say 'Could not locate Claude Desktop (no resources folder, no user data folder).'
    Write-Say 'If it is installed elsewhere, pass -ResourcesDir <path to resources> -UserDataDir <path to Claude data>.'
    $script:LastRc = 2
    return
  }

  Write-Say '----------------------------------------------------------------'
  Write-Say ("scanned: resources={0}  user_data={1}  app.asar string hits={2}" -f $script:Scanned, $script:UdScanned, $script:TotalHits)
  if ($script:Found) {
    Write-Say 'RESULT: umber-finch artifacts FOUND on this machine.'
    Write-Say '  · Update Claude Desktop (20.3155.2+ stable; 20.9373.0+ latest; 19.39161.8+ staggered) to remove the inactive code.'
    Write-Say '  · Seeing umber-finch.json or the file does not prove a report was collected (Anthropic Help Center FAQ).'
    $script:LastRc = 1
    return
  }
  Write-Say 'RESULT: no umber-finch file, app.asar string, or local trace found.'
  Write-Say '  (Absence is not proof nothing ever ran: logs rotate and older builds may differ.)'
  $script:LastRc = 0
  return
}

if ($SelfTest) {
  $pass = 0
  $fail = 0
  $tmp = Join-Path ([System.IO.Path]::GetTempPath()) ('umber-finch-selftest-' + [Guid]::NewGuid().ToString('N'))
  New-Item -ItemType Directory -Path $tmp -Force | Out-Null
  $script:QuietMode = $true
  try {
    # 1) clean synthetic install
    $cleanRes = Join-Path $tmp 'clean\resources'
    $cleanUd = Join-Path $tmp 'clean\userdata'
    New-Item -ItemType Directory -Path $cleanRes -Force | Out-Null
    New-Item -ItemType Directory -Path (Join-Path $cleanUd 'logs') -Force | Out-Null
    Set-Content -LiteralPath (Join-Path $cleanRes 'app.asar') -Value 'clean placeholder for app.asar' -Encoding ASCII
    Set-Content -LiteralPath (Join-Path $cleanUd 'logs\main.log') -Value 'normal log line' -Encoding ASCII
    Invoke-Check -ResDirs @($cleanRes) -UdDirs @($cleanUd)
    if ($script:LastRc -eq 0) { $pass++; Write-Host 'PASS  clean install exit 0' } else { $fail++; Write-Host "FAIL  clean install exit 0 (got $($script:LastRc))" }

    # 2) hit synthetic install
    $hitRes = Join-Path $tmp 'hit\resources'
    $hitUd = Join-Path $tmp 'hit\userdata'
    New-Item -ItemType Directory -Path $hitRes -Force | Out-Null
    New-Item -ItemType Directory -Path (Join-Path $hitUd 'logs') -Force | Out-Null
    Set-Content -LiteralPath (Join-Path $hitRes 'app.asar') -Value 'aa umber-finch bb umberFinch cc sendUmberFinch dd umberFinchAsk ee device_check_token ff 4002574122' -Encoding ASCII
    Set-Content -LiteralPath (Join-Path $hitRes 'umber-finch.bin') -Value '0123456789abcdef' -Encoding ASCII
    Set-Content -LiteralPath (Join-Path $hitUd 'umber-finch.json') -Value '{}' -Encoding ASCII
    Set-Content -LiteralPath (Join-Path $hitUd 'logs\main.log') -Value 'x [umber-finch] worker forked y' -Encoding ASCII
    Invoke-Check -ResDirs @($hitRes) -UdDirs @($hitUd)
    if ($script:LastRc -eq 1 -and $script:TotalHits -eq 6) { $pass++; Write-Host 'PASS  hit install exit 1, 6 string hits' } else { $fail++; Write-Host "FAIL  hit install (rc=$($script:LastRc), hits=$($script:TotalHits))" }

    # 3) app.asar string-only hit
    $strRes = Join-Path $tmp 'str\resources'
    $strUd = Join-Path $tmp 'str\userdata'
    New-Item -ItemType Directory -Path $strRes -Force | Out-Null
    New-Item -ItemType Directory -Path $strUd -Force | Out-Null
    Set-Content -LiteralPath (Join-Path $strRes 'app.asar') -Value '... "device_check_token" ...' -Encoding ASCII
    Invoke-Check -ResDirs @($strRes) -UdDirs @($strUd)
    if ($script:LastRc -eq 1) { $pass++; Write-Host 'PASS  app.asar string-only exit 1' } else { $fail++; Write-Host "FAIL  app.asar string-only (got $($script:LastRc))" }

    # 4) nothing found at all -> exit 2
    Invoke-Check -ResDirs @((Join-Path $tmp 'none\resources')) -UdDirs @((Join-Path $tmp 'none\userdata'))
    if ($script:LastRc -eq 2) { $pass++; Write-Host 'PASS  no Claude folder exit 2' } else { $fail++; Write-Host "FAIL  no Claude folder (got $($script:LastRc))" }
  } finally {
    Remove-Item -LiteralPath $tmp -Recurse -Force -ErrorAction SilentlyContinue
  }
  Write-Host '----------------------------------------------------------------'
  Write-Host "self-test: $pass passed, $fail failed"
  if ($fail -eq 0) { exit 0 } else { exit 1 }
}

$resDirs = Get-ResourceCandidates
$udDirs = Get-UserDataCandidates
Invoke-Check -ResDirs $resDirs -UdDirs $udDirs
exit $script:LastRc
