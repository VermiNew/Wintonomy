#Requires -Version 7
# =============================================================
# modules/dev/vcs.psm1
# Version control configuration — Git global settings, GitHub CLI.
# Depends on: ui/output, ui/banners, core/confirm, core/utils
# =============================================================

# ── Set-GitConfig ─────────────────────────────────────────────
# Sets Git global configuration values from the Dev.Git config section.
# Idempotent — only updates values that differ from desired state.

function Set-GitConfig {
    param(
        [Parameter(Mandatory)][hashtable]$GitConfig
    )

    Write-Header 'Git configuration'

    if (-not (Test-CommandExists 'git')) {
        Write-Fail 'git not found — install it first in the Apps step'
        return
    }

    # Build desired settings — merge config values with sensible defaults
    $settings = [ordered]@{
        'user.name'          = $GitConfig.UserName
        'user.email'         = $GitConfig.UserEmail
        'init.defaultBranch' = if ($GitConfig.DefaultBranch) { $GitConfig.DefaultBranch } else { 'main' }
        'core.editor'        = if ($GitConfig.Editor)        { $GitConfig.Editor }        else { 'code --wait' }
        'core.autocrlf'      = 'true'
        'pull.rebase'        = 'false'
    }

    # Remove entries with no value (e.g. UserName not set in config)
    $settings = $settings.GetEnumerator() |
        Where-Object { $_.Value } |
        ForEach-Object { @{ Key = $_.Key; Value = $_.Value } }

    $changed = 0

    foreach ($entry in $settings) {
        $key     = $entry.Key
        $desired = $entry.Value
        $current = (git config --global --get $key 2>$null)

        if ($current -eq $desired) {
            Write-Skip "${key} = '$desired'"
        } else {
            git config --global $key $desired
            if ($LASTEXITCODE -eq 0) {
                Write-OK "${key} = '$desired'"
                $changed++
            } else {
                Write-Fail "Failed to set ${key}"
            }
        }
    }

    if ($changed -eq 0) {
        Write-Step 'All Git settings already up to date'
    } else {
        Write-Log "Git config updated: $changed value(s) changed" 'OK'
    }
}

# ── Invoke-GhLogin ────────────────────────────────────────────
# Logs into GitHub CLI via browser if not already authenticated.
# This is interactive — opens the browser for OAuth.

function Invoke-GhLogin {
    Write-Header 'GitHub CLI'

    if (-not (Test-CommandExists 'gh')) {
        Write-Fail 'gh not found — install GitHub.cli in the Apps step'
        return
    }

    # Check if already logged in
    gh auth status 2>&1 | Out-Null
    if ($LASTEXITCODE -eq 0) {
        Write-Skip 'Already logged in to GitHub CLI'
        gh auth status 2>&1 | ForEach-Object {
            $C = $global:CLR
            Write-Host "    $($C.DimGray)$_$($C.R)"
        }
        return
    }

    Write-Step 'Login to GitHub CLI (opens browser)'

    if (-not (Confirm-Step 'Log in to GitHub via browser?')) {
        Write-Skip 'GitHub CLI login'
        return
    }

    gh auth login
    if ($LASTEXITCODE -eq 0) {
        Write-OK 'GitHub CLI logged in'
    } else {
        Write-Warn "gh auth login exited with code $LASTEXITCODE"
    }
}

Export-ModuleMember -Function Set-GitConfig, Invoke-GhLogin
