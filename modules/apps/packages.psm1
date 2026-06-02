#Requires -Version 7
# =============================================================
# modules/apps/packages.psm1
# Single-package installation via winget.
# Depends on: ui/output, core/logging, core/utils
# =============================================================

# Winget exit codes
$script:WINGET_ALREADY_INSTALLED = -1978335189   # 0x8A150003
$script:WINGET_NOT_FOUND         = -1978334956   # 0x8A15010C
$script:WINGET_NO_INSTALLER      = -1978335216   # 0x8A150000

# ── Test-PackageInstalled ─────────────────────────────────────
# Returns $true if a package with the given winget ID is already
# installed. Fast idempotency check before calling Install-Package.

function Test-PackageInstalled {
    param([Parameter(Mandatory)][string]$Id)

    $result = winget list --id $Id --exact --accept-source-agreements 2>&1
    return ($LASTEXITCODE -eq 0 -and ($result | Select-String $Id))
}

# ── Install-Package ───────────────────────────────────────────
# Installs a single package via winget.
# Returns $true on success (including already installed).
# Filters out winget's progress bar characters from output.

function Install-Package {
    param(
        [Parameter(Mandatory)][string]$Id,
        [string]$Name = $Id,        # display name (falls back to ID)
        [switch]$Force              # reinstall even if already installed
    )

    # Idempotency — skip if already installed (unless Force)
    if (-not $Force -and -not $global:WINTONOMY_FORCE) {
        if (Test-PackageInstalled -Id $Id) {
            Write-Skip "$Name"
            return $true
        }
    }

    Write-Step "$Name  [$Id]"

    $argList = @(
        'install'
        '--id',        $Id
        '--exact'
        '--silent'
        '--accept-source-agreements'
        '--accept-package-agreements'
    )

    $tmpOut = Join-Path $env:TEMP "wt_out_$([System.IO.Path]::GetRandomFileName()).txt"
    $tmpErr = Join-Path $env:TEMP "wt_err_$([System.IO.Path]::GetRandomFileName()).txt"

    try {
        $proc = Start-Process winget -ArgumentList $argList `
            -RedirectStandardOutput $tmpOut `
            -RedirectStandardError  $tmpErr `
            -NoNewWindow -PassThru -Wait

        $exitCode = $proc.ExitCode

        # Print filtered output (skip progress bar lines)
        if (Test-Path $tmpOut) {
            Get-Content $tmpOut -Encoding UTF8 -ErrorAction SilentlyContinue |
                Where-Object { $_ -match '\S' } |
                Where-Object {
                    $_ -notmatch '^\s*[-\\/|]+\s*$' -and
                    $_ -notmatch '^\s*[▏▎▍▌▋▊▉█░▒▓ ]+\s*$'
                } |
                ForEach-Object {
                    $C = $global:CLR
                    Write-Host "    $($C.DimGray)$_$($C.R)"
                    Write-Log "  winget: $_" 'INFO'
                }
        }

        switch ($exitCode) {
            0 {
                Write-OK "$Name — installed"
                return $true
            }
            $script:WINGET_ALREADY_INSTALLED {
                Write-Skip "$Name — already installed"
                return $true
            }
            $script:WINGET_NOT_FOUND {
                Write-Fail "$Name — package not found in winget (ID: $Id)"
                return $false
            }
            default {
                Write-Fail "$Name — winget exit code $exitCode"
                return $false
            }
        }
    } finally {
        Remove-Item $tmpOut, $tmpErr -Force -ErrorAction SilentlyContinue
    }
}

Export-ModuleMember -Function Test-PackageInstalled, Install-Package
