#Requires -Version 7
# =============================================================
# modules/core/utils.psm1
# General-purpose utilities — environment checks, formatting,
# PATH refresh, and idempotency helper.
# No dependencies.
# =============================================================

# ── Environment checks ────────────────────────────────────────

function Test-IsAdmin {
    $id = [System.Security.Principal.WindowsIdentity]::GetCurrent()
    return (New-Object System.Security.Principal.WindowsPrincipal($id)).IsInRole(
        [System.Security.Principal.WindowsBuiltInRole]::Administrator)
}

function Test-IsPwsh7 {
    return $PSVersionTable.PSVersion.Major -ge 7
}

function Test-CommandExists {
    param([Parameter(Mandatory)][string]$Name)
    return $null -ne (Get-Command $Name -ErrorAction SilentlyContinue)
}

# ── Formatting ────────────────────────────────────────────────

function Format-Bytes {
    param([Parameter(Mandatory)][long]$Bytes)
    if ($Bytes -ge 1GB) { return '{0:F2} GB' -f ($Bytes / 1GB) }
    if ($Bytes -ge 1MB) { return '{0:F1} MB' -f ($Bytes / 1MB) }
    if ($Bytes -ge 1KB) { return '{0} KB'    -f [Math]::Round($Bytes / 1KB) }
    return "$Bytes B"
}

# ── PATH refresh ──────────────────────────────────────────────
# Re-reads Machine + User PATH from registry into current session.
# Useful after installing apps that modify PATH without restarting.

function Update-EnvPath {
    $machine = [System.Environment]::GetEnvironmentVariable('PATH', 'Machine')
    $user    = [System.Environment]::GetEnvironmentVariable('PATH', 'User')
    $raw     = (@($machine, $user) | Where-Object { $_ } | ForEach-Object { $_.TrimEnd(';') }) -join ';'

    # deduplicate while preserving order
    $seen    = [System.Collections.Generic.HashSet[string]]::new([System.StringComparer]::OrdinalIgnoreCase)
    $env:PATH = ($raw -split ';' | Where-Object { $_ } | Where-Object { $seen.Add($_) }) -join ';'

    if (Test-CommandExists 'Write-Log') { Write-Log 'PATH refreshed from registry' 'INFO' }
}

# ── Idempotency helper ────────────────────────────────────────
# Returns $true when a step should be skipped (already done).
# Respects $global:WINTONOMY_FORCE — force mode bypasses the check.
#
# Usage:
#   if (Test-ShouldSkip -Done (Test-Path 'C:\Tools') -Label 'Tools folder') { return }

function Test-ShouldSkip {
    param(
        [Parameter(Mandatory)][bool]  $Done,
        [string]                      $Label = ''
    )
    if ($Done -and $global:WINTONOMY_FORCE) {
        if ($Label) { Write-Log "Force: skipping already-done check for '$Label'" 'WARN' }
        return $false   # force mode — do not skip
    }
    return $Done
}

Export-ModuleMember -Function Test-IsAdmin, Test-IsPwsh7, Test-CommandExists,
                              Format-Bytes, Update-EnvPath, Test-ShouldSkip
