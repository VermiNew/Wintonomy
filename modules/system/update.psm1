#Requires -Version 7
# =============================================================
# modules/system/update.psm1
# Windows Update policy — notify only, no automatic installs.
# Depends on: ui/output, ui/banners, core/confirm, core/utils
# =============================================================

# ── Set-WindowsUpdatePolicy ───────────────────────────────────
# Configures Windows Update to notify about available updates
# without downloading or installing them automatically.
# The user decides when to install.
# Idempotent.

function Set-WindowsUpdatePolicy {
    Write-Header 'Windows Update policy'

    $regPath = 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\WindowsUpdate\AU'

    $current = (Get-ItemProperty -Path $regPath -Name AUOptions -ErrorAction SilentlyContinue).AUOptions

    # AUOptions = 2 means "Notify before download"
    if (Test-ShouldSkip -Done ($current -eq 2) -Label 'WindowsUpdate') {
        Write-Skip 'Windows Update already set to notify-only'
        return
    }

    Write-Step 'Set Windows Update to: notify only (no automatic downloads or installs)'

    if (-not (Confirm-Step 'Configure Windows Update to notify only?')) {
        Write-Skip 'Windows Update policy'
        return
    }

    try {
        if (-not (Test-Path $regPath)) {
            New-Item -Path $regPath -Force | Out-Null
        }

        # NoAutoUpdate = 0  — keep checking for updates (just don't install)
        # AUOptions    = 2  — notify before download
        Set-ItemProperty -Path $regPath -Name NoAutoUpdate -Value 0 -Type DWord -ErrorAction Stop
        Set-ItemProperty -Path $regPath -Name AUOptions    -Value 2 -Type DWord -ErrorAction Stop

        Write-OK 'Windows Update set to notify-only (you decide when to install)'
    } catch {
        Write-Fail "Failed to configure Windows Update: $($_.Exception.Message)"
    }
}

Export-ModuleMember -Function Set-WindowsUpdatePolicy
