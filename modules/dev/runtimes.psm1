#Requires -Version 7
# =============================================================
# modules/dev/runtimes.psm1
# Runtime environment configuration — npm and pip globals.
# Depends on: ui/output, ui/banners, core/confirm, core/utils
# =============================================================

# ── Install-NpmGlobals ────────────────────────────────────────
# Updates npm itself and installs global packages from config.
# Sets script-shell to pwsh for npm scripts on Windows.
# Idempotent — skips packages already installed globally.

function Install-NpmGlobals {
    param([string[]]$Packages = @())

    Write-Header 'npm globals'

    # Refresh PATH — Node.js may have just been installed by winget
    Update-EnvPath

    if (-not (Test-CommandExists 'npm')) {
        Write-Fail 'npm not found — install Node.js in the Apps step'
        return
    }

    $nodeVer = (node --version 2>$null)
    $npmVer  = (npm  --version 2>$null)
    Write-Step "Node.js $nodeVer   npm $npmVer"

    # Set script-shell to pwsh
    $currentShell = (npm config get script-shell 2>$null)
    if ($currentShell -notmatch 'pwsh') {
        npm config set script-shell pwsh 2>$null
        Write-OK 'npm script-shell set to pwsh'
    } else {
        Write-Skip 'npm script-shell already pwsh'
    }

    # Update npm itself
    Write-Step 'Updating npm to latest...'
    npm install -g npm@latest --silent 2>$null
    if ($LASTEXITCODE -eq 0) {
        Write-OK "npm updated to $(npm --version 2>$null)"
    } else {
        Write-Warn 'npm self-update failed (non-critical)'
    }

    if (-not $Packages -or $Packages.Count -eq 0) {
        Write-Step 'No global npm packages defined in config'
        return
    }

    # Get currently installed globals for idempotency check
    $installed = (npm list -g --depth=0 --json 2>$null | ConvertFrom-Json -ErrorAction SilentlyContinue).dependencies.PSObject.Properties.Name

    foreach ($pkg in $Packages) {
        if ($installed -contains $pkg) {
            Write-Skip "$pkg — already installed globally"
            continue
        }
        Write-Step "Installing $pkg globally..."
        npm install -g $pkg --silent 2>$null
        if ($LASTEXITCODE -eq 0) {
            Write-OK "$pkg installed"
        } else {
            Write-Fail "$pkg — npm install failed (exit $LASTEXITCODE)"
        }
    }
}

# ── Install-PipGlobals ────────────────────────────────────────
# Upgrades pip itself and installs global packages from config.
# Idempotent — skips packages already installed.

function Install-PipGlobals {
    param([string[]]$Packages = @())

    Write-Header 'pip globals'

    Update-EnvPath

    if (-not (Test-CommandExists 'python')) {
        Write-Fail 'python not found — install Python in the Apps step'
        return
    }

    $pyVer  = (python --version 2>$null)
    $pipVer = (pip    --version 2>$null)
    Write-Step "$pyVer   $pipVer"

    # Upgrade pip itself
    Write-Step 'Upgrading pip...'
    python -m pip install --upgrade pip --quiet 2>$null
    if ($LASTEXITCODE -eq 0) {
        Write-OK "pip upgraded"
    } else {
        Write-Warn 'pip self-upgrade failed (non-critical)'
    }

    if (-not $Packages -or $Packages.Count -eq 0) {
        Write-Step 'No global pip packages defined in config'
        return
    }

    # Get installed packages for idempotency check
    $installed = (pip list --format=columns 2>$null) -replace '\s+.*$' | Select-Object -Skip 2

    foreach ($pkg in $Packages) {
        $pkgName = ($pkg -split '[>=<!]')[0].Trim()
        if ($installed -contains $pkgName) {
            Write-Skip "$pkg — already installed"
            continue
        }
        Write-Step "Installing $pkg..."
        pip install $pkg --quiet 2>$null
        if ($LASTEXITCODE -eq 0) {
            Write-OK "$pkg installed"
        } else {
            Write-Fail "$pkg — pip install failed (exit $LASTEXITCODE)"
        }
    }
}

Export-ModuleMember -Function Install-NpmGlobals, Install-PipGlobals
