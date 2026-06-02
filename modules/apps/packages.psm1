#Requires -Version 7
# =============================================================
# modules/apps/packages.psm1
# Single-package installation via winget.
# Depends on: ui/output, ui/colors, core/logging, core/utils
# =============================================================

# Winget exit codes
$script:WINGET_ALREADY_INSTALLED = -1978335189   # 0x8A150003
$script:WINGET_NOT_FOUND         = -1978334956   # 0x8A15010C

# ── Test-PackageInstalled ─────────────────────────────────────
# Returns $true if a package with the given winget ID is already
# installed. Fast idempotency check before calling Install-Package.

function Test-PackageInstalled {
    param([Parameter(Mandatory)][string]$Id)

    $result = winget list --id $Id --exact --accept-source-agreements 2>&1
    return ($LASTEXITCODE -eq 0 -and ($result | Select-String $Id))
}

# ── Internal: byte conversion ─────────────────────────────────

function script:ConvertTo-Bytes {
    param([double]$Value, [string]$Unit)
    switch ($Unit.ToUpper()) {
        'KB' { return $Value * 1KB }
        'MB' { return $Value * 1MB }
        'GB' { return $Value * 1GB }
        'TB' { return $Value * 1TB }
        default { return $Value }
    }
}

# ── Internal: render progress bar line ───────────────────────
# Called on \r-terminated lines (winget download progress).
# Returns $true if the line was recognised as a progress line.

function script:Show-WingetProgress {
    param([string]$Line)

    # Matches: "  ████████  2.19 MB / 4.38 MB"
    if ($Line -notmatch '([\d.]+)\s+([KMGTkmgt]?B)\s*/\s*([\d.]+)\s+([KMGTkmgt]?B)') {
        return $false
    }

    $curVal  = [double]$Matches[1]; $curUnit = $Matches[2]
    $totVal  = [double]$Matches[3]; $totUnit = $Matches[4]

    $curBytes = script:ConvertTo-Bytes $curVal $curUnit
    $totBytes = script:ConvertTo-Bytes $totVal $totUnit
    $pct      = if ($totBytes -gt 0) { [int]($curBytes * 100 / $totBytes) } else { 0 }

    $C      = $global:CLR
    $barW   = 28
    $filled = [int]($pct / 100 * $barW)
    $empty  = $barW - $filled

    $bar  = "$($C.Teal)$('█' * $filled)$($C.DimGray)$('░' * $empty)$($C.R)"
    $info = "$($C.White)${pct}%$($C.R)  $($C.Silver)${curVal} ${curUnit} / ${totVal} ${totUnit}$($C.R)"

    [Console]::Write("`r    [$bar]  $info   ")
    return $true
}

# ── Internal: render informational line ───────────────────────
# Called on \n-terminated lines. Formats key winget messages.

function script:Show-WingetLine {
    param([string]$Line, [bool]$ClearProgress)

    $C   = $global:CLR
    $raw = $Line.Trim()
    if ($raw.Length -eq 0) { return }

    # Clear the progress bar line before printing an info line
    if ($ClearProgress) {
        $w = Get-ConsoleWidth
        [Console]::Write("`r$(' ' * ($w - 2))`r")
    }

    switch -Regex ($raw) {
        '^Found\s+(.+)' {
            Write-Host "    $($C.Silver)Found:$($C.R) $($C.White)$($Matches[1])$($C.R)"
        }
        '^Downloading\s+(https?://\S+)' {
            Write-Host "    $($C.Silver)Downloading from:$($C.R)"
            Write-Host "    $($C.DimGray)$($Matches[1])$($C.R)"
        }
        '^Successfully verified installer hash' {
            Write-Host "    $($C.Green)\u2713$($C.R)  $($C.Silver)Hash verified$($C.R)"
        }
        '^(Extracting archive|Successfully extracted)' {
            Write-Host "    $($C.Blue)›$($C.R)  $($C.Silver)Extracting...$($C.R)"
        }
        '^Starting package install' {
            Write-Host "    $($C.Blue)›$($C.R)  $($C.Silver)Installing...$($C.R)"
        }
        '^Command line alias added:\s*[""''`]?(.+?)[""''`]?\s*$' {
            Write-Host "    $($C.DimGray)Alias: $($Matches[1])$($C.R)"
        }
        '^Successfully installed' {
            # Handled via exit code — skip here
        }
        '^[-\\|/ ]+$' {
            # Skip winget spinner frames (- \ | /)
        }
        '^(This application is licensed|Microsoft is not responsible|No newer package|An applicable upgrade|Initiating)' {
            # Skip uninteresting boilerplate
        }
        default {
            Write-Host "    $($C.DimGray)$raw$($C.R)"
        }
    }
}

# ── Internal: run winget and stream formatted output ──────────

function script:Invoke-WingetWithOutput {
    param([string[]]$ArgList)

    $psi = [System.Diagnostics.ProcessStartInfo]::new('winget')
    $psi.UseShellExecute          = $false
    $psi.RedirectStandardOutput   = $true
    $psi.StandardOutputEncoding   = [System.Text.Encoding]::UTF8
    $psi.CreateNoWindow           = $true
    foreach ($a in $ArgList) { $psi.ArgumentList.Add($a) }

    $proc = [System.Diagnostics.Process]::new()
    $proc.StartInfo = $psi
    $proc.Start() | Out-Null

    $reader          = $proc.StandardOutput
    $buf             = [System.Text.StringBuilder]::new(512)
    $lastWasProgress = $false

    while ($true) {
        $ch = $reader.Read()
        if ($ch -eq -1) { break }

        switch ($ch) {
            13 {  # \r — potential progress update
                $line = $buf.ToString(); $buf.Clear()
                if ($line.Trim().Length -gt 0) {
                    $lastWasProgress = script:Show-WingetProgress $line
                    if (-not $lastWasProgress) {
                        script:Show-WingetLine $line $false
                    }
                }
            }
            10 {  # \n — complete line
                $line = $buf.ToString(); $buf.Clear()
                # Skip empty \n after \r\n sequence
                if (-not ($lastWasProgress -and $line.Trim().Length -eq 0)) {
                    script:Show-WingetLine $line $lastWasProgress
                }
                $lastWasProgress = $false
            }
            default {
                $buf.Append([char]$ch) | Out-Null
            }
        }
    }

    $remaining = $buf.ToString()
    if ($remaining.Trim().Length -gt 0) {
        script:Show-WingetLine $remaining $lastWasProgress
    }

    $proc.WaitForExit()
    return $proc.ExitCode
}

# ── Install-Package ───────────────────────────────────────────
# Installs a single package via winget with formatted output.
# Returns $true on success (including already installed).
#
# -Interactive  shows the installer UI instead of silent mode
# -Force        reinstalls even if already present (winget --force)
#               use when an install is broken/corrupted

function Install-Package {
    param(
        [Parameter(Mandatory)][string]$Id,
        [string]$Name        = $Id,
        [switch]$Interactive,
        [switch]$Force
    )

    $forceActive = $Force -or $global:WINTONOMY_FORCE

    # Idempotency — skip if already installed (unless forcing)
    if (-not $forceActive) {
        if (Test-PackageInstalled -Id $Id) {
            Write-Skip "$Name"
            return $true
        }
    }

    $C = $global:CLR
    if ($forceActive) {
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

    if ($Interactive) { $argList += '--interactive' } else { $argList += '--silent' }
    if ($forceActive) { $argList += '--force' }

    # Interactive mode — let the installer UI through without redirection
    if ($Interactive) {
        $proc     = Start-Process winget -ArgumentList $argList -NoNewWindow -PassThru -Wait
        $exitCode = $proc.ExitCode
    } else {
        $exitCode = script:Invoke-WingetWithOutput $argList
    }

    Write-Host ""

    switch ($exitCode) {
        0                              { Write-OK   "$Name — installed";                           return $true  }
        $script:WINGET_ALREADY_INSTALLED { Write-Skip "$Name — already installed";                  return $true  }
        $script:WINGET_NOT_FOUND       { Write-Fail "$Name — package not found in winget (ID: $Id)"; return $false }
        default                        { Write-Fail "$Name — winget exit code $exitCode";            return $false }
    }
}

Export-ModuleMember -Function Test-PackageInstalled, Install-Package
