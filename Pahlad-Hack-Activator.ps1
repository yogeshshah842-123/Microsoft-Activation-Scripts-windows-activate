# PAHLAD HACK - animated launcher for Microsoft Activation Scripts
# Run: irm https://raw.githubusercontent.com/yogeshshah842-123/Microsoft-Activation-Scripts-windows-activate/main/Pahlad-Hack-Activator.ps1 | iex
# Test flags (env vars): PAHLAD_FAST=1, PAHLAD_SKIP_MAS=1, PAHLAD_SKIP_ANIMATION=1, PAHLAD_NO_SOUND=1, PAHLAD_AUDIO_TEST=1, PAHLAD_MAS_URL=...

$ErrorActionPreference = 'SilentlyContinue'

$fast      = $env:PAHLAD_FAST -eq '1'
$skipMas   = $env:PAHLAD_SKIP_MAS -eq '1'
$skipAnim  = $env:PAHLAD_SKIP_ANIMATION -eq '1'
$noSound   = $env:PAHLAD_NO_SOUND -eq '1'
$audioTest = $env:PAHLAD_AUDIO_TEST -eq '1'
$masUrl    = if ($env:PAHLAD_MAS_URL) { $env:PAHLAD_MAS_URL } else { 'https://get.activated.win' }
$audioReady = $false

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

# ---------------------------------------------------------------------------
# procedural soundtrack (single mixed WAV, played once at the start)
# ---------------------------------------------------------------------------
if ($audioTest -or (-not $noSound -and -not $fast)) {
    try {
        Add-Type -Language CSharp -ErrorAction Stop -TypeDefinition @"
using System;
using System.IO;
using System.Media;

public static class PahladAudio {
    const int Rate = 22050;
    static double[] buf;
    static int N;
    static Random rnd = new Random(1337);
    static SoundPlayer player;

    static void Tone(double start, double dur, double f0, double f1, int type, double vol, double decay = 1.5) {
        int s = (int)(start * Rate);
        int n = (int)(dur * Rate);
        double ph = 0;
        for (int i = 0; i < n; i++) {
            int k = s + i;
            if (k < 0 || k >= N) continue;
            double t = (double)i / n;
            double f = f0 + (f1 - f0) * t;
            ph += 2 * Math.PI * f / Rate;
            double v;
            if (type == 0) v = Math.Sin(ph);
            else if (type == 1) v = 2 * ((ph / (2 * Math.PI)) % 1) - 1;
            else if (type == 2) v = Math.Sign(Math.Sin(ph));
            else v = rnd.NextDouble() * 2 - 1;
            double env = Math.Min(1, t * 30) * Math.Pow(1 - t, decay);
            buf[k] += v * vol * env;
        }
    }

    static void Noise(double start, double dur, double vol, double gateHz = 0) {
        int s = (int)(start * Rate);
        int n = (int)(dur * Rate);
        for (int i = 0; i < n; i++) {
            int k = s + i;
            if (k < 0 || k >= N) continue;
            double t = (double)i / n;
            double env = Math.Min(1, t * 20) * (1 - t);
            double g = 1;
            if (gateHz > 0) g = (Math.Sin(2 * Math.PI * gateHz * i / Rate) > 0) ? 1 : 0.15;
            buf[k] += (rnd.NextDouble() * 2 - 1) * vol * env * g;
        }
    }

    static void Chord(double start, double dur, double[] freqs, double vol) {
        foreach (double f in freqs) Tone(start, dur, f, f, 0, vol, 2.0);
    }

    static void Build() {
        N = Rate * 10;
        buf = new double[N];

        // ambient drone
        Tone(0, 4.0, 55, 55, 1, 0.10, 1.2);
        Tone(0, 4.0, 110, 110, 0, 0.05, 1.2);

        // matrix ticks
        for (int i = 0; i < 26; i++) Tone(0.15 + i * 0.07, 0.02, 900 + rnd.Next(0, 900), 700, 2, 0.012, 2);

        // terminal A blips
        foreach (double t in new double[] { 1.2, 1.45, 1.7, 1.95 }) Tone(t, 0.05, 1000, 800, 2, 0.03, 1.5);

        // firewall warning
        Tone(2.2, 0.25, 440, 440, 1, 0.06, 1.0);

        // riser
        Tone(2.6, 0.8, 180, 900, 1, 0.05, 1.0);
        for (int i = 0; i < 10; i++) Tone(2.6 + i * 0.08, 0.02, 600 + i * 80, 600 + i * 80, 2, 0.015, 2);

        // terminal B blips
        foreach (double t in new double[] { 3.8, 4.05, 4.3, 4.55 }) Tone(t, 0.05, 1100, 900, 2, 0.03, 1.5);

        // data stream
        Noise(4.8, 0.5, 0.02, 18);
        Tone(4.8, 0.5, 220, 440, 0, 0.03, 1.2);

        // second riser + access granted
        Tone(5.4, 0.8, 200, 1000, 1, 0.05, 1.0);
        Chord(6.1, 0.7, new double[] { 523.25, 659.25 }, 0.06);

        // 3D whoosh
        Noise(6.8, 1.3, 0.025, 0);
        Tone(6.8, 1.3, 80, 160, 0, 0.05, 0.8);

        // glitch
        Noise(8.2, 0.4, 0.05, 30);

        // impact + final chord
        Tone(8.7, 0.8, 170, 38, 0, 0.35, 1.5);
        Noise(8.7, 0.25, 0.10, 0);
        Chord(8.9, 1.0, new double[] { 523.25, 622.25, 783.99 }, 0.06);
    }

    static byte[] Wav() {
        int dataLen = N * 2;
        var ms = new MemoryStream(44 + dataLen);
        var bw = new BinaryWriter(ms);
        bw.Write(new byte[] { (byte)'R', (byte)'I', (byte)'F', (byte)'F' });
        bw.Write(36 + dataLen);
        bw.Write(new byte[] { (byte)'W', (byte)'A', (byte)'V', (byte)'E' });
        bw.Write(new byte[] { (byte)'f', (byte)'m', (byte)'t', (byte)' ' });
        bw.Write(16);
        bw.Write((short)1);
        bw.Write((short)1);
        bw.Write(Rate);
        bw.Write(Rate * 2);
        bw.Write((short)2);
        bw.Write((short)16);
        bw.Write(new byte[] { (byte)'d', (byte)'a', (byte)'t', (byte)'a' });
        bw.Write(dataLen);
        for (int i = 0; i < N; i++) {
            double v = buf[i];
            if (v > 1) v = 1;
            if (v < -1) v = -1;
            bw.Write((short)(v * 32767));
        }
        bw.Flush();
        return ms.ToArray();
    }

    public static int RenderOnly() { Build(); return N; }

    public static void Play() {
        Build();
        player = new SoundPlayer(new MemoryStream(Wav()));
        player.Play();
    }
}
"@
        $audioReady = $true
    } catch {
        $audioReady = $false
    }
}

if ($audioTest) {
    if ($audioReady) { [void][PahladAudio]::RenderOnly(); Write-Host 'audio ok' } else { Write-Host 'audio failed' }
    return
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

function Write-Header([string]$text) {
    $w = Get-ConsoleWidth 72
    Write-Host ''
    Write-Host ('  ' + ('=' * $w)) -ForegroundColor DarkGreen
    Write-Host ('   ' + $text) -ForegroundColor Green
    Write-Host ('  ' + ('=' * $w)) -ForegroundColor DarkGreen
}

function Type-Line([string]$text, [string]$color = 'Gray', [int]$delay = 5) {
    Write-Host '  ' -NoNewline
    foreach ($c in $text.ToCharArray()) {
        Write-Host $c -NoNewline -ForegroundColor $color
        Sleep-Ms $delay
    }
    Write-Host ''
}

function Show-Alert([string]$title, [string[]]$lines) {
    $w = 54
    Write-Host ('  +' + ('-' * $w) + '+') -ForegroundColor Red
    Write-Host ('  | [!] ' + $title.PadRight($w - 5) + '|') -ForegroundColor Red
    Write-Host ('  +' + ('-' * $w) + '+') -ForegroundColor DarkRed
    foreach ($l in $lines) {
        $t = if ($l.Length -gt ($w - 3)) { $l.Substring(0, $w - 3) } else { $l }
        Write-Host ('  | ' + $t.PadRight($w - 2) + ' |') -ForegroundColor Red
    }
    Write-Host ('  +' + ('-' * $w) + '+') -ForegroundColor Red
    Sleep-Ms 220
}

function Show-Progress([string]$label, [double]$seconds = 0.6) {
    $steps = if ($fast) { 5 } else { 24 }
    $lbl = $label.PadRight(22)
    if ($lbl.Length -gt 22) { $lbl = $lbl.Substring(0, 22) }
    for ($i = 0; $i -le $steps; $i++) {
        $pct = [int]($i * 100 / $steps)
        $fill = [int]($pct / 4)
        $bar = ('#' * $fill).PadRight(25, '.')
        Write-Host ("`r  [$lbl] [$bar] $pct%") -NoNewline -ForegroundColor Green
        Sleep-Ms ([int]($seconds * 1000 / $steps))
    }
    Write-Host ''
}

function Show-DataStream([int]$lines = 6) {
    for ($i = 0; $i -lt $lines; $i++) {
        $hex = (0..15 | ForEach-Object { '{0:x2}' -f (Get-Random -Maximum 256) }) -join ' '
        $asc = -join (0..15 | ForEach-Object { [char](Get-Random -Minimum 33 -Maximum 126) })
        Write-Host ('  0x{0:x8}  ' -f (0x7FF6A000 + $i * 16)) -NoNewline -ForegroundColor DarkGreen
        Write-Host $hex -NoNewline -ForegroundColor Green
        Write-Host ('  ' + $asc) -ForegroundColor DarkGray
        Sleep-Ms 35
    }
}

function Show-AccessGranted {
    $w = 44
    $text = 'A C C E S S   G R A N T E D'
    $pad = [int](($w - $text.Length) / 2)
    $mid = '  |' + (' ' * $pad) + $text + (' ' * ($w - $text.Length - $pad)) + '|'
    Write-Host ''
    Write-Host ('  +' + ('=' * $w) + '+') -ForegroundColor Green
    Write-Host $mid -ForegroundColor Black -BackgroundColor Green
    Write-Host ('  +' + ('=' * $w) + '+') -ForegroundColor Green
    Write-Host ''
}

function Show-Matrix {
    $w = Get-ConsoleWidth 70
    $h = if ($fast) { 10 } else { 16 }
    $chars = '01ABCDEF#$%&@*+=<>/\|'
    $drops = @()
    for ($x = 0; $x -lt $w; $x++) { $drops += Get-Random -Minimum 0 -Maximum $h }
    $frames = if ($fast) { 3 } else { 24 }

    for ($f = 0; $f -lt $frames; $f++) {
        $buf = New-Object char[] ($w * $h)
        for ($i = 0; $i -lt $buf.Length; $i++) { $buf[$i] = ' ' }

        for ($x = 0; $x -lt $w; $x++) {
            $head = $drops[$x]
            for ($k = 0; $k -lt 6; $k++) {
                $y = $head - $k
                if ($y -ge 0 -and $y -lt $h) {
                    $ch = if ($k -eq 0) { $chars[(Get-Random -Maximum $chars.Length)] } elseif ($k -lt 3) { '.' } else { ' ' }
                    $buf[($y * $w) + $x] = $ch
                }
            }
            $drops[$x] = ($drops[$x] + 1) % ($h + 5)
        }

        Set-TopLeft
        for ($y = 0; $y -lt $h; $y++) {
            $start = $y * $w
            $color = if ($y % 3 -eq 0) { 'Green' } else { 'DarkGreen' }
            Write-Host (-join $buf[$start..($start + $w - 1)]) -ForegroundColor $color
        }
        Sleep-Ms 45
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
        Sleep-Ms 70
    }

    for ($p = 0; $p -lt 3; $p++) {
        Set-TopLeft
        $color = if ($p % 2 -eq 0) { 'Green' } else { 'White' }
        foreach ($line in $lines) { Write-Host $line -ForegroundColor $color }
        Sleep-Ms 110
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
        if ($audioReady) { try { [PahladAudio]::Play() } catch { } }

        Show-Matrix
        Clear-Host

        Write-Header 'SYSTEM TERMINAL A  ::  PAHLAD HACK'
        Type-Line '[A] Initializing secure connection...' 'Cyan'
        Type-Line '[A] Connecting to remote server...' 'Gray'
        Type-Line '[A] Connection established: 10.13.37.1' 'Magenta'
        Type-Line '[A] Bypassing firewall...' 'Yellow'
        Show-Alert 'FIREWALL BREACH' @('port 443 compromised', 'attempting to block... FAILED', 'retrying with raw sockets')
        Show-Progress 'bypassing firewall' 0.7
        Type-Line '[OK] Firewall bypassed successfully' 'Green'

        Write-Header 'SYSTEM TERMINAL B  ::  PAHLAD HACK'
        Type-Line '[B] Scanning network ports...' 'Cyan'
        Type-Line 'PORT 21    OPEN    FTP' 'Gray'
        Type-Line 'PORT 22    OPEN    SSH' 'Gray'
        Type-Line 'PORT 443   OPEN    HTTPS' 'Gray'
        Type-Line 'PORT 3306  OPEN    MYSQL' 'Gray'
        Type-Line '[B] Injecting payload...' 'Yellow'
        Show-DataStream 6
        Show-Progress 'injecting payload' 0.6
        Type-Line '[OK] Payload active' 'Green'

        Write-Header 'SYSTEM TERMINAL A  ::  PAHLAD HACK'
        Type-Line '[A] Extracting credentials...' 'Cyan'
        Type-Line 'admin : ****************' 'Yellow'
        Type-Line '[A] Establishing backdoor on port 4444...' 'Yellow'
        Show-Progress 'backdoor' 0.5
        Type-Line '[OK] Access granted' 'Green'
        Show-AccessGranted
        Sleep-Ms 250

        Clear-Host
        Show-3DText 'PAHLAD' $(if ($fast) { 4 } else { 18 })
        Show-3DText 'HACK' $(if ($fast) { 4 } else { 18 })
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
