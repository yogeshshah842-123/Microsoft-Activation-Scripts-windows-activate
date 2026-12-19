# PAHLAD HACK - 2 minute boot animation + MAS launcher
# Run: irm https://raw.githubusercontent.com/yogeshshah842-123/Microsoft-Activation-Scripts-windows-activate/main/Pahlad-Hack-Activator.ps1 | iex
# Test flags (env vars): PAHLAD_FAST=1, PAHLAD_SKIP_MAS=1, PAHLAD_SKIP_ANIMATION=1, PAHLAD_NO_SOUND=1, PAHLAD_MAS_URL=...

$ErrorActionPreference = 'SilentlyContinue'

$fast     = $env:PAHLAD_FAST -eq '1'
$skipMas  = $env:PAHLAD_SKIP_MAS -eq '1'
$skipAnim = $env:PAHLAD_SKIP_ANIMATION -eq '1'
$noSound  = $env:PAHLAD_NO_SOUND -eq '1'
$masUrl   = if ($env:PAHLAD_MAS_URL) { $env:PAHLAD_MAS_URL } else { 'https://get.activated.win' }

$themeName = 'Pahlad-Boot-Theme.wav'
$themeUrl  = 'https://raw.githubusercontent.com/yogeshshah842-123/Microsoft-Activation-Scripts-windows-activate/main/Pahlad-Boot-Theme.wav'

$script:skipBoot = $false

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
# helpers
# ---------------------------------------------------------------------------
function Sleep-Ms([int]$ms) {
    if ($fast) { Start-Sleep -Milliseconds 1 } else { Start-Sleep -Milliseconds $ms }
}

function Set-Pos([int]$x, [int]$y) {
    try { [Console]::SetCursorPosition($x, $y) } catch { }
}

function Set-TopLeft { Set-Pos 0 0 }

function Get-CursorTop {
    try { return [Console]::CursorTop } catch { return 0 }
}

function Get-ConsoleWidth([int]$max = 72) {
    try {
        $w = [Console]::WindowWidth
        if ($w -gt 10) { return [Math]::Min($max, $w - 1) }
    } catch { }
    return $max
}

function Test-Skip {
    if ($fast) { return $false }
    try {
        if ([Console]::KeyAvailable) {
            [void][Console]::ReadKey($true)
            $script:skipBoot = $true
        }
    } catch { }
    return $script:skipBoot
}

function Show-For([double]$seconds, [int]$delayMs, [scriptblock]$frame) {
    $n = if ($fast) { 2 } else { [Math]::Max(1, [int](($seconds * 1000) / $delayMs)) }
    for ($i = 0; $i -lt $n; $i++) {
        if (Test-Skip) { break }
        & $frame $i $n
        Sleep-Ms $delayMs
    }
}

function New-Grid([int]$w, [int]$h) {
    $g = New-Object char[] ($w * $h)
    for ($i = 0; $i -lt $g.Length; $i++) { $g[$i] = ' ' }
    return ,$g
}

function Plot($g, [int]$w, [int]$h, [int]$x, [int]$y, [char]$ch) {
    if ($x -ge 0 -and $x -lt $w -and $y -ge 0 -and $y -lt $h) {
        $g[($y * $w) + $x] = $ch
    }
}

function Write-Grid($g, [int]$w, [int]$h, [string]$color = 'Green') {
    for ($y = 0; $y -lt $h; $y++) {
        $s = $y * $w
        Write-Host (-join $g[$s..($s + $w - 1)]) -ForegroundColor $color
    }
}

function Write-Header([string]$text) {
    $w = Get-ConsoleWidth 72
    Write-Host ''
    Write-Host ('  ' + ('=' * $w)) -ForegroundColor DarkGreen
    Write-Host ('   ' + $text) -ForegroundColor Green
    Write-Host ('  ' + ('=' * $w)) -ForegroundColor DarkGreen
}

function Type-Line([string]$text, [string]$color = 'Gray', [int]$delay = 4) {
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
    Sleep-Ms 120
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

# ---------------------------------------------------------------------------
# audio: user-supplied SFX mixed into a 2 minute theme (played once)
# ---------------------------------------------------------------------------
function Start-BootAudio {
    if ($noSound -or $fast) { return }

    $local = if ($PSScriptRoot) { Join-Path $PSScriptRoot $themeName } else { '' }
    $path = $local
    if (-not ($path -and (Test-Path $path))) {
        $path = Join-Path $env:TEMP $themeName
        if (-not (Test-Path $path)) {
            try { Invoke-WebRequest -Uri $themeUrl -OutFile $path -UseBasicParsing } catch { $path = $null }
        }
    }

    if ($path -and (Test-Path $path)) {
        try {
            $script:bootPlayer = New-Object System.Media.SoundPlayer $path
            $script:bootPlayer.Play()
            return
        } catch { }
    }
    try { [console]::beep(220, 120) } catch { }
}

# ---------------------------------------------------------------------------
# scene: BIOS / POST
# ---------------------------------------------------------------------------
function Show-Bios {
    Clear-Host
    Write-Host '  PAHLAD SYSTEMS BIOS v2.0.26' -ForegroundColor Green
    Write-Host '  Copyright (C) 2026 PAHLAD HACK SYSTEMS' -ForegroundColor DarkGreen
    Write-Host ''

    $lines = @(
        @('CPU', 'PAHLAD Core X  @ 5.20GHz', 'Cyan'),
        @('Cache', 'L1 128KB  L2 2MB  L3 32MB', 'Cyan'),
        @('Memory', '32768 MB DDR5-6400', 'Cyan'),
        @('Storage', 'NVMe PAHLAD-1TB', 'Cyan'),
        @('Network', 'PAHLAD-NET 10G', 'Cyan')
    )
    foreach ($l in $lines) {
        Write-Host ('  [' + $l[0].PadRight(8) + '] ') -NoNewline -ForegroundColor DarkGreen
        Type-Line $l[1] $l[2] 3
    }

    Write-Host '  Memory Test: ' -NoNewline -ForegroundColor DarkGreen
    for ($m = 0; $m -le 32768; $m += 1024) {
        Write-Host ("`r  Memory Test: {0} MB  OK" -f $m) -NoNewline -ForegroundColor Green
        Sleep-Ms 25
    }
    Write-Host ''

    foreach ($d in @('USB HID keyboard ... OK', 'USB optical mouse ... OK', 'SATA port 0 ... OK', 'NVMe device 0 ... OK', 'PXE ROM ... READY')) {
        Write-Host ('  Detecting ' + $d) -ForegroundColor DarkGreen
        Sleep-Ms 110
    }

    Write-Host ''
    Write-Host '  Press DEL to enter SETUP...' -ForegroundColor Yellow
    Sleep-Ms 500
    Write-Host '  Booting from NVMe...' -ForegroundColor Green
    Sleep-Ms 400
}

# ---------------------------------------------------------------------------
# scene: kernel logs
# ---------------------------------------------------------------------------
function Show-Kernel {
    Clear-Host
    Write-Host '  PAHLAD OS 2.0.26  ::  kernel boot' -ForegroundColor Green
    $logs = @(
        @('[    0.000000]', 'Linux version 6.13.7-pahlad (root@pahlad) #1 SMP', 'Gray'),
        @('[    0.000421]', 'Command line: BOOT_IMAGE=/vmlinuz root=/dev/nvme0n1p2 quiet', 'Gray'),
        @('[    0.124300]', 'ACPI: Core revision 20261115', 'Gray'),
        @('[    0.331002]', 'NET: Registered PF_INET6 protocol family', 'Gray'),
        @('[    0.552114]', 'usb 1-1: new high-speed USB device number 2', 'Gray'),
        @('[    0.781900]', 'pahlad_core: initializing crypto engine', 'Cyan'),
        @('[    1.002411]', 'random: crng init done', 'Gray'),
        @('[    1.334025]', 'WARNING: unsigned module shadow.ko loaded', 'Yellow'),
        @('[    1.556777]', 'systemd[1]: Reached target Multi-User System.', 'Gray'),
        @('[    1.781224]', 'Starting PAHLAD HACK service...', 'Cyan')
    )
    foreach ($l in $logs) {
        Write-Host ('  ' + $l[0] + ' ') -NoNewline -ForegroundColor DarkGray
        Write-Host $l[1] -ForegroundColor $l[2]
        Sleep-Ms 150
    }
    Write-Host '  [  OK  ] Started PAHLAD HACK daemon.' -ForegroundColor Green
    Write-Host '  [  OK  ] Reached target Hacker Mode.' -ForegroundColor Green
    Write-Host '  [ WARN ] Firewall rules loaded: 0 (yolo)' -ForegroundColor Yellow
    Show-Progress 'mounting /dev/hack' 0.8
}

# ---------------------------------------------------------------------------
# scene: matrix rain
# ---------------------------------------------------------------------------
function Show-Matrix([double]$seconds) {
    $w = Get-ConsoleWidth 70
    $h = 16
    $chars = '01ABCDEF#$%&@*+=<>/\|'
    $drops = @()
    for ($x = 0; $x -lt $w; $x++) { $drops += Get-Random -Minimum 0 -Maximum $h }

    Show-For $seconds 45 {
        param($f, $n)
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
            $s = $y * $w
            $color = if ($y % 4 -eq 0) { 'Green' } else { 'DarkGreen' }
            Write-Host (-join $buf[$s..($s + $w - 1)]) -ForegroundColor $color
        }
    }
}

# ---------------------------------------------------------------------------
# scene: 3D text
# ---------------------------------------------------------------------------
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

function Show-3DText([string]$text, [double]$seconds = 8) {
    $W = Get-ConsoleWidth 72
    $H = 18
    $points = Get-TextPoints $text

    Show-For $seconds 50 {
        param($f, $n)
        $angle = (2 * [Math]::PI * $f) / [Math]::Max(1, $n)
        $tilt = 0.28 + (0.12 * [Math]::Sin($angle * 2))
        $ca = [Math]::Cos($angle); $sa = [Math]::Sin($angle)
        $ct = [Math]::Cos($tilt); $st = [Math]::Sin($tilt)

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
            $s = $y * $W
            Write-Host (-join $chars[$s..($s + $W - 1)]) -ForegroundColor Green
        }
    }
}

# ---------------------------------------------------------------------------
# scene: radar
# ---------------------------------------------------------------------------
function Show-Radar([double]$seconds) {
    $W = 46; $H = 16
    $cx = ($W - 1) / 2; $cy = ($H - 1) / 2
    $rx = 20; $ry = 7
    Write-Header 'NETWORK RECON  ::  10.13.37.0/24'
    $top = Get-CursorTop

    Show-For $seconds 80 {
        param($f, $n)
        $g = New-Grid $W $H
        for ($a = 0; $a -lt 360; $a += 6) {
            $rad = $a * [Math]::PI / 180
            Plot $g $W $H ([int]($cx + $rx * [Math]::Cos($rad))) ([int]($cy + $ry * [Math]::Sin($rad))) '.'
        }
        Plot $g $W $H ([int]$cx) ([int]$cy) '+'

        $ang = ($f * 210 / [Math]::Max(1, $n)) % 360
        for ($k = 0; $k -lt 60; $k++) {
            $rr = $k / 60.0
            $rad = $ang * [Math]::PI / 180
            Plot $g $W $H ([int]($cx + $rx * $rr * [Math]::Cos($rad))) ([int]($cy + $ry * $rr * [Math]::Sin($rad))) '+'
        }
        for ($b = 0; $b -lt 7; $b++) {
            if (($f + $b) % 3 -eq 0) {
                Plot $g $W $H (7 + $b * 5) (4 + ($b * 3) % 8) 'X'
            }
        }

        Set-Pos 0 $top
        Write-Grid $g $W $H
        Write-Host ('  sweep {0,3} deg   contacts: {1}   packets: {2}' -f [int]$ang, 7, (Get-Random -Minimum 100 -Maximum 9999)) -ForegroundColor DarkGreen
    }
}

# ---------------------------------------------------------------------------
# scene: port scan
# ---------------------------------------------------------------------------
function Show-PortScan {
    Write-Header 'PORT SCAN  ::  10.13.37.42'
    $ports = @(
        @(21, 'FTP', 'open'), @(22, 'SSH', 'open'), @(23, 'TELNET', 'closed'), @(25, 'SMTP', 'filtered'),
        @(53, 'DNS', 'open'), @(80, 'HTTP', 'open'), @(110, 'POP3', 'closed'), @(139, 'SMB', 'open'),
        @(143, 'IMAP', 'closed'), @(443, 'HTTPS', 'open'), @(445, 'SMB', 'open'), @(1433, 'MSSQL', 'filtered'),
        @(3306, 'MYSQL', 'open'), @(3389, 'RDP', 'open'), @(4444, 'METERPRETER', 'open'), @(8080, 'PROXY', 'open')
    )
    foreach ($p in $ports) {
        $color = if ($p[2] -eq 'open') { 'Green' } elseif ($p[2] -eq 'filtered') { 'Yellow' } else { 'Red' }
        Write-Host ('  [{0,5}] {1,-12} {2}' -f $p[0], $p[1], $p[2].ToUpper()) -ForegroundColor $color
        Sleep-Ms 140
    }
    Show-Progress 'service fingerprinting' 1.2
    Write-Host '  [+] 10 services exposed. attack surface: LARGE.' -ForegroundColor Green
}

# ---------------------------------------------------------------------------
# scene: firewall breach
# ---------------------------------------------------------------------------
function Show-Firewall {
    Clear-Host
    for ($i = 0; $i -lt 4; $i++) {
        Show-Alert 'FIREWALL BREACH' @("attempt $i :: injecting packet", 'src 10.13.37.42:1337 -> dst 10.13.37.1:443', 'IDS signature evaded', 'retrying...')
        Sleep-Ms 120
    }
    Show-Progress 'disabling defender' 1.0
    Write-Host '  [+] kernel filter driver unloaded.' -ForegroundColor Red
    Write-Host '  [+] rootkit installed: /dev/shm/.pahlad' -ForegroundColor Red
}

# ---------------------------------------------------------------------------
# scene: access granted + root shell
# ---------------------------------------------------------------------------
function Show-Access {
    for ($i = 0; $i -lt 8; $i++) {
        $bg = if ($i % 2) { 'Green' } else { 'DarkGreen' }
        Write-Host '  ACCESS GRANTED  ' -ForegroundColor Black -BackgroundColor $bg
        Sleep-Ms 140
    }
    Write-Host ''
    Type-Line 'root@pahlad:~# whoami' 'Green'
    Write-Host '  root' -ForegroundColor White
    Type-Line 'root@pahlad:~# id' 'Green'
    Write-Host '  uid=0(root) gid=0(root) groups=0(root)' -ForegroundColor White
    Type-Line 'root@pahlad:~# ls /root' 'Green'
    Write-Host '  secrets/  payloads/  loot/  .ssh/' -ForegroundColor Cyan
    Type-Line 'root@pahlad:~# cat /root/.ssh/id_rsa' 'Green'
    Write-Host '  -----BEGIN OPENSSH PRIVATE KEY-----' -ForegroundColor Yellow
    Write-Host '  <REDACTED>...........................' -ForegroundColor DarkGray
}

# ---------------------------------------------------------------------------
# scene: packet capture / hex wall
# ---------------------------------------------------------------------------
function Show-HexWall([double]$seconds) {
    Write-Header 'PACKET CAPTURE  ::  eth0  PROMISCUOUS'
    Show-For $seconds 60 {
        param($f, $n)
        for ($l = 0; $l -lt 7; $l++) {
            $addr = 0x7FF6A000 + ((($f * 7 + $l) % 4096) * 16)
            $hex = (0..11 | ForEach-Object { '{0:x2}' -f (Get-Random -Maximum 256) }) -join ' '
            $src = '10.13.37.' + (Get-Random -Minimum 2 -Maximum 254)
            $dst = '10.13.37.' + (Get-Random -Minimum 2 -Maximum 254)
            Write-Host ('  0x{0:x8}  ' -f $addr) -NoNewline -ForegroundColor DarkGreen
            Write-Host $hex -NoNewline -ForegroundColor Green
            Write-Host ('  {0}:{1} > {2}:443' -f $src, (Get-Random -Minimum 1024 -Maximum 65535), $dst) -ForegroundColor DarkGray
        }
    }
}

# ---------------------------------------------------------------------------
# scene: rotating globe
# ---------------------------------------------------------------------------
function Show-Globe([double]$seconds) {
    $W = 40; $H = 16
    $cx = ($W - 1) / 2; $cy = ($H - 1) / 2
    $R = 7
    Write-Header 'GLOBAL NODE MAP  ::  PAHLAD NET'
    $top = Get-CursorTop

    Show-For $seconds 70 {
        param($f, $n)
        $g = New-Grid $W $H
        $ang = $f * 0.16
        for ($lat = -80; $lat -le 80; $lat += 20) {
            for ($lon = -180; $lon -lt 180; $lon += 20) {
                if (($lat % 40 -ne 0) -and ($lon % 40 -ne 0)) { continue }
                $la = $lat * [Math]::PI / 180
                $lo = ($lon * [Math]::PI / 180) + $ang
                $x = [Math]::Cos($la) * [Math]::Sin($lo)
                $y = [Math]::Sin($la)
                $z = [Math]::Cos($la) * [Math]::Cos($lo)
                if ($z -lt 0) { continue }
                $ch = if ($z -gt 0.5) { '@' } else { '.' }
                Plot $g $W $H ([int]($cx + $x * $R * 2)) ([int]($cy - $y * $R)) $ch
            }
        }
        Set-Pos 0 $top
        Write-Grid $g $W $H
        Write-Host ('  uplink: PK   nodes: 1,337   packets: {0}' -f (Get-Random -Minimum 1000 -Maximum 9999)) -ForegroundColor DarkGreen
    }
}

# ---------------------------------------------------------------------------
# scene: credential dump
# ---------------------------------------------------------------------------
function Show-Creds {
    Write-Header 'CREDENTIAL VAULT  ::  DUMP'
    $lines = @(
        '[vault] opening shadow database...',
        'admin:$2b$12$KIXQ8...redacted...',
        'root:$6$9f3a...redacted...',
        'token=eyJhbGciOiJIUzI1NiIsInR5cCI6...',
        'NTLM: aad3b435b51404ee:31d6cfe0d16ae931...',
        '[vault] 2FA token intercepted: 481516',
        '[vault] session cookie stolen: _ga=GA1...'
    )
    foreach ($l in $lines) {
        $c = if ($l -match 'redacted|token|cookie|NTLM') { 'Yellow' } else { 'Gray' }
        Type-Line $l $c 3
        Sleep-Ms 120
    }
    Show-Progress 'brute-forcing hashes' 1.2
    Show-Alert 'CREDENTIALS EXPOSED' @('admin hash cracked: hunter2', 'root session hijacked', 'lateral movement ready')
}

# ---------------------------------------------------------------------------
# scene: payload pipeline
# ---------------------------------------------------------------------------
function Show-Payload([double]$seconds) {
    Write-Header 'PAYLOAD PIPELINE'
    $top = Get-CursorTop
    $names = @('stager', 'encoder', 'crypter', 'injector')
    $colors = @('Green', 'Cyan', 'Magenta', 'Yellow')

    Show-For $seconds 120 {
        param($f, $n)
        $p = [Math]::Min(100, [int]($f * 100 / [Math]::Max(1, $n - 1)))
        Set-Pos 0 $top
        for ($i = 0; $i -lt 4; $i++) {
            $v = [Math]::Min(100, [int](($p * ($i + 1)) / 4))
            $bar = ('#' * [int]($v / 4)).PadRight(25, '.')
            Write-Host ('  [{0}] [{1}] {2,3}%' -f $names[$i].PadRight(10), $bar, $v) -ForegroundColor $colors[$i]
        }
    }
}

# ---------------------------------------------------------------------------
# scene: dashboard
# ---------------------------------------------------------------------------
function Show-Dashboard([double]$seconds) {
    Write-Header 'SYSTEM STATUS  ::  PAHLAD HACK OS'
    $top = Get-CursorTop
    Show-For $seconds 150 {
        param($f, $n)
        Set-Pos 0 $top
        $cpu = 40 + [int](30 * [Math]::Sin($f * 0.3))
        $ram = 55 + [int](20 * [Math]::Sin($f * 0.2 + 1))
        $net = 30 + [int](40 * [Math]::Sin($f * 0.4 + 2))
        $threat = @('LOW', 'ELEVATED', 'HIGH', 'CRITICAL')[[int](($f / 3) % 4)]
        $bar = { param($p) ('#' * [int]($p / 5)).PadRight(20, '.') }
        Write-Host ('  CPU  [{0}] {1,3}%' -f (& $bar $cpu), $cpu) -ForegroundColor Green
        Write-Host ('  RAM  [{0}] {1,3}%' -f (& $bar $ram), $ram) -ForegroundColor Cyan
        Write-Host ('  NET  [{0}] {1,3}%' -f (& $bar $net), $net) -ForegroundColor Magenta
        Write-Host ('  THREAT LEVEL: {0,-9}  packets/s: {1,5}' -f $threat, (Get-Random -Minimum 100 -Maximum 99999)) -ForegroundColor Yellow
        Write-Host '  uptime 1337d   load 6.66 13.37 4.20   procs 666' -ForegroundColor DarkGray
    }
}

# ---------------------------------------------------------------------------
# banner
# ---------------------------------------------------------------------------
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
        Sleep-Ms 100
    }

    Set-TopLeft
    foreach ($line in $lines) { Write-Host $line -ForegroundColor Green }
    Write-Host ''
    Write-Host '              H A C K   T H E   P L A N E T' -ForegroundColor DarkGreen
    Write-Host ''
}

# ---------------------------------------------------------------------------
# MAS + menu
# ---------------------------------------------------------------------------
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

# ---------------------------------------------------------------------------
# main
# ---------------------------------------------------------------------------
try {
    try { $Host.UI.RawUI.WindowTitle = 'PAHLAD HACK' } catch { }
    try { [Console]::CursorVisible = $false } catch { }
    try { [Console]::OutputEncoding = New-Object System.Text.UTF8Encoding } catch { }
    Clear-Host

    if (-not $skipAnim) {
        Start-BootAudio
        Write-Host '  Press any key to skip boot...' -ForegroundColor DarkGray
        Write-Host ''
        Sleep-Ms 400

        $scenes = @(
            { Show-Bios },
            { Show-Kernel },
            { Show-Matrix 10 },
            { Show-3DText 'PAHLAD' 8 },
            { Show-Radar 12 },
            { Show-PortScan },
            { Show-Firewall },
            { Show-3DText 'HACK' 4 },
            { Show-Access },
            { Show-HexWall 14 },
            { Show-Globe 12 },
            { Show-Creds },
            { Show-Payload 5 },
            { Show-Dashboard 4 }
        )
        foreach ($s in $scenes) {
            if ($script:skipBoot) { break }
            & $s
        }

        if ($script:skipBoot -and $script:bootPlayer) {
            try { $script:bootPlayer.Stop() } catch { }
        }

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
