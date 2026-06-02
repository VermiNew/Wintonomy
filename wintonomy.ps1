#Requires -Version 7
# =============================================================
# wintonomy.ps1
# Interactive Windows setup automation with user control.
#
# Usage:
#   pwsh -File .\wintonomy.ps1
#   pwsh -File .\wintonomy.ps1 -Test
# =============================================================

[CmdletBinding()]
param(
    [switch]$Test    # display diagnostics (colors, module state) and exit
)

[Console]::OutputEncoding = [System.Text.Encoding]::UTF8
[Console]::InputEncoding  = [System.Text.Encoding]::UTF8

$ErrorActionPreference = 'Stop'

# ── Module imports ────────────────────────────────────────────

$ModulesDir = Join-Path $PSScriptRoot 'modules'

Import-Module (Join-Path $ModulesDir 'ui\colors.psm1') -Force
Import-Module (Join-Path $ModulesDir 'ui\output.psm1') -Force

# ── Test mode ─────────────────────────────────────────────────

function Show-DiagnosticInfo {
    $C = $global:CLR

    Write-Host ""
    Write-Host "  $($C.Bold)$($C.White)Wintonomy — diagnostic mode$($C.R)"
    Write-Host "  $($C.DimGray)PowerShell $($PSVersionTable.PSVersion)   $env:USERNAME @ $env:COMPUTERNAME$($C.R)"
    Write-Host ""

    Write-Host "  $($C.Bold)$($C.Silver)Color palette:$($C.R)"
    Write-Host ""

    foreach ($name in $C.Keys) {
        # skip formatting-only entries (no visible color)
        if ($name -in 'R', 'Bold', 'Dim', 'NoBold') { continue }
        $pad = $name.PadRight(10)
        Write-Host "    $($C[$name])██$($C.R)  $($C[$name])$pad$($C.R)  $($C.DimGray)$($C[$name] -replace [char]27, 'ESC')$($C.R)"
    }

    Write-Host ""
    Write-Host "  $($C.Green)✓$($C.R)  $($C.Silver)colors.psm1 loaded — $($C.Count) entries$($C.R)"
    Write-Host ""

    # ── Status functions demo ─────────────────────────────
    Write-Host "  $($C.Bold)$($C.Silver)Status functions:$($C.R)"
    Write-Host ""
    Write-OK   'Operation completed successfully'
    Write-Fail 'Something went wrong'
    Write-Warn 'Proceed with caution'
    Write-Skip 'This step'
    Write-Step 'Doing something right now'
    Write-Host ""
}

# ── Entry point ───────────────────────────────────────────────

if ($Test) {
    Show-DiagnosticInfo
    exit 0
}

# (main logic goes here as modules are added)
Write-Host "Wintonomy — work in progress. Run with -Test to verify setup." -ForegroundColor DarkGray
