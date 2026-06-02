#Requires -Version 7
# =============================================================
# modules/system/network.psm1
# Network configuration — DNS servers, DoH, cache flush.
# Depends on: ui/output, ui/banners, core/confirm, core/utils
# =============================================================

# DNS presets — IPv4, IPv6, and DoH template for each provider
$script:DnsPresets = @{
    Cloudflare = @{
        IPv4     = @('1.1.1.1', '1.0.0.1')
        IPv6     = @('2606:4700:4700::1111', '2606:4700:4700::1001')
        DoHTempl = 'https://cloudflare-dns.com/dns-query'
    }
    Google     = @{
        IPv4     = @('8.8.8.8', '8.8.4.4')
        IPv6     = @('2001:4860:4860::8888', '2001:4860:4860::8844')
        DoHTempl = 'https://dns.google/dns-query'
    }
    Quad9      = @{
        IPv4     = @('9.9.9.9', '149.112.112.112')
        IPv6     = @('2620:fe::fe', '2620:fe::9')
        DoHTempl = 'https://dns.quad9.net/dns-query'
    }
}

# ── Set-DnsServers ────────────────────────────────────────────
# Sets IPv4 + IPv6 DNS on all active physical adapters,
# enables DoH in automatic template mode, and flushes the cache.
# Idempotent — skips adapters already configured correctly.

function Set-DnsServers {
    param(
        [Parameter(Mandatory)][string]$Preset   # Cloudflare / Google / Quad9
    )

    Write-Header 'DNS servers'

    if (-not $script:DnsPresets.ContainsKey($Preset)) {
        Write-Fail "Unknown DNS preset '$Preset'. Use: $($script:DnsPresets.Keys -join ', ')"
        return
    }

    $p    = $script:DnsPresets[$Preset]
    $ipv4 = $p.IPv4
    $ipv6 = $p.IPv6
    $doh  = $p.DoHTempl

    Write-Step "Provider: $Preset   IPv4: $($ipv4 -join ', ')   DoH: automatic"

    # Active physical adapters only
    $adapters = Get-NetAdapter | Where-Object {
        $_.Status -eq 'Up' -and
        $_.InterfaceDescription -notmatch 'Loopback|Virtual|Hyper-V|Bluetooth|TAP'
    }

    if (-not $adapters) {
        Write-Warn 'No active network adapters found'
        return
    }

    foreach ($adapter in $adapters) {
        $idx = $adapter.InterfaceIndex

        # ── IPv4 ───────────────────────────────────────────────
        $curIPv4 = (Get-DnsClientServerAddress -InterfaceIndex $idx -AddressFamily IPv4 -ErrorAction SilentlyContinue).ServerAddresses
        if (Test-ShouldSkip -Done (($curIPv4 -join ',') -eq ($ipv4 -join ',')) -Label "DNS-IPv4/$($adapter.Name)") {
            Write-Skip "$($adapter.Name) — IPv4 DNS already set"
        } else {
            Write-Step "$($adapter.Name): IPv4 $($curIPv4 -join ', ')  →  $($ipv4 -join ', ')"
            if (Confirm-Step "Set IPv4 DNS on '$($adapter.Name)'?") {
                try {
                    Set-DnsClientServerAddress -InterfaceIndex $idx -ServerAddresses $ipv4 -ErrorAction Stop
                    Write-OK "$($adapter.Name) — IPv4 DNS set"
                } catch {
                    Write-Fail "$($adapter.Name) — IPv4 failed: $($_.Exception.Message)"
                }
            } else { Write-Skip "$($adapter.Name) — IPv4 DNS" }
        }

        # ── IPv6 ───────────────────────────────────────────────
        $curIPv6 = (Get-DnsClientServerAddress -InterfaceIndex $idx -AddressFamily IPv6 -ErrorAction SilentlyContinue).ServerAddresses
        if (Test-ShouldSkip -Done (($curIPv6 -join ',') -eq ($ipv6 -join ',')) -Label "DNS-IPv6/$($adapter.Name)") {
            Write-Skip "$($adapter.Name) — IPv6 DNS already set"
        } else {
            try {
                Set-DnsClientServerAddress -InterfaceIndex $idx -ServerAddresses $ipv6 -ErrorAction Stop
                Write-OK "$($adapter.Name) — IPv6 DNS set ($($ipv6 -join ', '))"
            } catch {
                Write-Warn "$($adapter.Name) — IPv6 DNS failed (non-critical): $($_.Exception.Message)"
            }
        }
    }

    # ── DoH — automatic template mode (Windows 11 21H2+ only) ──
    $build = [System.Environment]::OSVersion.Version.Build
    if ($build -lt 22000) {
        Write-Warn 'DoH via netsh requires Windows 11 (build 22000+) — skipping'
    } else {
        Write-Step "Enabling DoH (automatic template) for $Preset servers..."
        $dohErrors = 0
        foreach ($ip in ($ipv4 + $ipv6)) {
            $result = netsh dns add encryption server=$ip dohtemplate=$doh autoupgrade=yes udpfallback=no 2>&1
            if ($LASTEXITCODE -ne 0) {
                Write-Warn "DoH config failed for ${ip}: $result"
                $dohErrors++
            }
        }
        if ($dohErrors -eq 0) { Write-OK 'DoH enabled — automatic template (no plaintext fallback)' }
    }

    # ── Flush DNS cache ────────────────────────────────────────
    Clear-DnsClientCache -ErrorAction SilentlyContinue
    Write-OK 'DNS cache flushed'
}

Export-ModuleMember -Function Set-DnsServers
