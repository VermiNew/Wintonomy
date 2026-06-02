#Requires -Version 7
# =============================================================
# wintonomy.ps1
# Interactive Windows setup automation with user control.
#
# Usage:
#   pwsh -File .\wintonomy.ps1
#   pwsh -File .\wintonomy.ps1 -Config .\config\example.psd1
#   pwsh -File .\wintonomy.ps1 -Config .\config\user.local.psd1 -Force
# =============================================================

[CmdletBinding()]
param(
    [string]$Config,    # path to .psd1 config file
    [switch]$Force      # skip all "already done" checks
)

[Console]::OutputEncoding = [System.Text.Encoding]::UTF8
[Console]::InputEncoding  = [System.Text.Encoding]::UTF8

$ErrorActionPreference = 'Stop'

# ── Self-elevation ────────────────────────────────────────────
# Must happen before module imports — no point loading modules
# just to immediately relaunch. Uses Windows Terminal if available,
# falls back to plain pwsh.

$isAdmin = ([Security.Principal.WindowsPrincipal][Security.Principal.WindowsIdentity]::GetCurrent()).IsInRole(
    [Security.Principal.WindowsBuiltInRole]::Administrator)

if (-not $isAdmin) {
    $argList = "-NoProfile -ExecutionPolicy Bypass -File `"$PSCommandPath`""
    if ($Config) { $argList += " -Config `"$Config`""  }
    if ($Force)  { $argList += ' -Force' }

    if (Get-Command wt.exe -ErrorAction SilentlyContinue) {
        Start-Process wt.exe -Verb RunAs -ArgumentList "pwsh $argList"
    } else {
        Start-Process pwsh   -Verb RunAs -ArgumentList $argList
    }
    exit 0
}

# ── Module imports ────────────────────────────────────────────

$ModulesDir = Join-Path $PSScriptRoot 'modules'

Import-Module (Join-Path $ModulesDir 'ui\colors.psm1')    -Force
Import-Module (Join-Path $ModulesDir 'ui\output.psm1')    -Force
Import-Module (Join-Path $ModulesDir 'ui\banners.psm1')   -Force
Import-Module (Join-Path $ModulesDir 'core\logging.psm1') -Force
Import-Module (Join-Path $ModulesDir 'core\confirm.psm1') -Force
Import-Module (Join-Path $ModulesDir 'core\utils.psm1')      -Force
Import-Module (Join-Path $ModulesDir 'system\identity.psm1') -Force
Import-Module (Join-Path $ModulesDir 'system\os.psm1')       -Force
Import-Module (Join-Path $ModulesDir 'system\power.psm1')    -Force
Import-Module (Join-Path $ModulesDir 'system\network.psm1')  -Force
Import-Module (Join-Path $ModulesDir 'system\privacy.psm1')  -Force
Import-Module (Join-Path $ModulesDir 'system\update.psm1')   -Force
Import-Module (Join-Path $ModulesDir 'apps\packages.psm1')   -Force
Import-Module (Join-Path $ModulesDir 'apps\groups.psm1')     -Force
Import-Module (Join-Path $ModulesDir 'dev\vcs.psm1')         -Force
Import-Module (Join-Path $ModulesDir 'dev\runtimes.psm1')    -Force

# ── Startup checks ────────────────────────────────────────────

if (-not (Test-IsPwsh7)) {
    Write-Host "ERROR: PowerShell 7+ required. Current: $($PSVersionTable.PSVersion)" -ForegroundColor Red
    exit 1
}

# ── Global flags ──────────────────────────────────────────────

$global:WINTONOMY_FORCE = $Force.IsPresent

# ── Logging ───────────────────────────────────────────────────

$logFile = Initialize-Log
Write-Log "Config: $(if ($Config) { $Config } else { '(none)' })" 'INFO'
Write-Log "Force:  $($global:WINTONOMY_FORCE)" 'INFO'

# ── Config loading ────────────────────────────────────────────

$cfg = $null

if ($Config) {
    if (-not (Test-Path $Config)) {
        Write-Fail "Config file not found: $Config"
        exit 1
    }
    try {
        $cfg = Import-PowerShellDataFile (Resolve-Path $Config)
        Write-Log "Loaded config: $($cfg.ProfileName)" 'INFO'
    } catch {
        Write-Fail "Failed to load config: $($_.Exception.Message)"
        exit 1
    }
}

# ── Banner ────────────────────────────────────────────────────

$subtitle = if ($cfg) {
    "$($cfg.ProfileName)   |   $env:USERNAME @ $env:COMPUTERNAME"
} else {
    "PowerShell $($PSVersionTable.PSVersion)   |   $env:USERNAME @ $env:COMPUTERNAME"
}

Write-Banner 'WINTONOMY' $subtitle
Write-Log 'Wintonomy started' 'INFO'

if (-not $cfg) {
    Write-Warn 'No config file specified — nothing to do.'
    Write-Step "Run: pwsh -File .\wintonomy.ps1 -Config .\config\example.psd1"
}

# ── System steps ─────────────────────────────────────────────

if ($cfg) {
    $sys = $cfg.System
    $feat = $cfg.Features

    if ($feat.SetComputerName -and $sys.ComputerName) { Set-ComputerName -Name $sys.ComputerName }
    if ($feat.SetDriveLabel   -and $sys.DriveLabel)   { Set-DriveLabel   -Label $sys.DriveLabel  }
    if ($feat.EnableLongPaths)                         { Enable-LongPaths }
    if ($feat.SetExplorerSettings)                     { Set-ExplorerSettings }
    if ($feat.DisableSearchIndexing)                   { Disable-SearchIndexing }
    if ($feat.SetPowerPlan -and $sys.PowerPlan)        { Set-PowerPlan -Plan $sys.PowerPlan }
    if ($feat.SetPowerTimeouts -and $sys.PowerTimeouts) {
        Set-PowerTimeouts -DiskMinutes $sys.PowerTimeouts.DiskMinutes -SleepMinutes $sys.PowerTimeouts.SleepMinutes
    }
    if ($feat.DisableHibernation)                      { Disable-Hibernation }
    if ($feat.ConfigureDns -and $sys.Dns)              { Set-DnsServers -Preset $sys.Dns }
    if ($feat.DisableTelemetry)                        { Disable-Telemetry }
    if ($feat.DisableAdvertisingId)                    { Disable-AdvertisingId }
    if ($feat.DisableActivityHistory)                  { Disable-ActivityHistory }
    if ($feat.DisableCopilot)                          { Disable-Copilot }
    if ($feat.DisableRecall)                           { Disable-Recall }
    if ($feat.DisableGameDvr)                          { Disable-GameDvr }
    if ($feat.SetWindowsUpdatePolicy)                  { Set-WindowsUpdatePolicy }
}

# ── Apps ──────────────────────────────────────────────────

if ($cfg -and $cfg.Apps) {
    Install-AllGroups -Apps $cfg.Apps
}

# ── Dev ──────────────────────────────────────────────────

if ($cfg -and $cfg.Dev) {
    $dev = $cfg.Dev

    if ($dev.Git)    { Set-GitConfig -GitConfig $dev.Git }
    if ($dev.GitHub) { Invoke-GhLogin }
    if ($dev.Npm)    { Install-NpmGlobals -Packages $dev.Npm.Globals }
    if ($dev.Pip)    { Install-PipGlobals -Packages $dev.Pip.Globals }
}
