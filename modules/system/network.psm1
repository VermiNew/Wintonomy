#Requires -Version 7
# =============================================================
# modules/system/network.psm1
# Network configuration — DNS servers.
# Depends on: ui/output, ui/banners, core/confirm, core/utils
# =============================================================

# Well-known DNS presets
$script:DnsPresets = @{
    'Cloudflare' = @('1.1.1.1', '1.0.0.1')
    'Google'     = @('8.8.8.8', '8.8.4.4')
    'Quad9'      = @('9.9.9.9', '149.112.112.112')
}

# ── Set-DnsServers ────────────────────────────────────────────
# Sets DNS servers on all active physical network adapters.
# Accepts a preset name (Cloudflare / Google / Quad9) or a
# custom array of IP addresses.
# Idempotent — skips adapters that already have the correct DNS.

function Set-DnsServers {
    param(
        [Parameter(Mandatory)][string]$Preset,   # preset name or first DNS IP
        [string[]]$Addresses                      # custom IPs — used when Preset is not a known name
    )

    Write-Header 'DNS servers'

    # Resolve addresses
    $dns = if ($script:DnsPresets.ContainsKey($Preset)) {
        $script:DnsPresets[$Preset]
    } elseif ($Addresses) {
        $Addresses
    } else {
        Write-Fail "Unknown DNS preset '$Preset'. Use: Cloudflare, Google, Quad9 — or pass -Addresses."
        return
    }

    Write-Step "DNS: $($dns -join ', ')  ($Preset)"

    # Target only active physical adapters (skip loopback, virtual, disconnected)
    $adapters = Get-NetAdapter | Where-Object {
        $_.Status -eq 'Up' -and
        $_.InterfaceDescription -notmatch 'Loopback|Virtual|Hyper-V|Bluetooth|TAP'
    }

    if (-not $adapters) {
        Write-Warn 'No active network adapters found'
        return
    }

    foreach ($adapter in $adapters) {
        $current = (Get-DnsClientServerAddress -InterfaceIndex $adapter.InterfaceIndex -AddressFamily IPv4).ServerAddresses

        if (Test-ShouldSkip -Done (($current -join ',') -eq ($dns -join ',')) -Label "DNS/$($adapter.Name)") {
            Write-Skip "$($adapter.Name) — DNS already set to $($dns -join ', ')"
            continue
        }

        Write-Step "$($adapter.Name): $($current -join ', ')  →  $($dns -join ', ')"

        if (-not (Confirm-Step "Set DNS on '$($adapter.Name)'?")) {
            Write-Skip "DNS on $($adapter.Name)"
            continue
        }

        try {
            Set-DnsClientServerAddress -InterfaceIndex $adapter.InterfaceIndex -ServerAddresses $dns -ErrorAction Stop
            Write-OK "$($adapter.Name) — DNS set to $($dns -join ', ')"
        } catch {
            Write-Fail "$($adapter.Name) — Failed: $($_.Exception.Message)"
        }
    }
}

Export-ModuleMember -Function Set-DnsServers
