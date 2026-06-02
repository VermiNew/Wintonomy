#Requires -Version 7
# =============================================================
# modules/core/logging.psm1
# File logging — Initialize-Log, Write-Log.
# Sets $global:LOG_FILE used by output.psm1 status functions.
# =============================================================

# ── Initialize-Log ────────────────────────────────────────────
# Creates the log directory and file, sets $global:LOG_FILE.
# Returns the full path to the log file.

function Initialize-Log {
    param(
        [string]$Dir  = 'C:\Logs\wintonomy',
        [string]$Name = 'wintonomy'
    )
    if (-not (Test-Path $Dir)) {
        New-Item -ItemType Directory -Path $Dir -Force | Out-Null
    }

    $stamp           = Get-Date -Format 'yyyy-MM-dd_HHmmss'
    $global:LOG_FILE = Join-Path $Dir "$Name-$stamp.log"

    $header = "===== Wintonomy — $(Get-Date -Format 'yyyy-MM-dd HH:mm:ss') | PS $($PSVersionTable.PSVersion) | $env:USERNAME @ $env:COMPUTERNAME ====="
    Add-Content -Path $global:LOG_FILE -Value $header -Encoding UTF8

    return $global:LOG_FILE
}

# ── Write-Log ─────────────────────────────────────────────────
# Appends a timestamped entry to the active log file.
# Silently does nothing if Initialize-Log was not called yet.

function Write-Log {
    param(
        [Parameter(Mandatory)][string]$Message,
        [ValidateSet('INFO', 'OK', 'WARN', 'ERROR', 'SKIP', 'CMD')][string]$Level = 'INFO'
    )
    if (-not $global:LOG_FILE) { return }
    $ts = Get-Date -Format 'yyyy-MM-dd HH:mm:ss'
    try {
        Add-Content -Path $global:LOG_FILE -Value "[$ts] [$Level] $Message" -Encoding UTF8 -ErrorAction SilentlyContinue
    } catch {}
}

Export-ModuleMember -Function Initialize-Log, Write-Log
