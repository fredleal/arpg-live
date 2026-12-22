<#
.SYNOPSIS
  Read-only diagnostic for WSL on Windows. Changes nothing.

.DESCRIPTION
  Checks the Windows build, CPU virtualization, hypervisor, the WSL optional features,
  WSL services, the WSL version and installed distributions, then tries to start the
  default distribution. Prints a summary with likely causes.
  Run from PowerShell. Some checks are skipped when not running as administrator.

.EXAMPLE
  PS> .\setup\windows\diagnose-wsl.ps1
#>

$ErrorActionPreference = 'Continue'
$env:WSL_UTF8 = '1'
$findings = New-Object System.Collections.Generic.List[string]

function Section($title) { Write-Host "`n=== $title ===" -ForegroundColor Cyan }

$isAdmin = ([Security.Principal.WindowsPrincipal][Security.Principal.WindowsIdentity]::GetCurrent()
           ).IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)

Section 'Windows'
$os = Get-CimInstance Win32_OperatingSystem
Write-Host "$($os.Caption) build $($os.BuildNumber) ($($os.OSArchitecture))"
Write-Host "Running as administrator: $isAdmin"
if ([int]$os.BuildNumber -lt 19041) { $findings.Add('Windows build is older than 19041; WSL2 needs Windows 10 2004 or later.') }
if ([int]$os.BuildNumber -lt 22621) { $findings.Add('networkingMode=mirrored needs Windows 11 22H2 (build 22621) or later; skip that setting.') }

Section 'Virtualization'
$cpu = Get-CimInstance Win32_Processor | Select-Object -First 1
$cs = Get-CimInstance Win32_ComputerSystem
Write-Host "CPU: $($cpu.Name)"
Write-Host "VirtualizationFirmwareEnabled: $($cpu.VirtualizationFirmwareEnabled)"
Write-Host "HypervisorPresent: $($cs.HypervisorPresent)"
if (-not $cs.HypervisorPresent -and -not $cpu.VirtualizationFirmwareEnabled) {
  $findings.Add('CPU virtualization looks disabled in firmware: enable SVM Mode in the BIOS/UEFI (AMD).')
}

Section 'Optional features'
if ($isAdmin) {
  foreach ($name in 'Microsoft-Windows-Subsystem-Linux', 'VirtualMachinePlatform') {
    $f = Get-WindowsOptionalFeature -Online -FeatureName $name -ErrorAction SilentlyContinue
    $state = if ($f) { $f.State } else { 'Unknown' }
    Write-Host "${name}: $state"
    if ($state -ne 'Enabled') { $findings.Add("Feature $name is $state; enable it (admin) and reboot.") }
  }
} else {
  Write-Host 'Skipped (needs administrator). Re-run elevated to check features.'
}

Section 'Services'
Get-Service -Name 'WSLService', 'LxssManager', 'vmcompute' -ErrorAction SilentlyContinue |
  Format-Table Name, Status, StartType -AutoSize | Out-String | Write-Host

Section 'WSL'
$wsl = Get-Command wsl.exe -ErrorAction SilentlyContinue
if (-not $wsl) {
  $findings.Add('wsl.exe not found: install WSL with "wsl --install" (admin).')
} else {
  Write-Host '--- wsl --version'; & wsl.exe --version 2>&1 | Write-Host
  Write-Host '--- wsl --status';  & wsl.exe --status 2>&1 | Write-Host
  Write-Host '--- wsl -l -v';     $list = & wsl.exe -l -v 2>&1; $list | Write-Host
  if (($list | Out-String) -match 'no installed distributions|não há distribuições') {
    $findings.Add('No distribution installed: run "wsl --install -d Ubuntu-24.04".')
  }

  Section 'Start test (20 s timeout)'
  $job = Start-Job { $env:WSL_UTF8 = '1'; & wsl.exe -e sh -c 'echo WSL_OK; uname -a' 2>&1 }
  if (Wait-Job $job -Timeout 20) {
    $out = Receive-Job $job | Out-String
    Write-Host $out
    if ($out -notmatch 'WSL_OK') { $findings.Add('The default distribution failed to start; see the error above (often fixed by "wsl --update" or reinstalling the distro).') }
  } else {
    Stop-Job $job
    $findings.Add('Starting WSL timed out after 20 s; try "wsl --shutdown" and "wsl --update".')
  }
  Remove-Job $job -Force
}

Section 'Summary'
if ($findings.Count -eq 0) {
  Write-Host 'No problems detected.' -ForegroundColor Green
} else {
  $findings | ForEach-Object { Write-Host "- $_" -ForegroundColor Yellow }
}
