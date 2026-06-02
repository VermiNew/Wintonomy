#Requires -Version 7
# =============================================================
# modules/ui/colors.psm1
# Color palette — 24-bit TrueColor ANSI escape codes.
# PS 7.2+: uses $PSStyle.Foreground.FromRgb() — auto-strips when output goes to file.
# PS 7.0-7.1: falls back to raw ESC sequences.
# =============================================================

$script:_E   = [char]0x1B
$script:_new = $PSVersionTable.PSVersion -ge [version]'7.2'

if ($script:_new) {
    try { $PSStyle.OutputRendering = [System.Management.Automation.OutputRendering]::Ansi } catch {}
}

function script:_fg {
    param([int]$R, [int]$G, [int]$B)
    if ($script:_new) { return $PSStyle.Foreground.FromRgb($R, $G, $B) }
    return "$script:_E[38;2;${R};${G};${B}m"
}

function script:_bg {
    param([int]$R, [int]$G, [int]$B)
    if ($script:_new) { return $PSStyle.Background.FromRgb($R, $G, $B) }
    return "$script:_E[48;2;${R};${G};${B}m"
}

$global:CLR = [ordered]@{
    R       = "$script:_E[0m"
    Bold    = "$script:_E[1m"
    Dim     = "$script:_E[2m"
    NoBold  = "$script:_E[22m"

    Teal    = (script:_fg   0 195 210)
    TealD   = (script:_fg   0 130 145)
    Blue    = (script:_fg  80 155 245)
    BlueD   = (script:_fg  45 100 205)

    Green   = (script:_fg  80 225 110)
    GreenD  = (script:_fg  30 165  55)
    Yellow  = (script:_fg 255 210   0)
    Orange  = (script:_fg 255 155   0)
    Red     = (script:_fg 255  85  85)
    RedD    = (script:_fg 195  40  40)

    White   = (script:_fg 238 240 248)
    Silver  = (script:_fg 185 188 200)
    Gray    = (script:_fg 135 140 158)
    DimGray = (script:_fg  72  76  92)

    Magenta = (script:_fg 215  75 210)
    Purple  = (script:_fg 155 100 255)

    Force   = (script:_fg 255 190   0)
    ForceD  = (script:_fg 210 120   0)
}

# This module only sets $global:CLR — no public functions.
Export-ModuleMember -Function @()
