#Requires -Version 7
# =============================================================
# modules/system/privacy.psm1
# Privacy configuration — telemetry, advertising ID, activity history.
# Depends on: ui/output, ui/banners, core/confirm, core/utils
# =============================================================

# ── Disable-Telemetry ─────────────────────────────────────────
# Sets telemetry to minimum level and disables the DiagTrack service.
# Level 0 (Security) requires Enterprise — on Pro/Home minimum is 1 (Basic).
# Idempotent.

function Disable-Telemetry {
    Write-Header 'Telemetry'

    $regPath = 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\DataCollection'
    $svcName = 'DiagTrack'

    $current = (Get-ItemProperty -Path $regPath -Name AllowTelemetry -ErrorAction SilentlyContinue).AllowTelemetry
    $svc     = Get-Service -Name $svcName -ErrorAction SilentlyContinue
    $svcOff  = $svc -and $svc.StartType -eq 'Disabled'

    if (Test-ShouldSkip -Done ($current -le 1 -and $svcOff) -Label 'Telemetry') {
        Write-Skip 'Telemetry already minimized'
        return
    }

    Write-Step 'Set telemetry to minimum (Basic) and disable DiagTrack service'

    if (-not (Confirm-Step 'Minimize telemetry?')) {
        Write-Skip 'Telemetry'
        return
    }

    $errors = 0

    # Telemetry level — 1 = Basic (minimum on Pro/Home)
    try {
        if (-not (Test-Path $regPath)) { New-Item -Path $regPath -Force | Out-Null }
        Set-ItemProperty -Path $regPath -Name AllowTelemetry -Value 1 -Type DWord -ErrorAction Stop
        Write-OK 'Telemetry level set to Basic (1)'
    } catch {
        Write-Fail "Failed to set telemetry level: $($_.Exception.Message)"
        $errors++
    }

    # DiagTrack service — Connected User Experiences and Telemetry
    if ($svc) {
        try {
            Stop-Service  -Name $svcName -Force -ErrorAction SilentlyContinue
            Set-Service   -Name $svcName -StartupType Disabled -ErrorAction Stop
            Write-OK 'DiagTrack service disabled'
        } catch {
            Write-Fail "Failed to disable DiagTrack: $($_.Exception.Message)"
            $errors++
        }
    }

    if ($errors -eq 0) { Write-Log 'Telemetry minimized' 'OK' }
}

# ── Disable-AdvertisingId ─────────────────────────────────────
# Turns off the advertising ID used for targeted ads in apps.
# Idempotent.

function Disable-AdvertisingId {
    Write-Header 'Advertising ID'

    $regPath = 'HKCU:\SOFTWARE\Microsoft\Windows\CurrentVersion\AdvertisingInfo'
    $current = (Get-ItemProperty -Path $regPath -Name Enabled -ErrorAction SilentlyContinue).Enabled

    if (Test-ShouldSkip -Done ($current -eq 0) -Label 'AdvertisingId') {
        Write-Skip 'Advertising ID already disabled'
        return
    }

    Write-Step 'Disable advertising ID for personalized ads in apps'

    if (-not (Confirm-Step 'Disable advertising ID?')) {
        Write-Skip 'Advertising ID'
        return
    }

    try {
        if (-not (Test-Path $regPath)) { New-Item -Path $regPath -Force | Out-Null }
        Set-ItemProperty -Path $regPath -Name Enabled -Value 0 -Type DWord -ErrorAction Stop
        Write-OK 'Advertising ID disabled'
    } catch {
        Write-Fail "Failed to disable advertising ID: $($_.Exception.Message)"
    }
}

# ── Disable-ActivityHistory ───────────────────────────────────
# Turns off Windows Timeline / activity history (local + cloud sync).
# Idempotent.

function Disable-ActivityHistory {
    Write-Header 'Activity history'

    $regPath = 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\System'
    $current = (Get-ItemProperty -Path $regPath -Name EnableActivityFeed -ErrorAction SilentlyContinue).EnableActivityFeed

    if (Test-ShouldSkip -Done ($current -eq 0) -Label 'ActivityHistory') {
        Write-Skip 'Activity history already disabled'
        return
    }

    Write-Step 'Disable Windows Timeline and activity history sync'

    if (-not (Confirm-Step 'Disable activity history?')) {
        Write-Skip 'Activity history'
        return
    }

    try {
        if (-not (Test-Path $regPath)) { New-Item -Path $regPath -Force | Out-Null }
        $props = @{
            EnableActivityFeed    = 0
            PublishUserActivities = 0
            UploadUserActivities  = 0
        }
        foreach ($prop in $props.GetEnumerator()) {
            Set-ItemProperty -Path $regPath -Name $prop.Key -Value $prop.Value -Type DWord -ErrorAction Stop
        }
        Write-OK 'Activity history disabled'
    } catch {
        Write-Fail "Failed to disable activity history: $($_.Exception.Message)"
    }
}

# ── Disable-Copilot ──────────────────────────────────────────────
# Turns off Windows Copilot via policy registry key.
# Idempotent.

function Disable-Copilot {
    Write-Header 'Windows Copilot'

    $regPath = 'HKCU:\Software\Policies\Microsoft\Windows\WindowsCopilot'
    $current = (Get-ItemProperty -Path $regPath -Name TurnOffWindowsCopilot -ErrorAction SilentlyContinue).TurnOffWindowsCopilot

    if (Test-ShouldSkip -Done ($current -eq 1) -Label 'Copilot') {
        Write-Skip 'Copilot already disabled'
        return
    }

    Write-Step 'Disable Windows Copilot'

    if (-not (Confirm-Step 'Disable Windows Copilot?')) {
        Write-Skip 'Copilot'
        return
    }

    try {
        if (-not (Test-Path $regPath)) { New-Item -Path $regPath -Force | Out-Null }
        Set-ItemProperty -Path $regPath -Name TurnOffWindowsCopilot -Value 1 -Type DWord -ErrorAction Stop
        Write-OK 'Windows Copilot disabled'
    } catch {
        Write-Fail "Failed to disable Copilot: $($_.Exception.Message)"
    }
}

# ── Disable-Recall ────────────────────────────────────────────────
# Disables the AI Recall feature (screenshots everything you do).
# Uses DISM — may not be available on all editions.
# Idempotent.

function Disable-Recall {
    Write-Header 'Windows Recall'

    Write-Step 'Check Recall feature status'

    # Check if Recall feature exists on this system
    $featureInfo = dism /Online /Get-FeatureInfo /FeatureName:Recall 2>&1
    if ($LASTEXITCODE -ne 0 -or ($featureInfo -match 'not found|Feature name Recall is unknown')) {
        Write-Skip 'Recall feature not present on this edition'
        return
    }

    $enabled = $featureInfo -match 'State\s*:\s*Enabled'
    if (Test-ShouldSkip -Done (-not $enabled) -Label 'Recall') {
        Write-Skip 'Recall already disabled'
        return
    }

    if (-not (Confirm-Step 'Disable Windows Recall (AI screenshot feature)?')) {
        Write-Skip 'Recall'
        return
    }

    try {
        $result = dism /Online /Disable-Feature /FeatureName:Recall /NoRestart 2>&1
        if ($LASTEXITCODE -eq 0 -or $LASTEXITCODE -eq 3010) {
            Write-OK 'Recall disabled'
            if ($LASTEXITCODE -eq 3010) { Write-Warn 'Restart required to complete Recall removal' }
        } else {
            throw ($result | Select-String 'Error' | Select-Object -First 1)
        }
    } catch {
        Write-Fail "Failed to disable Recall: $($_.Exception.Message)"
    }
}

# ── Disable-GameDvr ──────────────────────────────────────────────
# Disables Xbox Game DVR background recording and Game Bar capture.
# Idempotent.

function Disable-GameDvr {
    Write-Header 'Game DVR'

    $userPath   = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\GameDVR'
    $policyPath = 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\GameDVR'

    $userVal   = (Get-ItemProperty -Path $userPath   -Name AppCaptureEnabled -ErrorAction SilentlyContinue).AppCaptureEnabled
    $policyVal = (Get-ItemProperty -Path $policyPath -Name AllowGameDVR      -ErrorAction SilentlyContinue).AllowGameDVR

    if (Test-ShouldSkip -Done ($userVal -eq 0 -and $policyVal -eq 0) -Label 'GameDvr') {
        Write-Skip 'Game DVR already disabled'
        return
    }

    Write-Step 'Disable Xbox Game DVR and background recording'

    if (-not (Confirm-Step 'Disable Game DVR?')) {
        Write-Skip 'Game DVR'
        return
    }

    try {
        # User preference
        if (-not (Test-Path $userPath)) { New-Item -Path $userPath -Force | Out-Null }
        Set-ItemProperty -Path $userPath -Name AppCaptureEnabled -Value 0 -Type DWord -ErrorAction Stop

        # Policy (machine-wide)
        if (-not (Test-Path $policyPath)) { New-Item -Path $policyPath -Force | Out-Null }
        Set-ItemProperty -Path $policyPath -Name AllowGameDVR -Value 0 -Type DWord -ErrorAction Stop

        Write-OK 'Game DVR disabled'
    } catch {
        Write-Fail "Failed to disable Game DVR: $($_.Exception.Message)"
    }
}

Export-ModuleMember -Function Disable-Telemetry, Disable-AdvertisingId, Disable-ActivityHistory,
                              Disable-Copilot, Disable-Recall, Disable-GameDvr
