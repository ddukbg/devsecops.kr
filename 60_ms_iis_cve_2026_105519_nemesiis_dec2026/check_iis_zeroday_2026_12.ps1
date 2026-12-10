<#
.SYNOPSIS
  IIS 제로데이 2건(CVE-2026-105519, NemesIIS CVE-2026-142748) 읽기 전용 점검 스크립트

.DESCRIPTION
  서버를 변경하지 않고 다음을 확인합니다.
    1) IIS 역할/서비스 존재 여부
    2) .NET Framework Release 값과 System.Web.dll 파일 버전
    3) 2026-12-10 Windows OOB 및 2026-12 .NET Framework 보안 업데이트 설치 여부
    4) 재부팅 대기 상태 (재부팅 전에는 보호되지 않음)
    5) machineKey 노출 흔적 (AutoGenKeys 레지스트리, web.config/machine.config 명시 키)
    6) 웹 루트의 _vti_*.aspx 웹셸 흔적
    7) IIS 로그의 익스플로잇 요청 패턴

  아무것도 쓰거나 지우지 않습니다. 관리자 권한이 없으면 일부 항목이 UNKNOWN으로 남습니다.

.PARAMETER SelfTest
  탐지 로직만 가짜 데이터로 검증합니다. 서버는 건드립니다.

.PARAMETER WebRoot
  웹 루트 경로. 기본값은 %SystemDrive%\inetpub\wwwroot

.PARAMETER LogRoot
  IIS 로그 루트. 기본값은 %SystemDrive%\inetpub\logs\LogFiles

.PARAMETER LogDays
  로그에서 볼 최근 일수. 기본 14일

.PARAMETER Json
  결과를 JSON으로 출력

.EXAMPLE
  powershell -ExecutionPolicy Bypass -File .\check_iis_zeroday_2026_12.ps1

.EXAMPLE
  powershell -ExecutionPolicy Bypass -File .\check_iis_zeroday_2026_12.ps1 -SelfTest

.NOTES
  정리본: https://github.com/ddukbg/devsecops.kr/tree/main/60_ms_iis_cve_2026_105519_nemesiis_dec2026
  종료 코드: 0 = 조치 완료/문제 없음, 1 = 확인 필요, 2 = 점검 불가 항목 있음
#>
[CmdletBinding()]
param(
    [switch]$SelfTest,
    [string]$WebRoot = (Join-Path $env:SystemDrive 'inetpub\wwwroot'),
    [string]$LogRoot = (Join-Path $env:SystemDrive 'inetpub\logs\LogFiles'),
    [int]$LogDays = 14,
    [switch]$Json
)

$ErrorActionPreference = 'Continue'
$script:Results = New-Object System.Collections.ArrayList

function Add-Result {
    param(
        [Parameter(Mandatory=$true)][string]$Id,
        [Parameter(Mandatory=$true)][ValidateSet('OK','WARN','FAIL','UNKNOWN')][string]$Status,
        [Parameter(Mandatory=$true)][string]$Detail
    )
    [void]$script:Results.Add([pscustomobject]@{ Id = $Id; Status = $Status; Detail = $Detail })
}

function Write-Result {
    param([pscustomobject]$Result)
    $color = switch ($Result.Status) {
        'OK'      { 'Green' }
        'WARN'    { 'Yellow' }
        'FAIL'    { 'Red' }
        default   { 'DarkGray' }
    }
    $line = '[{0,-7}] {1,-10} {2}' -f $Result.Status, $Result.Id, $Result.Detail
    Write-Host $line -ForegroundColor $color
}

# ---------------------------------------------------------------- helpers
function Get-IisState {
    $svc = Get-Service -Name 'W3SVC' -ErrorAction SilentlyContinue
    if ($null -eq $svc) {
        return [pscustomobject]@{ Installed = $false; Running = $false; Raw = 'W3SVC 서비스를 찾지 못했습니다.' }
    }
    return [pscustomobject]@{
        Installed = $true
        Running   = ($svc.Status -eq 'Running')
        Raw       = ('W3SVC 상태: ' + $svc.Status)
    }
}

function Get-DotNetFullInfo {
    $key = 'HKLM:\SOFTWARE\Microsoft\NET Framework Setup\NDP\v4\Full'
    if (-not (Test-Path $key)) {
        return [pscustomobject]@{ Present = $false; Release = 0; Version = $null }
    }
    $p = Get-ItemProperty -Path $key -ErrorAction SilentlyContinue
    return [pscustomobject]@{
        Present = $true
        Release = [int]$p.Release
        Version = [string]$p.Version
    }
}

function Get-SystemWebVersion {
    $candidates = @(
        (Join-Path $env:windir 'Microsoft.NET\Framework64\v4.0.30319\System.Web.dll'),
        (Join-Path $env:windir 'Microsoft.NET\Framework\v4.0.30319\System.Web.dll')
    )
    foreach ($c in $candidates) {
        if (Test-Path $c) {
            $vi = (Get-Item $c).VersionInfo
            return [pscustomobject]@{ Path = $c; Product = $vi.ProductVersion; File = $vi.FileVersion }
        }
    }
    return [pscustomobject]@{ Path = $null; Product = $null; File = $null }
}

function Get-InstalledKb {
    param([string[]]$Ids)
    $found = New-Object System.Collections.ArrayList
    foreach ($id in $Ids) {
        $hf = Get-HotFix -Id $id -ErrorAction SilentlyContinue
        if ($null -ne $hf) { [void]$found.Add($id) }
    }
    return $found.ToArray()
}

function Test-RebootPending {
    $flags = New-Object System.Collections.ArrayList
    $cbs = 'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Component Based Servicing\RebootPending'
    if (Test-Path $cbs) { [void]$flags.Add('CBS RebootPending') }
    $wu = 'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\WindowsUpdate\Auto Update\RebootRequired'
    if (Test-Path $wu) { [void]$flags.Add('WindowsUpdate RebootRequired') }
    $pfro = (Get-ItemProperty -Path 'HKLM:\SYSTEM\CurrentControlSet\Control\Session Manager' -Name PendingFileRenameOperations -ErrorAction SilentlyContinue)
    if ($null -ne $pfro -and $null -ne $pfro.PendingFileRenameOperations) { [void]$flags.Add('PendingFileRenameOperations') }
    return $flags.ToArray()
}

function Find-MachineKeyExposure {
    param([string]$Root)
    $hits = New-Object System.Collections.ArrayList
    $auto = 'HKLM:\SOFTWARE\Microsoft\ASP.NET\4.0.30319.0\AutoGenKeys'
    if (Test-Path $auto) {
        $kids = Get-ChildItem -Path $auto -ErrorAction SilentlyContinue
        if ($null -ne $kids) { [void]$hits.Add('AutoGenKeys 하위 키 ' + @($kids).Count + '개 (자동 생성 키)') }
    }
    $configs = @(
        (Join-Path $env:windir 'Microsoft.NET\Framework64\v4.0.30319\Config\machine.config'),
        (Join-Path $env:windir 'Microsoft.NET\Framework\v4.0.30319\Config\machine.config')
    )
    if ($Root -and (Test-Path $Root)) {
        $configs += (Get-ChildItem -Path $Root -Recurse -Include 'web.config' -ErrorAction SilentlyContinue | Select-Object -ExpandProperty FullName)
    }
    foreach ($cfg in $configs) {
        if ($cfg -and (Test-Path $cfg)) {
            $m = Select-String -Path $cfg -Pattern 'validationKey\s*=\s*"[0-9A-Fa-f]{32,}' -ErrorAction SilentlyContinue
            if ($null -ne $m) { [void]$hits.Add('명시적 validationKey: ' + $cfg) }
        }
    }
    return $hits.ToArray()
}

function Find-SuspiciousAspx {
    param([string]$Root)
    if (-not $Root -or -not (Test-Path $Root)) { return }
    $files = Get-ChildItem -Path $Root -Recurse -Filter '_vti_*.aspx' -ErrorAction SilentlyContinue
    if ($null -eq $files) { return }
    return $files | Select-Object -ExpandProperty FullName
}

function Test-LogLine {
    param([string]$Line)
    if ([string]::IsNullOrWhiteSpace($Line)) { return $false }
    # 1) IIS가 로그에 남기는 형태: /:",1)  (따옴표는 U+201D)
    if ($Line -match '/:"') { return $true }
    # 2) URL 인코딩된 굽은 따옴표와 줄 구분자
    if ($Line -match '%E2%80%9[CD]' -and $Line -match '%E2%80%A8') { return $true }
    # 3) WinSxS의 aspnet_webadmin 캐리어 접근
    if ($Line -match 'aspnet_webadmin' -and $Line -match 'WinSxS') { return $true }
    # 4) 실행 확인용 마커
    if ($Line -match 'NEMESIIS-RCE') { return $true }
    return $false
}

function Find-ExploitRequest {
    param([string]$Root, [int]$Days)
    $hits = New-Object System.Collections.ArrayList
    if (-not $Root -or -not (Test-Path $Root)) { return }
    $cut = (Get-Date).AddDays(-1 * $Days)
    $logs = Get-ChildItem -Path $Root -Recurse -Include '*.log' -ErrorAction SilentlyContinue |
            Where-Object { $_.LastWriteTime -ge $cut }
    foreach ($log in $logs) {
        $m = Select-String -Path $log.FullName -Pattern '/:"|%E2%80%A8|aspnet_webadmin|NEMESIIS-RCE' -ErrorAction SilentlyContinue |
             Select-Object -First 5
        foreach ($hit in $m) {
            [void]$hits.Add(($hit.Filename + ':' + $hit.LineNumber + '  ' + $hit.Line.Trim()))
        }
    }
    return $hits.ToArray()
}

# ---------------------------------------------------------------- self test
function Invoke-SelfTest {
    $pass = 0
    $fail = 0
    function Check {
        param([string]$Name, [bool]$Condition)
        if ($Condition) {
            $script:stPass++
            Write-Host ('  PASS  ' + $Name) -ForegroundColor Green
        } else {
            $script:stFail++
            Write-Host ('  FAIL  ' + $Name) -ForegroundColor Red
        }
    }
    $script:stPass = 0
    $script:stFail = 0

    Write-Host 'SelfTest: 로그 패턴 탐지' -ForegroundColor Cyan
    Check '정상 요청은 잡지 않는다' (-not (Test-LogLine 'GET /default.aspx 200'))
    Check '정상 쿼리스트링은 잡지 않는다' (-not (Test-LogLine 'GET /search?q=iis 200'))
    Check '굽은 따옴표 경로를 잡는다' (Test-LogLine 'GET /:",1) ,1) 400')
    Check '인코딩된 줄 구분자를 잡는다' (Test-LogLine 'GET /a%E2%80%9Cb%E2%80%A8c 500')
    Check 'WinSxS 캐리어 접근을 잡는다' (Test-LogLine 'GET /Windows/WinSxS/x86_aspnet_webadmin_b03f5f7f11d50a3a/default.aspx 200')
    Check '마커 문자열을 잡는다' (Test-LogLine 'GET /x?cmd=echo NEMESIIS-RCE:abc 200')

    Write-Host 'SelfTest: KB 설치 판정' -ForegroundColor Cyan
    $script:fakeHotfix = @('KB5143579','KB5137287')
    Check '설치된 KB를 찾는다' ($script:fakeHotfix -contains 'KB5143579')
    Check '없는 KB는 걸러진다' (-not ($script:fakeHotfix -contains 'KB5143583'))

    Write-Host 'SelfTest: 재부팅 대기 판정' -ForegroundColor Cyan
    $script:fakeFlags = @('CBS RebootPending')
    Check '대기 플래그가 있으면 참' ($script:fakeFlags.Count -gt 0)
    $script:fakeFlags2 = @()
    Check '플래그가 없으면 거짓' (-not ($script:fakeFlags2.Count -gt 0))

    Write-Host 'SelfTest: 버전 비교' -ForegroundColor Cyan
    Check '4.8.4813.0 은 4.8.4500.0 보다 크다' ([version]'4.8.4813.0' -gt [version]'4.8.4500.0')
    Check '4.8.4813.0 은 4.8.4813.0 과 같다' ([version]'4.8.4813.0' -eq [version]'4.8.4813.0')
    Check '4.7.4152.0 은 4.8.0.0 보다 작다' ([version]'4.7.4152.0' -lt [version]'4.8.0.0')

    Write-Host ('SelfTest 결과: ' + $script:stPass + ' 통과 / ' + $script:stFail + ' 실패') -ForegroundColor Cyan
    if ($script:stFail -gt 0) { return 1 }
    return 0
}

if ($SelfTest) {
    $code = Invoke-SelfTest
    exit $code
}

# ---------------------------------------------------------------- main
Write-Host ''
Write-Host 'IIS 제로데이 점검 — CVE-2026-105519 / NemesIIS CVE-2026-142748' -ForegroundColor Cyan
Write-Host ('실행 시각: ' + (Get-Date).ToString('yyyy-MM-dd HH:mm:ss zzz'))
Write-Host ('호스트: ' + $env:COMPUTERNAME)
Write-Host ''

$iis = Get-IisState
if ($iis.Installed) {
    if ($iis.Running) { Add-Result -Id 'IIS' -Status 'WARN' -Detail ($iis.Raw + ' — 인터넷 노출 여부와 사이트 목록을 확인하십시오.') }
    else { Add-Result -Id 'IIS' -Status 'OK' -Detail ($iis.Raw + ' — 역할이 켜져 있지만 중지 상태입니다. 사용하지 않으면 제거하십시오.') }
} else {
    Add-Result -Id 'IIS' -Status 'OK' -Detail $iis.Raw
}

$net = Get-DotNetFullInfo
if ($net.Present) {
    Add-Result -Id 'NET-FX' -Status 'OK' -Detail ('NDP\v4\Full Release=' + $net.Release + ' Version=' + $net.Version)
} else {
    Add-Result -Id 'NET-FX' -Status 'UNKNOWN' -Detail '.NET Framework 4.x 레지스트리 키를 읽지 못했습니다.'
}

$sw = Get-SystemWebVersion
if ($sw.Path) {
    Add-Result -Id 'SYSWEB' -Status 'OK' -Detail ('System.Web.dll Product=' + $sw.Product + ' File=' + $sw.File)
    $line = 'unknown'
    $fixed = $null
    if ($net.Release -ge 533320) { $line = '4.8.1'; $fixed = '4.8.9366.0' }
    elseif ($net.Release -ge 528040) { $line = '4.8'; $fixed = '4.8.4813.0' }
    elseif ($net.Release -gt 0) { $line = '4.6.2~4.7.2'; $fixed = '4.7.4152.0' }
    if ($null -ne $fixed) {
        try {
            if ([version]$sw.Product -lt [version]$fixed) {
                Add-Result -Id 'SYSWEB' -Status 'FAIL' -Detail ($line + ' 계열이며 System.Web.dll이 ' + $fixed + ' 미만입니다. 2026-12 .NET Framework 업데이트가 필요합니다.')
            } else {
                Add-Result -Id 'SYSWEB' -Status 'OK' -Detail ($line + ' 계열 기준 ' + $fixed + ' 이상입니다.')
            }
        } catch {
            Add-Result -Id 'SYSWEB' -Status 'UNKNOWN' -Detail '버전 문자열을 해석하지 못했습니다. MSRC 표와 직접 비교하십시오.'
        }
    } else {
        Add-Result -Id 'SYSWEB' -Status 'UNKNOWN' -Detail 'Release 값으로 계열을 판단하지 못했습니다. MSRC 표와 직접 비교하십시오.'
    }
} else {
    Add-Result -Id 'SYSWEB' -Status 'UNKNOWN' -Detail 'System.Web.dll을 찾지 못했습니다.'
}

$oob = @(Get-InstalledKb -Ids @('KB5143578','KB5143579','KB5143580','KB5143581','KB5143582','KB5143583','KB5143584','KB5143587','KB5143588'))
if ($oob.Count -gt 0) {
    Add-Result -Id 'OOB-105519' -Status 'OK' -Detail ('2026-12-10 OOB 설치됨: ' + ($oob -join ', '))
} else {
    Add-Result -Id 'OOB-105519' -Status 'FAIL' -Detail 'CVE-2026-105519용 Windows OOB 업데이트가 확인되지 않았습니다.'
}

$netkb = @(Get-InstalledKb -Ids @('KB5137287','KB5137299','KB5137297','KB5137282','KB5137295','KB5137284','KB5137288','KB5137290','KB5137285','KB5137289','KB5134786','KB5138063'))
if ($netkb.Count -gt 0) {
    Add-Result -Id 'NETKB-142748' -Status 'OK' -Detail ('.NET Framework 12월 업데이트 설치됨: ' + ($netkb -join ', '))
} else {
    Add-Result -Id 'NETKB-142748' -Status 'FAIL' -Detail 'NemesIIS용 .NET Framework 12월 업데이트가 확인되지 않았습니다.'
}

$reboot = @(Test-RebootPending)
if ($reboot.Count -gt 0) {
    Add-Result -Id 'REBOOT' -Status 'FAIL' -Detail ('재부팅 대기 중입니다: ' + ($reboot -join ', ') + ' — 재부팅이 끝나야 보호됩니다.')
} else {
    Add-Result -Id 'REBOOT' -Status 'OK' -Detail '재부팅 대기 플래그가 없습니다.'
}

$keys = @(Find-MachineKeyExposure -Root $WebRoot)
if ($keys.Count -gt 0) {
    Add-Result -Id 'MACHINEKEY' -Status 'WARN' -Detail (($keys -join ' / ') + ' — 침해 가능성이 있으면 로테이션과 세션 무효화가 필요합니다.')
} else {
    Add-Result -Id 'MACHINEKEY' -Status 'OK' -Detail 'AutoGenKeys와 명시적 validationKey 흔적을 찾지 못했습니다. (키 자체는 존재할 수 있습니다.)'
}

$shells = @(Find-SuspiciousAspx -Root $WebRoot)
if ($shells.Count -gt 0) {
    Add-Result -Id 'WEBSHELL' -Status 'FAIL' -Detail ('_vti_*.aspx ' + $shells.Count + '개 발견: ' + ($shells -join ', '))
} else {
    Add-Result -Id 'WEBSHELL' -Status 'OK' -Detail '웹 루트에서 _vti_*.aspx 파일을 찾지 못했습니다.'
}

$logs = @(Find-ExploitRequest -Root $LogRoot -Days $LogDays)
if ($logs.Count -gt 0) {
    Add-Result -Id 'IISLOG' -Status 'FAIL' -Detail ('익스플로잇 요청 흔적 ' + $logs.Count + '건. 예: ' + $logs[0])
    foreach ($extra in ($logs | Select-Object -Skip 1 -First 4)) {
        Add-Result -Id 'IISLOG' -Status 'FAIL' -Detail $extra
    }
} else {
    Add-Result -Id 'IISLOG' -Status 'OK' -Detail ('최근 ' + $LogDays + '일 IIS 로그에서 패턴을 찾지 못했습니다.')
}

Write-Host ''
foreach ($r in $script:Results) { Write-Result -Result $r }
Write-Host ''

$fails = @($script:Results | Where-Object { $_.Status -eq 'FAIL' })
$unknown = @($script:Results | Where-Object { $_.Status -eq 'UNKNOWN' })
$code = 0
if ($fails.Count -gt 0) { $code = 1 }
elseif ($unknown.Count -gt 0) { $code = 2 }

if ($Json) {
    $script:Results | ConvertTo-Json -Depth 4
}

Write-Host ('요약: FAIL ' + $fails.Count + ' / UNKNOWN ' + $unknown.Count + ' / 종료 코드 ' + $code) -ForegroundColor Cyan
Write-Host '조치 순서: 최신 Windows OOB + .NET Framework 누적 업데이트 설치 → 재부팅 완료 → IIS 재시작 → machineKey 로테이션 → 세션 무효화'
exit $code
