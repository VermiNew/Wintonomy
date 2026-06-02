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
    # Each entry is either a plain winget ID (string) or a hashtable
    # with options: Id, Name, Interactive, Force.
    #
    #   'Mozilla.Firefox'                         # simple — silent install
    #   @{ Id = 'Git.Git'; Interactive = $true }  # show installer UI
    #   @{ Id = 'App.Id';  Force = $true }        # reinstall if broken

    Apps = @{
        Browsers = @(
            'Mozilla.Firefox'
        )
        Tools = @(
            'Microsoft.PowerToys'
            '7zip.7zip'
        )
        Dev = @(
            @{ Id = 'Git.Git';                        Interactive = $true }
            @{ Id = 'Microsoft.VisualStudioCode';      Interactive = $true }
        )
    }

    # ── Dev ───────────────────────────────────────────────────
    # Developer environment configuration.

    Dev = @{
        Git = @{
            UserName      = 'Your Name'
            UserEmail     = 'you@example.com'
            DefaultBranch = 'main'
            Editor        = 'code --wait'   # optional, defaults to 'code --wait'
        }
        GitHub = $false   # set to $true to run 'gh auth login'
        Npm = @{
            Globals = @()   # e.g. @('typescript', 'pnpm', '@ampcode/cli')
        }
        Pip = @{
            Globals = @()   # e.g. @('ruff', 'mypy', 'httpie')
        }
    }
}
