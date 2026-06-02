#Requires -Version 7
# =============================================================
# wintonomy.ps1
# Interactive Windows setup automation with user control.
#
# Usage:
#   pwsh -File .\wintonomy.ps1
#   pwsh -File .\wintonomy.ps1 -Config .\config\example.psd1
# =============================================================

[CmdletBinding()]
param(
    [string]$Config    # path to .psd1 config file
)

[Console]::OutputEncoding = [System.Text.Encoding]::UTF8
[Console]::InputEncoding  = [System.Text.Encoding]::UTF8

$ErrorActionPreference = 'Stop'

# ── Module imports ────────────────────────────────────────────

$ModulesDir = Join-Path $PSScriptRoot 'modules'

Import-Module (Join-Path $ModulesDir 'ui\colors.psm1') -Force
Import-Module (Join-Path $ModulesDir 'ui\output.psm1') -Force
Import-Module (Join-Path $ModulesDir 'ui\banners.psm1')   -Force
Import-Module (Join-Path $ModulesDir 'core\logging.psm1') -Force
Import-Module (Join-Path $ModulesDir 'core\confirm.psm1') -Force
Import-Module (Join-Path $ModulesDir 'core\utils.psm1')   -Force

# ── Entry point ───────────────────────────────────────────────

$logFile = Initialize-Log
Write-Banner 'WINTONOMY' "PowerShell $($PSVersionTable.PSVersion)   $env:USERNAME @ $env:COMPUTERNAME"
Write-Log 'Wintonomy started' 'INFO'
