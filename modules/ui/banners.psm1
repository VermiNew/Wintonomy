#Requires -Version 7
# =============================================================
# modules/ui/banners.psm1
# Banners and section headers with gradient titles.
# Depends on: modules/ui/colors.psm1, modules/ui/output.psm1
# =============================================================

# ── Internal: per-character gradient ─────────────────────────

$script:_E   = [char]0x1B
$script:_new = $PSVersionTable.PSVersion -ge [version]'7.2'

function script:_GradFg {
    param([int]$R, [int]$G, [int]$B)
    if ($script:_new) { return $PSStyle.Foreground.FromRgb($R, $G, $B) }
    return "$script:_E[38;2;${R};${G};${B}m"
}

function script:Write-GradientText {
    param(
        [string]$Text,
        [int]$R1 = 0,  [int]$G1 = 195, [int]$B1 = 210,   # start: teal
        [int]$R2 = 80, [int]$G2 = 155, [int]$B2 = 245,   # end:   blue
        [switch]$Bold
    )
    $C = $global:CLR
    if ($Bold) { [Console]::Write($C.Bold) }
    $n = $Text.Length
    for ($i = 0; $i -lt $n; $i++) {
        $t = if ($n -gt 1) { $i / ($n - 1.0) } else { 0.0 }
        $r = [int]($R1 + ($R2 - $R1) * $t)
        $g = [int]($G1 + ($G2 - $G1) * $t)
        $b = [int]($B1 + ($B2 - $B1) * $t)
        [Console]::Write((script:_GradFg $r $g $b) + $Text[$i])
    }
    [Console]::Write($C.R)
    [Console]::Out.Flush()
}

# ── Write-Banner ──────────────────────────────────────────────
# Main banner — double-line box, gradient title, optional subtitle.
#
#   ╔══════════════════════════════╗
#   ║          WINTONOMY           ║
#   ║  subtitle text here          ║
#   ╚══════════════════════════════╝

function Write-Banner {
    param(
        [Parameter(Mandatory)][string]$Title,
        [string]$Subtitle = ''
    )
    $C   = $global:CLR
    $w   = (Get-ConsoleWidth) - 2
    $bar = '═' * $w

    Write-Host ""
    Write-Host "$($C.Teal)╔${bar}╗$($C.R)"

    $pad  = [Math]::Max(0, [int](($w - $Title.Length) / 2))
    $rpad = [Math]::Max(0, $w - $pad - $Title.Length)
    [Console]::Write("$($C.Teal)║$($C.R)" + (' ' * $pad))
    script:Write-GradientText -Text $Title -Bold
    Write-Host ((' ' * $rpad) + "$($C.Teal)║$($C.R)")

    if ($Subtitle) {
        $sub = "  $Subtitle"
        if ($sub.Length -gt $w) { $sub = $sub.Substring(0, $w - 3) + '...' }
        Write-Host "$($C.Teal)║$($C.R)$($C.DimGray)$($sub.PadRight($w))$($C.R)$($C.Teal)║$($C.R)"
    }

    Write-Host "$($C.Teal)╚${bar}╝$($C.R)"
    Write-Host ""
    if (Get-Command Write-Log -ErrorAction SilentlyContinue) { Write-Log "===== $Title =====" 'INFO' }
}

# ── Write-Header ──────────────────────────────────────────────
# Section header — rounded box, gradient title.
#
#   ╭──────────────────────────╮
#   │  Section title           │
#   ╰──────────────────────────╯

function Write-Header {
    param([Parameter(Mandatory)][string]$Title)
    $C   = $global:CLR
    $w   = (Get-ConsoleWidth) - 4
    $bar = '─' * $w

    Write-Host ""
    Write-Host "  $($C.TealD)╭${bar}╮$($C.R)"
    [Console]::Write("  $($C.TealD)│$($C.R)  ")
    script:Write-GradientText -Text $Title -Bold
    Write-Host (' ' * [Math]::Max(0, $w - 2 - $Title.Length) + "  $($C.TealD)│$($C.R)")
    Write-Host "  $($C.TealD)╰${bar}╯$($C.R)"
    Write-Host ""
    if (Get-Command Write-Log -ErrorAction SilentlyContinue) { Write-Log "=== $Title ===" 'INFO' }
}

Export-ModuleMember -Function Write-Banner, Write-Header
