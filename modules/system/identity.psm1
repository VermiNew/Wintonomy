#Requires -Version 7
# =============================================================
# modules/system/identity.psm1
# Machine identity — computer name and drive label.
# Depends on: ui/colors, ui/output, ui/banners, core/confirm, core/logging
# =============================================================

# ── Set-ComputerName ──────────────────────────────────────────
# Renames the computer. Takes effect after restart.
# Idempotent — skips if the name is already correct.

function Set-ComputerName {
    param([Parameter(Mandatory)][string]$Name)

    Write-Header 'Computer name'

    $current = $env:COMPUTERNAME

    if (Test-ShouldSkip -Done ($current -ieq $Name) -Label 'ComputerName') {
        Write-Skip "Computer name already '$Name'"
        return
    }

    Write-Step "Current name: $current  →  $Name"

    if (-not (Confirm-Step "Rename computer to '$Name'?")) {
        Write-Skip 'Computer name'
        return
    }

    try {
        Rename-Computer -NewName $Name -Force -ErrorAction Stop
        Write-OK "Computer name set to '$Name' (takes effect after restart)"
    } catch {
        Write-Fail "Failed to rename computer: $($_.Exception.Message)"
    }
}

# ── Set-DriveLabel ────────────────────────────────────────────
# Sets the file system label of a drive partition.
# Idempotent — skips if the label is already correct.

function Set-DriveLabel {
    param(
        [string]$Letter = 'C',
        [Parameter(Mandatory)][string]$Label
    )

    Write-Header "Drive ${Letter}: label"

    try {
        $vol = Get-Volume -DriveLetter $Letter -ErrorAction Stop
    } catch {
        Write-Fail "Volume ${Letter}: not found"
        return
    }

    if (Test-ShouldSkip -Done ($vol.FileSystemLabel -eq $Label) -Label 'DriveLabel') {
        Write-Skip "Drive ${Letter}: label already '$Label'"
        return
    }

    Write-Step "Current label: '$($vol.FileSystemLabel)'  →  '$Label'"

    if (-not (Confirm-Step "Set drive ${Letter}: label to '$Label'?")) {
        Write-Skip "Drive ${Letter}: label"
        return
    }

    try {
        Set-Volume -DriveLetter $Letter -NewFileSystemLabel $Label -ErrorAction Stop
        Write-OK "Drive ${Letter}: label set to '$Label'"
    } catch {
        Write-Fail "Failed to set drive label: $($_.Exception.Message)"
    }
}

Export-ModuleMember -Function Set-ComputerName, Set-DriveLabel
