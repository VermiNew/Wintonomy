#Requires -Version 7
# =============================================================
# modules/system/power.psm1
# Power configuration — power plan, timeouts, hibernation.
# Depends on: ui/output, ui/banners, core/confirm, core/utils
# =============================================================

# Plan GUIDs (locale-independent)
$script:PowerPlans = @{
    'Ultimate Performance' = 'e9a42b02-d5df-448d-aa00-03f14749eb61'
    'High Performance'     = '8c5e7fda-e8bf-4a96-9a85-a6e23a8c635c'
    'Balanced'             = '381b4222-f694-41f0-9685-ff5bb260df2e'
    'Power Saver'          = 'a1841308-3541-4fab-bc81-f71556f20b4a'
}

# ── Set-PowerPlan ─────────────────────────────────────────────
# Activates the specified power plan.
# Ultimate Performance: unlocks it first if hidden (Pro/Enterprise).
# Falls back to High Performance if unavailable (Home edition).
# Idempotent — skips if already active.

function Set-PowerPlan {
    param(
        [Parameter(Mandatory)][string]$Plan
    )

    Write-Header 'Power plan'

    $guid = if ($script:PowerPlans.ContainsKey($Plan)) { $script:PowerPlans[$Plan] } else { $Plan }

    # Ultimate Performance may be hidden — try to unlock it first
    if ($guid -eq $script:PowerPlans['Ultimate Performance']) {
        $listed = powercfg /list | Select-String $guid
        if (-not $listed) {
            Write-Step 'Unlocking Ultimate Performance plan...'
            powercfg /duplicatescheme $guid 2>&1 | Out-Null
            $listed = powercfg /list | Select-String $guid
        }
        if (-not $listed) {
            Write-Warn "Ultimate Performance not available on this edition — falling back to High Performance"
            $Plan = 'High Performance'
            $guid = $script:PowerPlans['High Performance']
        }
    }

    $active = ((powercfg /getactivescheme) -replace '.*GUID:\s*(\S+).*', '$1').Trim()

    if (Test-ShouldSkip -Done ($active -ieq $guid) -Label 'PowerPlan') {
        Write-Skip "Power plan already set to '$Plan'"
        return
    }

    Write-Step "Activate: $Plan"

    if (-not (Confirm-Step "Set power plan to '$Plan'?")) {
        Write-Skip 'Power plan'
        return
    }

    try {
        $result = powercfg /setactive $guid 2>&1
        if ($LASTEXITCODE -ne 0) { throw $result }
        Write-OK "Power plan set to '$Plan'"
    } catch {
        Write-Fail "Failed to set power plan: $_"
    }
}

# ── Set-PowerTimeouts ─────────────────────────────────────────
# Configures disk and sleep timeouts on the active power plan.
# Use 0 for "never". Values are in minutes.
#
# Typical setup for a workstation:
#   Set-PowerTimeouts -DiskMinutes 15 -SleepMinutes 0

function Set-PowerTimeouts {
    param(
        [int]$DiskMinutes  = 15,   # turn off hard disk after N minutes (0 = never)
        [int]$SleepMinutes = 0     # sleep after N minutes (0 = never)
    )

    Write-Header 'Power timeouts'

    $diskSec  = $DiskMinutes  * 60
    $sleepSec = $SleepMinutes * 60

    $diskLabel  = if ($DiskMinutes  -eq 0) { 'never' } else { "${DiskMinutes} min" }
    $sleepLabel = if ($SleepMinutes -eq 0) { 'never' } else { "${SleepMinutes} min" }

    Write-Step "Disk off: $diskLabel   |   Sleep: $sleepLabel"

    if (-not (Confirm-Step 'Apply power timeout settings?')) {
        Write-Skip 'Power timeouts'
        return
    }

    $errors = 0

    # Disk turn-off (AC)
    powercfg /setacvalueindex SCHEME_CURRENT SUB_DISK DISKIDLE $diskSec 2>&1 | Out-Null
    if ($LASTEXITCODE -ne 0) { Write-Fail 'Failed to set disk timeout'; $errors++ }

    # Sleep / standby (AC)
    powercfg /setacvalueindex SCHEME_CURRENT SUB_SLEEP STANDBYIDLE $sleepSec 2>&1 | Out-Null
    if ($LASTEXITCODE -ne 0) { Write-Fail 'Failed to set sleep timeout'; $errors++ }

    # Hibernate (AC) — also set to never when sleep = never
    if ($SleepMinutes -eq 0) {
        powercfg /setacvalueindex SCHEME_CURRENT SUB_SLEEP HIBERNATEIDLE 0 2>&1 | Out-Null
    }

    # Apply changes to active plan
    powercfg /setactive SCHEME_CURRENT 2>&1 | Out-Null

    if ($errors -eq 0) {
        Write-OK "Disk off: $diskLabel   |   Sleep: $sleepLabel"
    }
}

# ── Disable-Hibernation ───────────────────────────────────────
# Turns off hibernation and removes hiberfil.sys (~several GB).
# Idempotent — skips if hibernation is already off.

function Disable-Hibernation {
    Write-Header 'Hibernation'

    $hiberFile = 'C:\hiberfil.sys'

    if (Test-ShouldSkip -Done (-not (Test-Path $hiberFile)) -Label 'Hibernation') {
        Write-Skip 'Hibernation already disabled'
        return
    }

    $size = if (Test-Path $hiberFile) {
        " (frees ~$('{0:F1} GB' -f ((Get-Item $hiberFile -Force).Length / 1GB)))"
    } else { '' }

    Write-Step "Disable hibernation$size"

    if (-not (Confirm-Step 'Disable hibernation?')) {
        Write-Skip 'Hibernation'
        return
    }

    try {
        $result = powercfg /hibernate off 2>&1
        if ($LASTEXITCODE -ne 0) { throw $result }
        Write-OK 'Hibernation disabled'
    } catch {
        Write-Fail "Failed to disable hibernation: $_"
    }
}

Export-ModuleMember -Function Set-PowerPlan, Set-PowerTimeouts, Disable-Hibernation
