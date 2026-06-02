#Requires -Version 7
# =============================================================
# modules/core/confirm.psm1
# User confirmations — Confirm-Step, Pause-Enter.
# Depends on: modules/ui/colors.psm1 ($global:CLR)
#             modules/core/logging.psm1 (Write-Log, optional)
# =============================================================

# ── Confirm-Step ──────────────────────────────────────────────
# Asks the user a yes/no question before a system-changing step.
# Returns $true if the user confirmed (or Force mode is active).
# Default answer is YES — user presses Enter to confirm.
#
# Usage:
#   if (-not (Confirm-Step 'Rename computer to MY-PC?')) { return }
#   if (-not (Confirm-Step 'Delete this file?' -DefaultNo)) { return }

function Confirm-Step {
    param(
        [string]$Question  = 'Proceed?',
        [switch]$DefaultNo                  # flips default answer to No
    )
    $C = $global:CLR

    # Force mode — skip all confirmations automatically
    if ($global:WINTONOMY_FORCE) {
        Write-Host "  $($C.Force)►$($C.R)  $($C.ForceD)$Question$($C.R)  $($C.Force)— FORCE: auto YES$($C.R)"
        if (Get-Command Write-Log -ErrorAction SilentlyContinue) { Write-Log "$Question — Force: auto YES" 'WARN' }
        return $true
    }

    $hint   = if ($DefaultNo) { "$($C.DimGray)[y/N]$($C.R)" } else { "$($C.DimGray)[Y/n]$($C.R)" }
    $answer = Read-Host "  $($C.Blue)?$($C.R)  $Question $hint"

    $confirmed = if ($DefaultNo) { $answer -in 'y', 'Y' } else { $answer -in '', 'Y', 'y' }

    if (Get-Command Write-Log -ErrorAction SilentlyContinue) {
        Write-Log "$Question — $(if ($confirmed) { 'YES' } else { 'NO' })" 'INFO'
    }

    return $confirmed
}

# ── Wait-Enter ───────────────────────────────────────────────
# Waits for the user to press Enter before continuing.

function Wait-Enter {
    param([string]$Message = 'Press Enter to continue...')
    $C = $global:CLR
    Read-Host "  $($C.DimGray)↵  $Message$($C.R)" | Out-Null
}

Export-ModuleMember -Function Confirm-Step, Wait-Enter
