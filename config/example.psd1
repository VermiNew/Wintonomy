# =============================================================
# config/example.psd1
# Example Wintonomy configuration — edit and save as:
#   config/your-name.local.psd1  (gitignored, stays private)
#
# Usage:
#   pwsh -File .\wintonomy.ps1 -Config .\config\example.psd1
# =============================================================

@{
    ProfileName = 'Example workstation'

    # ── System ────────────────────────────────────────────────
    # Basic machine identity and drive labeling.

    System = @{
        ComputerName = 'MY-PC'        # new hostname (requires restart)
        DriveLabel   = 'Win SYS'      # label for the C: partition
        PowerPlan    = 'Ultimate Performance'  # Ultimate Performance / High Performance / Balanced
        PowerTimeouts = @{
            DiskMinutes  = 15   # turn off disk after N minutes (0 = never)
            SleepMinutes = 0    # sleep after N minutes (0 = never)
        }
        Dns          = 'Cloudflare'          # Cloudflare / Google / Quad9
    }

    # ── Features ──────────────────────────────────────────────
    # Toggle individual setup steps on/off.
    # Set to $false to skip a step entirely.

    Features = @{
        SetComputerName  = $true
        SetDriveLabel    = $true
        EnableLongPaths       = $true
        SetExplorerSettings   = $true
        DisableSearchIndexing = $true
        SetPowerPlan      = $true
        SetPowerTimeouts   = $true
        DisableHibernation = $false
        SetPagefile        = $false
        ConfigureDns      = $false
        DisableTelemetry       = $false
        DisableAdvertisingId   = $false
        DisableActivityHistory = $false
        DisableCopilot         = $false
        DisableRecall          = $false
        DisableGameDvr         = $false
        SetWindowsUpdatePolicy = $false
        RemoveBloatware        = $false
    }

    # ── Apps ──────────────────────────────────────────────────
    # Groups of apps to install via winget.
    # Each key is a group label, each value is a list of winget IDs.

    Apps = @{
        Browsers = @(
            'Mozilla.Firefox'
        )
        Tools = @(
            'Microsoft.PowerToys'
            '7zip.7zip'
        )
        Dev = @(
            'Git.Git'
            'Microsoft.VisualStudioCode'
        )
    }

    # ── Dev ───────────────────────────────────────────────────
    # Developer environment configuration.

    Dev = @{
        Git = @{
            UserName  = 'Your Name'
            UserEmail = 'you@example.com'
            DefaultBranch = 'main'
        }
        Npm = @{
            Globals = @()             # e.g. @('typescript', 'pnpm')
        }
        Pip = @{
            Globals = @()             # e.g. @('ruff', 'mypy')
        }
    }
}
