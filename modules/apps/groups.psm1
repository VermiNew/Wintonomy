#Requires -Version 7
# =============================================================
# modules/apps/groups.psm1
# App group installation — processes Apps sections from config.
# Depends on: ui/output, ui/banners, apps/packages
# =============================================================

# ── Install-AppGroup ──────────────────────────────────────────
# Installs all packages in a named group.
# Shows progress counter (x / total) and a summary at the end.

function Install-AppGroup {
    param(
        [Parameter(Mandatory)][string]  $GroupName,
        [Parameter(Mandatory)][string[]]$Ids
    )

    Write-Header "Apps — $GroupName"

    if (-not $Ids -or $Ids.Count -eq 0) {
        Write-Warn "$GroupName — no packages defined"
        return
    }

    $total  = $Ids.Count
    $ok     = 0
    $failed = 0
    $C      = $global:CLR

    for ($i = 0; $i -lt $total; $i++) {
        $entry = $Ids[$i]
        $num   = "$($i + 1)/$total"

        Write-Host "  $($C.DimGray)[$num]$($C.R)"

        # Entry can be a plain string or a hashtable with options
        if ($entry -is [string]) {
            $result = Install-Package -Id $entry -Name $entry
        } else {
            $id          = $entry.Id
            $name        = if ($entry.Name)        { $entry.Name }        else { $id }
            $interactive = if ($entry.Interactive)  { $entry.Interactive }  else { $false }
            $force       = if ($entry.Force)        { $entry.Force }        else { $false }

            $result = Install-Package -Id $id -Name $name `
                -Interactive:$interactive `
                -Force:$force
        }

        if ($result) { $ok++ } else { $failed++ }
    }

    # Summary
    Write-Host ""
    if ($failed -eq 0) {
        Write-OK "$GroupName — $ok / $total packages OK"
    } else {
        Write-Warn "$GroupName — $ok OK, $failed failed (out of $total)"
    }
}

# ── Install-AllGroups ─────────────────────────────────────────
# Iterates over all groups in the Apps section of the config
# and installs each one in order.

function Install-AllGroups {
    param(
        [Parameter(Mandatory)][hashtable]$Apps   # $cfg.Apps hashtable
    )

    if (-not $Apps -or $Apps.Count -eq 0) {
        Write-Warn 'No app groups defined in config'
        return
    }

    $totalOk     = 0
    $totalFailed = 0

    foreach ($group in $Apps.GetEnumerator()) {
        $ids = @($group.Value)   # ensure array even for single entry
        Install-AppGroup -GroupName $group.Key -Ids $ids
    }
}

Export-ModuleMember -Function Install-AppGroup, Install-AllGroups
