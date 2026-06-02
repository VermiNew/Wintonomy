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

Export-ModuleMember -Function Disable-Telemetry, Disable-AdvertisingId, Disable-ActivityHistory
