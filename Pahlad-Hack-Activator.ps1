# PAHLAD HACK - animated launcher for Microsoft Activation Scripts
# Run: irm https://raw.githubusercontent.com/yogeshshah842-123/Microsoft-Activation-Scripts-windows-activate/main/Pahlad-Hack-Activator.ps1 | iex
# Test flags (env vars): PAHLAD_FAST=1, PAHLAD_SKIP_MAS=1, PAHLAD_SKIP_ANIMATION=1, PAHLAD_NO_SOUND=1, PAHLAD_MAS_URL=...

$ErrorActionPreference = 'SilentlyContinue'

$fast     = $env:PAHLAD_FAST -eq '1'
$skipMas  = $env:PAHLAD_SKIP_MAS -eq '1'
$skipAnim = $env:PAHLAD_SKIP_ANIMATION -eq '1'
$noSound  = $env:PAHLAD_NO_SOUND -eq '1'
$masUrl   = if ($env:PAHLAD_MAS_URL) { $env:PAHLAD_MAS_URL } else { 'https://get.activated.win' }

# 5x7 bitmap font
$font = @{
    'P' = @('####.', '#...#', '#...#', '####.', '#....', '#....', '#....')
    'A' = @('.###.', '#...#', '#...#', '#####', '#...#', '#...#', '#...#')
    'H' = @('#...#', '#...#', '#...#', '#####', '#...#', '#...#', '#...#')
    'L' = @('#....', '#....', '#....', '#....', '#....', '#....', '#####')
    'D' = @('####.', '#...#', '#...#', '#...#', '#...#', '#...#', '####.')
    'C' = @('.###.', '#...#', '#....', '#....', '#....', '#...#', '.###.')
    'K' = @('#...#', '#..#.', '#.#..', '##...', '#.#..', '#..#.', '#...#')
    ' ' = @('.....', '.....', '.....', '.....', '.....', '.....', '.....')
}

function Sleep-Ms([int]$ms) {
    if ($fast) { Start-Sleep -Milliseconds 1 } else { Start-Sleep -Milliseconds $ms }
}

function Set-TopLeft {
    try { [Console]::SetCursorPosition(0, 0) } catch { }
}

function Get-ConsoleWidth([int]$max = 72) {
    try {
        $w = [Console]::WindowWidth
        if ($w -gt 10) { return [Math]::Min($max, $w - 1) }
    } catch { }
    return $max
}

function Play-Tone([int]$freq, [int]$ms) {
    if ($noSound) { return }
    try { [console]::beep($freq, $ms) } catch { }
}

function Show-Matrix {
    $w = Get-ConsoleWidth 70
    $h = 14
    $chars = '01ABCDEF#$%&@*+=<>/\|'
    $drops = @()
    for ($x = 0; $x -lt $w; $x++) { $drops += Get-Random -Minimum 0 -Maximum $h }
    $frames = if ($fast) { 3 } else { 22 }
    Play-Tone 220 60

    for ($f = 0; $f -lt $frames; $f++) {
        $buf = New-Object char[] ($w * $h)
        for ($i = 0; $i -lt $buf.Length; $i++) { $buf[$i] = ' ' }

        for ($x = 0; $x -lt $w; $x++) {
            $head = $drops[$x]
            for ($k = 0; $k -lt 5; $k++) {
                $y = $head - $k
                if ($y -ge 0 -and $y -lt $h) {
                    $ch = if ($k -eq 0) { $chars[(Get-Random -Maximum $chars.Length)] } else { '.' }
                    $buf[($y * $w) + $x] = $ch
                }
            }
            $drops[$x] = ($drops[$x] + 1) % ($h + 4)
        }

        Set-TopLeft
        for ($y = 0; $y -lt $h; $y++) {
            $start = $y * $w
            Write-Host (-join $buf[$start..($start + $w - 1)]) -ForegroundColor DarkGreen
        }
        Sleep-Ms 45
    }
}

function Show-Logs {
    $lines = @(
        @('root@pahlad', 'initializing exploit framework v2.0'),
        @('core', 'loading neural modules'),
        @('net', 'resolving activation gateway'),
        @('sec', 'bypassing signature checks'),
        @('root', 'access granted')
    )

    Write-Host ''
    foreach ($line in $lines) {
        Write-Host ('  [' + $line[0].PadRight(11) + '] ') -NoNewline -ForegroundColor DarkGreen
        foreach ($c in $line[1].ToCharArray()) {
            Write-Host $c -NoNewline -ForegroundColor Green
            Sleep-Ms 7
        }
        Write-Host '  [ OK ]' -ForegroundColor DarkGreen
        Play-Tone 1000 25
        Sleep-Ms 90
    }

    Write-Host '  [load] ' -NoNewline -ForegroundColor DarkGreen
    for ($i = 0; $i -le 100; $i += 10) {
        $bar = ('#' * [int]($i / 5)).PadRight(20, '.')
        Write-Host ("`r  [load] [$bar] $i%") -NoNewline -ForegroundColor Green
        if ($i % 30 -eq 0) { Play-Tone (500 + $i * 8) 15 }
        Sleep-Ms 45
    }
    Write-Host ''
}

function Show-Hex {
    $addr = 0x7FF6A000
    for ($i = 0; $i -lt 10; $i++) {
        $hex = (0..15 | ForEach-Object { '{0:x2}' -f (Get-Random -Maximum 256) }) -join ' '
        $ascii = -join (0..15 | ForEach-Object { [char](Get-Random -Minimum 33 -Maximum 126) })
        Write-Host ('  0x{0:x8}  ' -f $addr) -NoNewline -ForegroundColor DarkGreen
        Write-Host $hex -NoNewline -ForegroundColor Green
        Write-Host ('  ' + $ascii) -ForegroundColor DarkGray
        $addr += 16
        Sleep-Ms 35
    }
}

function Get-TextPoints([string]$text) {
    $points = New-Object System.Collections.ArrayList
    $xoff = 0
    foreach ($ch in $text.ToCharArray()) {
        $glyph = $font["$ch"]
        if ($glyph) {
            for ($r = 0; $r -lt 7; $r++) {
                for ($c = 0; $c -lt 5; $c++) {
                    if ($glyph[$r][$c] -eq '#') {
                        [void]$points.Add(@(($xoff + $c), $r, -1))
                        [void]$points.Add(@(($xoff + $c), $r, 0))
                        [void]$points.Add(@(($xoff + $c), $r, 1))
                    }
                }
            }
        }
        $xoff += 6
    }

    $minX = ($points | ForEach-Object { $_[0] } | Measure-Object -Minimum).Minimum
    $maxX = ($points | ForEach-Object { $_[0] } | Measure-Object -Maximum).Maximum
    $cx = ($minX + $maxX) / 2.0
    foreach ($p in $points) {
        $p[0] = $p[0] - $cx
        $p[1] = $p[1] - 3
    }
    return $points
}

function Show-3DText([string]$text, [int]$frames = 14) {
    $W = Get-ConsoleWidth 72
    $H = 18
    $points = Get-TextPoints $text

    for ($f = 0; $f -lt $frames; $f++) {
        $angle = (2 * [Math]::PI * $f) / $frames
        $tilt = 0.28 + (0.12 * [Math]::Sin($angle * 2))
        $ca = [Math]::Cos($angle)
        $sa = [Math]::Sin($angle)
        $ct = [Math]::Cos($tilt)
        $st = [Math]::Sin($tilt)

        $chars = New-Object char[] ($W * $H)
        $depth = New-Object double[] ($W * $H)
        for ($i = 0; $i -lt $chars.Length; $i++) { $chars[$i] = ' '; $depth[$i] = [double]::MaxValue }

        foreach ($p in $points) {
            $x = $p[0]; $y = $p[1]; $z = $p[2]
            $x1 = $x * $ca - $z * $sa
            $z1 = $x * $sa + $z * $ca
            $y1 = $y * $ct - $z1 * $st
            $z2 = $y * $st + $z1 * $ct

            $persp = 60.0 / (60.0 + $z2)
            $sx = [int]($x1 * $persp * 1.7 + ($W / 2))
            $sy = [int]($y1 * $persp * 1.7 + ($H / 2))

            if ($sx -ge 0 -and $sx -lt $W -and $sy -ge 0 -and $sy -lt $H) {
                $idx = ($sy * $W) + $sx
                if ($z2 -lt $depth[$idx]) {
                    $depth[$idx] = $z2
                    $chars[$idx] = if ($z2 -lt -4) { '#' } elseif ($z2 -lt 4) { '+' } else { '.' }
                }
            }
        }

        Set-TopLeft
        for ($y = 0; $y -lt $H; $y++) {
            $start = $y * $W
            Write-Host (-join $chars[$start..($start + $W - 1)]) -ForegroundColor Green
        }
        if ($f % 4 -eq 0) { Play-Tone 600 10 }
        Sleep-Ms 50
    }
}

function Get-BannerLines([string]$text) {
    $lines = @('', '', '', '', '', '', '')
    foreach ($ch in $text.ToCharArray()) {
        $glyph = $font["$ch"]
        for ($r = 0; $r -lt 7; $r++) {
            if ($glyph) { $lines[$r] += $glyph[$r] + '.' } else { $lines[$r] += '..' }
        }
    }
    return $lines
}

function Show-Banner {
    $lines = Get-BannerLines 'PAHLAD HACK'
    $glitch = '#@%$&*+='.ToCharArray()
    $frames = if ($fast) { 2 } else { 5 }

    for ($f = 0; $f -lt $frames; $f++) {
        Set-TopLeft
        foreach ($line in $lines) {
            $arr = $line.ToCharArray()
            for ($i = 0; $i -lt $arr.Length; $i++) {
                if ($arr[$i] -ne ' ' -and (Get-Random -Maximum 10) -lt 2) {
                    $arr[$i] = $glitch[(Get-Random -Maximum $glitch.Length)]
                }
            }
            $color = if ($f % 2 -eq 0) { 'Green' } else { 'Red' }
            Write-Host (-join $arr) -ForegroundColor $color
        }
        Play-Tone (400 - ($f * 60)) 40
        Sleep-Ms 70
    }

    Set-TopLeft
    foreach ($line in $lines) { Write-Host $line -ForegroundColor Green }
    Write-Host ''
    Write-Host '              H A C K   T H E   P L A N E T' -ForegroundColor DarkGreen
    Write-Host ''
}

function Start-Mas {
    $raw = 'https://raw.githubusercontent.com/yogeshshah842-123/Microsoft-Activation-Scripts-windows-activate/main/MAS/All-In-One-Version-KL/MAS_AIO.cmd'
    $local = if ($PSScriptRoot) { Join-Path $PSScriptRoot 'MAS\All-In-One-Version-KL\MAS_AIO.cmd' } else { '' }
    $path = $local
    if (-not ($path -and (Test-Path $path))) {
        $path = Join-Path $env:TEMP 'PAHLAD_MAS_AIO.cmd'
        try { Invoke-WebRequest -Uri $raw -OutFile $path -UseBasicParsing } catch { $path = $null }
    }
    if ($path -and (Test-Path $path)) {
        & cmd.exe /c "`"$path`""
    } else {
        irm $masUrl | iex
    }
}

function Show-Menu {
    Write-Host ''
    Write-Host '  +==================================================+' -ForegroundColor DarkGreen
    Write-Host '  |             P A H L A D   H A C K                |' -ForegroundColor Green
    Write-Host '  +==================================================+' -ForegroundColor DarkGreen
    Write-Host '  |  [1] Activate Windows / Office  (MAS menu)       |' -ForegroundColor Gray
    Write-Host '  |  [2] Open Administrator PowerShell               |' -ForegroundColor Gray
    Write-Host '  |  [3] Exit                                        |' -ForegroundColor Gray
    Write-Host '  +==================================================+' -ForegroundColor DarkGreen
    Write-Host ''
    Write-Host '  pahlad@localhost:~# ' -NoNewline -ForegroundColor Green

    if ([Console]::IsInputRedirected) {
        Write-Host '1 (auto)' -ForegroundColor DarkGray
        return '1'
    }
    return (Read-Host)
}

try {
    try { $Host.UI.RawUI.WindowTitle = 'PAHLAD HACK' } catch { }
    try { [Console]::CursorVisible = $false } catch { }
    try { [Console]::OutputEncoding = New-Object System.Text.UTF8Encoding } catch { }
    Clear-Host

    if (-not $skipAnim) {
        Show-Matrix
        Clear-Host
        Show-Logs
        Show-Hex
        Sleep-Ms 200
        Clear-Host
        Show-3DText 'PAHLAD' $(if ($fast) { 4 } else { 16 })
        Show-3DText 'HACK' $(if ($fast) { 4 } else { 16 })
        Clear-Host
        Show-Banner
    }

    Write-Host '  [+] PAHLAD HACK :: initialization complete' -ForegroundColor Green
    Write-Host '  [+] handing over to activation menu...' -ForegroundColor DarkGreen
    Sleep-Ms 500

    $choice = Show-Menu
    switch ($choice) {
        '1' {
            if ($skipMas) {
                Write-Host '  [test] MAS launch skipped (PAHLAD_SKIP_MAS=1).' -ForegroundColor DarkGray
            } else {
                Clear-Host
                Start-Mas
            }
        }
        '2' {
            Write-Host '  [*] opening administrator PowerShell...' -ForegroundColor Green
            try { Start-Process powershell -Verb RunAs } catch { Write-Host '  [!] elevation cancelled.' -ForegroundColor DarkYellow }
        }
        '3' {
            Write-Host '  [*] goodbye, operator.' -ForegroundColor DarkGreen
        }
        default {
            Write-Host '  [!] unknown option, exiting.' -ForegroundColor DarkYellow
        }
    }
} finally {
    try { [Console]::CursorVisible = $true } catch { }
    try { $Host.UI.RawUI.ForegroundColor = 'Gray' } catch { }
}
