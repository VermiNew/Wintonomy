#Requires -Version 7
# =============================================================
# modules/system/os.psm1
# OS feature configuration — long paths, Explorer settings.
# Depends on: ui/output, ui/banners, core/confirm, core/utils
# =============================================================

# ── Enable-LongPaths ──────────────────────────────────────────
# Enables Win32 long path support (> 260 characters).
# Requires admin. Takes effect immediately — no restart needed.

function Enable-LongPaths {
    Write-Header 'Long path support'

    $regPath = 'HKLM:\SYSTEM\CurrentControlSet\Control\FileSystem'
    $current = (Get-ItemProperty -Path $regPath -Name LongPathsEnabled -ErrorAction SilentlyContinue).LongPathsEnabled

    if (Test-ShouldSkip -Done ($current -eq 1) -Label 'LongPaths') {
        Write-Skip 'Long path support already enabled'
        return
    }

    Write-Step 'Enable Win32 long paths (> 260 characters)'

    if (-not (Confirm-Step 'Enable long path support?')) {
        Write-Skip 'Long path support'
        return
    }

    try {
        Set-ItemProperty -Path $regPath -Name LongPathsEnabled -Value 1 -Type DWord -ErrorAction Stop
        Write-OK 'Long path support enabled'
    } catch {
        Write-Fail "Failed to enable long paths: $($_.Exception.Message)"
    }
}

# ── Set-ExplorerSettings ──────────────────────────────────────
# Configures File Explorer to show file extensions and hidden files.
# Both options default to off in a fresh Windows install.

function Set-ExplorerSettings {
    Write-Header 'Explorer settings'

    $regPath = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer\Advanced'

    # Show file extensions
    $hideExt = (Get-ItemProperty -Path $regPath -Name HideFileExt -ErrorAction SilentlyContinue).HideFileExt
    if (Test-ShouldSkip -Done ($hideExt -eq 0) -Label 'ShowFileExtensions') {
        Write-Skip 'File extensions already visible'
    } else {
        Write-Step 'Show file extensions'
        if (Confirm-Step 'Show file extensions in Explorer?') {
            try {
                Set-ItemProperty -Path $regPath -Name HideFileExt -Value 0 -Type DWord -ErrorAction Stop
                Write-OK 'File extensions visible'
            } catch {
                Write-Fail "Failed to set HideFileExt: $($_.Exception.Message)"
            }
        } else {
            Write-Skip 'File extensions'
        }
    }

    # Show hidden files
    $hidden = (Get-ItemProperty -Path $regPath -Name Hidden -ErrorAction SilentlyContinue).Hidden
    if (Test-ShouldSkip -Done ($hidden -eq 1) -Label 'ShowHiddenFiles') {
        Write-Skip 'Hidden files already visible'
    } else {
        Write-Step 'Show hidden files and folders'
        if (Confirm-Step 'Show hidden files in Explorer?') {
            try {
                Set-ItemProperty -Path $regPath -Name Hidden -Value 1 -Type DWord -ErrorAction Stop
                Write-OK 'Hidden files visible'
            } catch {
                Write-Fail "Failed to set Hidden: $($_.Exception.Message)"
            }
        } else {
            Write-Skip 'Hidden files'
        }
    }

    # Restart Explorer so changes take effect immediately
    Write-Step 'Restarting Explorer to apply changes...'
    try {
        Stop-Process -Name explorer -Force -ErrorAction SilentlyContinue
        Start-Sleep -Milliseconds 800
        Start-Process explorer
        Write-OK 'Explorer restarted'
    } catch {
        Write-Warn "Could not restart Explorer: $($_.Exception.Message)"
    }
}

# ── Disable-SearchIndexing ─────────────────────────────────────────
# Disables Windows Search indexing on the C: drive.
# Recommended for SSDs — reduces unnecessary writes.
# Idempotent.

function Disable-SearchIndexing {
    param([string]$DriveLetter = 'C')

    Write-Header "Search indexing (${DriveLetter}:)"

    try {
        $vol = Get-WmiObject -Class Win32_Volume -Filter "DriveLetter='${DriveLetter}:'" -ErrorAction Stop
    } catch {
        Write-Fail "Volume ${DriveLetter}: not found"
        return
    }

    if (Test-ShouldSkip -Done ($vol.IndexingEnabled -eq $false) -Label 'SearchIndexing') {
        Write-Skip "Search indexing already disabled on ${DriveLetter}:"
        return
    }

    Write-Step "Disable indexing on ${DriveLetter}: (reduces SSD writes)"

    if (-not (Confirm-Step "Disable search indexing on ${DriveLetter}:?")) {
        Write-Skip 'Search indexing'
        return
    }

    try {
        $vol.IndexingEnabled = $false
        $vol.Put() | Out-Null
        Write-OK "Search indexing disabled on ${DriveLetter}:"
    } catch {
        Write-Fail "Failed to disable indexing: $($_.Exception.Message)"
    }
}

Export-ModuleMember -Function Enable-LongPaths, Set-ExplorerSettings, Disable-SearchIndexing
