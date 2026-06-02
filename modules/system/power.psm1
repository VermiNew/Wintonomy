#Requires -Version 7
# =============================================================
# modules/system/power.psm1
# Power configuration — power plan and hibernation.
# Depends on: ui/output, ui/banners, core/confirm, core/utils
# =============================================================

# Known plan GUIDs (locale-independent)
$script:PowerPlans = @{
    'High Performance' = '8c5e7fda-e8bf-4a96-9a85-a6e23a8c635c'
    'Balanced'         = '381b4222-f694-41f0-9685-ff5bb260df2e'
    'Power Saver'      = 'a1841308-3541-4fab-bc81-f71556f20b4a'
}

# ── Set-PowerPlan ─────────────────────────────────────────────
# Activates the specified power plan by name or GUID.
# Idempotent — skips if the plan is already active.

function Set-PowerPlan {
    param(
        [Parameter(Mandatory)][string]$Plan   # name from $PowerPlans or a raw GUID
    )

    Write-Header 'Power plan'

    # Resolve name → GUID (fall through if already a GUID)
    $guid = if ($script:PowerPlans.ContainsKey($Plan)) { $script:PowerPlans[$Plan] } else { $Plan }

    # Read active plan GUID from powercfg output
    $active = (powercfg /getactivescheme) -replace '.*GUID:\s*(\S+).*', '$1'
    $active = $active.Trim()

    if (Test-ShouldSkip -Done ($active -ieq $guid) -Label 'PowerPlan') {
        Write-Skip "Power plan already set to '$Plan'"
        return
    }

    Write-Step "Activate power plan: $Plan"

    if (-not (Confirm-Step "Set power plan to '$Plan'?")) {
        Write-Skip 'Power plan'
        return
    }

    try {
        $result = powercfg /setactive $guid 2>&1
        if ($LASTEXITCODE -ne 0) { throw $result }
        Write-OK "Power plan set to '$Plan'"
    } catch {
        Write-Fail "Failed to set power plan: $($_.Exception.Message)"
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
        Write-Fail "Failed to disable hibernation: $($_.Exception.Message)"
    }
}

Export-ModuleMember -Function Set-PowerPlan, Disable-Hibernation
