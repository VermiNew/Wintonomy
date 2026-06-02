#Requires -Version 7
# =============================================================
# modules/ui/output.psm1
# Console output — status functions and cursor helpers.
# Depends on: modules/ui/colors.psm1 ($global:CLR)
# Logging calls are optional — works without core/logging.psm1.
# =============================================================

Import-Module (Join-Path $PSScriptRoot 'colors.psm1') -Force

# ── Console helpers ───────────────────────────────────────────

function Get-ConsoleWidth {
    try { return [Math]::Max(80, [Console]::WindowWidth) } catch { return 80 }
}

function Hide-Cursor { try { [Console]::CursorVisible = $false } catch {} }
function Show-Cursor { try { [Console]::CursorVisible = $true  } catch {} }

# ── Internal: optional log passthrough ───────────────────────

function script:_Log {
    param([string]$Message, [string]$Level)
    if (Get-Command Write-Log -ErrorAction SilentlyContinue) { Write-Log $Message $Level }
}

# ── Status functions ──────────────────────────────────────────

function Write-OK {
    param([Parameter(Mandatory)][string]$Text)
    $C = $global:CLR
    Write-Host "  $($C.Green)✓$($C.R)  $($C.White)$Text$($C.R)"
    script:_Log $Text 'OK'
}

function Write-Fail {
    param([Parameter(Mandatory)][string]$Text)
    $C = $global:CLR
    Write-Host "  $($C.Red)✗$($C.R)  $($C.Red)$Text$($C.R)"
    script:_Log $Text 'ERROR'
}

function Write-Warn {
    param([Parameter(Mandatory)][string]$Text)
    $C = $global:CLR
    Write-Host "  $($C.Yellow)⚠$($C.R)  $($C.Yellow)$Text$($C.R)"
    script:_Log $Text 'WARN'
}

function Write-Skip {
    param([Parameter(Mandatory)][string]$Text)
    $C = $global:CLR
    Write-Host "  $($C.DimGray)○$($C.R)  $($C.DimGray)$Text — already done$($C.R)"
    script:_Log "$Text — already done" 'SKIP'
}

function Write-Step {
    param([Parameter(Mandatory)][string]$Text)
    $C = $global:CLR
    Write-Host "  $($C.Blue)›$($C.R)  $($C.Silver)$Text$($C.R)"
    script:_Log "STEP: $Text" 'INFO'
}

Export-ModuleMember -Function Get-ConsoleWidth, Hide-Cursor, Show-Cursor,
                              Write-OK, Write-Fail, Write-Warn, Write-Skip, Write-Step
