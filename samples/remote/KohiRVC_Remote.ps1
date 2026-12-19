# KohiRVC Remote - a sample web server for KohiRVC CLI (kohirvc-cli). Not supported; use at your own risk.
# Opens a small web page on this PC's local network so that a browser on another PC or a phone can control KohiRVC.
# Every action goes through kohirvc-cli: only its commands, with numbers or a model ID as values, after a PIN check.
# Do not expose it to the internet (no port forwarding). Windows PowerShell 5.1 or later; nothing to install.
#
# Usage: KohiRVC_Remote.cmd [-Port 8765] [-Lab]
#   -Port  the TCP port to listen on (1024-65535, default 8765)
#   -Lab   use KohiRVC Lab's command (kohirvc-lab-cli) instead of kohirvc-cli
param(
    [ValidateRange(1024, 65535)][int]$Port = 8765,
    [switch]$Lab
)
$ErrorActionPreference = 'Stop'
$here = Split-Path -Parent $MyInvocation.MyCommand.Path
$page = [IO.File]::ReadAllBytes((Join-Path $here 'web\index.html'))
$cliName = if ($Lab) { 'kohirvc-lab-cli' } else { 'kohirvc-cli' }
$cliPath = Join-Path $env:LOCALAPPDATA ("Microsoft\WindowsApps\" + $cliName + '.exe')
if (-not (Test-Path -LiteralPath $cliPath)) { $cliPath = $cliName + '.exe' }   # elsewhere on PATH
$utf8 = New-Object Text.UTF8Encoding($false)

# A new 6-digit PIN each time it starts
$rng = [Security.Cryptography.RandomNumberGenerator]::Create()
$bytes = New-Object byte[] 4
$rng.GetBytes($bytes)
$pin = '{0:D6}' -f ([BitConverter]::ToUInt32($bytes, 0) % 1000000)

# Commands and their values (anything else is refused before kohirvc-cli is called)
$noValue = @('status', 'models', 'start', 'stop', 'convert', 'monitor', 'monitor_on', 'monitor_off', 'window', 'window_show', 'window_hide', 'desktop')
$wholeValue = @('input_volume', 'output_volume', 'monitor_volume', 'desktop_volume', 'pitch', 'model_volume')
$decimalValue = @('formant', 'index')
$noWait = @('start', 'stop', 'convert', 'model_select')   # the page follows the progress with status

function Invoke-Cli([string[]]$cliArgs) {
    $psi = New-Object Diagnostics.ProcessStartInfo
    $psi.FileName = $cliPath
    $psi.Arguments = ($cliArgs -join ' ')   # checked words and values only: no spaces or quotes inside
    $psi.UseShellExecute = $false
    $psi.RedirectStandardOutput = $true
    $psi.RedirectStandardError = $false   # (unread: a full pipe would stop it)
    $psi.CreateNoWindow = $true
    $psi.StandardOutputEncoding = $utf8
    try {
        $p = [Diagnostics.Process]::Start($psi)
    } catch {
        return '{"app":"KohiRVC","result":"cli_missing"}'
    }
    $out = $p.StandardOutput.ReadToEnd()
    $p.WaitForExit()
    $line = ($out -split "`n")[0].Trim()
    if (-not $line.StartsWith('{')) { return '{"app":"KohiRVC","result":"no_connection"}' }
    return $line
}

function Test-Command([string]$command, [string]$value) {
    if ($noValue -contains $command) { return ($value -eq '') }
    if ($wholeValue -contains $command) { return ($value -match '^([+-][0-9]{1,3}|=-?[0-9]{1,3})$') }
    if ($decimalValue -contains $command) { return ($value -match '^([+-][0-9]{1,2}(\.[0-9]{1,2})?|=-?[0-9]{1,2}(\.[0-9]{1,2})?)$') }
    if ($command -eq 'model_select') { return ($value -cmatch '^[0-9a-f]{32}$') }
    return $false
}

function Send-Response($stream, [int]$code, [string]$type, [byte[]]$body) {
    $reason = (@{ 200 = 'OK'; 400 = 'Bad Request'; 401 = 'Unauthorized'; 404 = 'Not Found'; 405 = 'Method Not Allowed'; 413 = 'Payload Too Large'; 429 = 'Too Many Requests' })[$code]
    $head = "HTTP/1.1 $code $reason`r`nContent-Type: $type`r`nContent-Length: $($body.Length)`r`nCache-Control: no-store`r`n" +
        "X-Content-Type-Options: nosniff`r`nReferrer-Policy: no-referrer`r`nX-Frame-Options: DENY`r`n" +
        "Content-Security-Policy: default-src 'self'; script-src 'self' 'unsafe-inline'; style-src 'unsafe-inline'; img-src 'self' data:`r`n" +
        "Connection: close`r`n`r`n"
    $h = [Text.Encoding]::ASCII.GetBytes($head)
    $stream.Write($h, 0, $h.Length)
    if ($body.Length -gt 0) { $stream.Write($body, 0, $body.Length) }
}
function Send-Json($stream, [int]$code, [string]$json) { Send-Response $stream $code 'application/json; charset=utf-8' $utf8.GetBytes($json) }

# Reads one request: the request line, the headers (up to 8 KB) and a body (up to 1 KB)
function Read-Request($stream) {
    $buffer = New-Object byte[] 9216
    $have = 0
    $end = -1
    while ($end -lt 0) {
        if ($have -ge 8192) { return $null }
        $n = $stream.Read($buffer, $have, 8192 - $have)
        if ($n -le 0) { return $null }
        $have += $n
        $text = [Text.Encoding]::ASCII.GetString($buffer, 0, $have)
        $end = $text.IndexOf("`r`n`r`n")
    }
    $lines = $text.Substring(0, $end) -split "`r`n"
    $first = $lines[0] -split ' '
    if ($first.Count -ne 3) { return $null }
    $headers = @{}
    foreach ($l in ($lines | Select-Object -Skip 1)) {
        $i = $l.IndexOf(':')
        if ($i -gt 0) { $headers[$l.Substring(0, $i).Trim().ToLowerInvariant()] = $l.Substring($i + 1).Trim() }
    }
    $length = 0
    if ($headers.ContainsKey('content-length')) {
        if (-not [int]::TryParse($headers['content-length'], [ref]$length) -or $length -lt 0) { return $null }
        if ($length -gt 1024) { return @{ Method = $first[0]; Path = $first[1]; TooLarge = $true; Headers = $headers } }
    }
    $bodyStart = $end + 4
    while ($have - $bodyStart -lt $length) {
        $n = $stream.Read($buffer, $have, $bodyStart + $length - $have)
        if ($n -le 0) { return $null }
        $have += $n
    }
    $body = $utf8.GetString($buffer, $bodyStart, $length)
    return @{ Method = $first[0]; Path = ($first[1] -split '\?')[0]; Headers = $headers; Body = $body; TooLarge = $false }
}

# Wrong PINs: after 5 from one address, that address waits 60 seconds
$failures = @{}
$lockedUntil = @{}

$listener = New-Object Net.Sockets.TcpListener([Net.IPAddress]::Any, $Port)
try {
    $listener.Start()
} catch {
    Write-Host "Cannot listen on port $Port (in use?). Try: KohiRVC_Remote.cmd -Port 8766"
    exit 1
}
$addresses = @(Get-NetIPAddress -AddressFamily IPv4 -ErrorAction SilentlyContinue |
    Where-Object { $_.IPAddress -notlike '127.*' -and $_.IPAddress -notlike '169.254.*' -and $_.AddressState -eq 'Preferred' } |
    Select-Object -ExpandProperty IPAddress)
Write-Host ''
Write-Host '  KohiRVC Remote (a KohiRVC CLI sample - not supported)'
Write-Host ''
Write-Host '  Open one of these on your phone or another PC (same network):'
foreach ($a in $addresses) { Write-Host ("    http://" + $a + ":" + $Port + "/") }
Write-Host ''
Write-Host "  PIN: $pin"
Write-Host ''
Write-Host "  Command: $cliName   (KohiRVC: Settings > Integrations must be on)"
Write-Host '  If Windows Firewall asks, allow Private networks only.'
Write-Host '  Close this window (or press Ctrl+C) to stop.'
Write-Host ''

try {
    while ($true) {
        if (-not $listener.Pending()) { Start-Sleep -Milliseconds 30; continue }   # stays stoppable with Ctrl+C
        $client = $listener.AcceptTcpClient()
        try {
            $client.ReceiveTimeout = 1500   # a browser's idle connection must not hold up the others for long
            $client.SendTimeout = 5000
            $stream = $client.GetStream()
            $remote = $client.Client.RemoteEndPoint.Address.ToString()
            $req = Read-Request $stream
            if ($null -eq $req) { Send-Json $stream 400 '{"result":"bad_request"}'; continue }
            if ($req.TooLarge) { Send-Json $stream 413 '{"result":"too_large"}'; continue }
            if ($req.Method -eq 'GET' -and ($req.Path -eq '/' -or $req.Path -eq '/index.html')) {
                Send-Response $stream 200 'text/html; charset=utf-8' $page
                continue
            }
            if (-not $req.Path.StartsWith('/api/')) { Send-Json $stream 404 '{"result":"not_found"}'; continue }
            # the PIN, with a pause for an address that guessed wrong too often
            if ($lockedUntil.ContainsKey($remote) -and [DateTime]::UtcNow -lt $lockedUntil[$remote]) { Send-Json $stream 429 '{"result":"locked"}'; continue }
            if ($req.Headers['x-pin'] -ne $pin) {
                $failures[$remote] = 1 + [int]$failures[$remote]
                if ($failures[$remote] -ge 5) { $lockedUntil[$remote] = [DateTime]::UtcNow.AddSeconds(60); $failures[$remote] = 0; Write-Host "  $remote : wrong PIN 5 times, waits 60 s" }
                Send-Json $stream 401 '{"result":"pin"}'
                continue
            }
            $failures[$remote] = 0
            if ($req.Method -eq 'GET' -and $req.Path -eq '/api/status') { Send-Json $stream 200 (Invoke-Cli @('status')); continue }
            if ($req.Method -eq 'GET' -and $req.Path -eq '/api/models') { Send-Json $stream 200 (Invoke-Cli @('models')); continue }
            if ($req.Method -eq 'POST' -and $req.Path -eq '/api/command') {
                $command = ''; $value = ''
                try {
                    $j = $req.Body | ConvertFrom-Json
                    $command = [string]$j.command
                    $value = [string]$j.value
                } catch { }
                if (-not (Test-Command $command $value)) { Send-Json $stream 400 '{"app":"KohiRVC","result":"unknown"}'; continue }
                $cliArgs = @()
                if ($noWait -contains $command) { $cliArgs += '--no-wait' }
                $cliArgs += $command
                if ($value -ne '') { $cliArgs += $value }
                $reply = Invoke-Cli $cliArgs
                Write-Host ("  " + (Get-Date -Format 'HH:mm:ss') + "  $remote  $command $value")
                Send-Json $stream 200 $reply
                continue
            }
            Send-Json $stream 405 '{"result":"not_allowed"}'
        } catch {
            # a client that went away or sent too slowly: dropped
        } finally {
            $client.Close()
        }
    }
} finally {
    $listener.Stop()
}
