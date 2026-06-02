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
#
# -Interactive  shows the installer UI instead of silent mode
# -Force        reinstalls even if already present (winget --force)
#               use when an install is broken/corrupted

function Install-Package {
    param(
        [Parameter(Mandatory)][string]$Id,
        [string]$Name        = $Id,    # display name (falls back to ID)
        [switch]$Interactive,          # show installer UI
        [switch]$Force                 # force reinstall (winget --force)
    )

    $forceActive = $Force -or $global:WINTONOMY_FORCE

    # Idempotency — skip if already installed (unless forcing)
    if (-not $forceActive) {
        if (Test-PackageInstalled -Id $Id) {
            Write-Skip "$Name"
            return $true
        }
    }

    if ($forceActive) {
        $C = $global:CLR
        Write-Host "  $($C.Force)►$($C.R)  $($C.ForceD)$Name$($C.R)  $($C.Force)— FORCE: reinstalling$($C.R)"
        Write-Log "Force reinstall: $Name [$Id]" 'WARN'
    } else {
        Write-Step "$Name  [$Id]"
    }

    $argList = @(
        'install'
        '--id',   $Id
        '--exact'
        '--accept-source-agreements'
        '--accept-package-agreements'
    )

    if ($Interactive) {
        $argList += '--interactive'
    } else {
        $argList += '--silent'
    }

    if ($forceActive) {
        $argList += '--force'
    }

    # Interactive mode — let the installer window through, no redirection
    if ($Interactive) {
        $proc = Start-Process winget -ArgumentList $argList -NoNewWindow -PassThru -Wait
        $exitCode = $proc.ExitCode
    } else {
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
        } finally {
            Remove-Item $tmpOut, $tmpErr -Force -ErrorAction SilentlyContinue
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
}

Export-ModuleMember -Function Test-PackageInstalled, Install-Package
