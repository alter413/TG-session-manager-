@echo off
setlocal DisableDelayedExpansion
set "SM_BATCH=%~f0"
set "SM_MODE=%~1"
"%SystemRoot%\System32\WindowsPowerShell\v1.0\powershell.exe" -NoLogo -NoProfile -Command "$parts = [regex]::Split([IO.File]::ReadAllText($env:SM_BATCH), '(?m)^### POWERSHELL PAYLOAD ###\r?$'); if ($parts.Count -ne 2) { exit 1 }; & ([scriptblock]::Create($parts[1])); exit $LASTEXITCODE"
set "SM_RESULT=%errorlevel%"
if not defined SM_MODE pause
exit /b %SM_RESULT%
### POWERSHELL PAYLOAD ###
$ErrorActionPreference = 'Stop'
$expected = '8b895e417d0f456fe6171a5d41da9ff72e57f4dcffbafef4d07679db28712065'
$url = 'https://raw.githubusercontent.com/alter413/TG-session-manager-/release/SessionManager.zip'
$root = Join-Path $env:LOCALAPPDATA 'SessionManager'
$install = Join-Path $root ('app-' + $expected.Substring(0,16))
$python = Join-Path $install 'runtime\python.exe'
$manager = Join-Path $install 'manager.py'
$mode = $env:SM_MODE
$clock = [Diagnostics.Stopwatch]::StartNew()
$script:lastPaint = -1000
$script:samples = New-Object 'System.Collections.Generic.Queue[double]'
$script:finished = @()
$interactive = -not [Console]::IsOutputRedirected

function Draw($stage, [double]$fraction, $detail, [double]$rate = -1, [switch]$Force) {
    if (-not $Force -and ($clock.ElapsedMilliseconds - $script:lastPaint) -lt 95) { return }
    $script:lastPaint = $clock.ElapsedMilliseconds
    if (-not $interactive) {
        if ($Force) { Write-Host "$stage $detail" }
        return
    }
    try {
        if ([Console]::WindowWidth -lt 74 -or [Console]::WindowHeight -lt 17) {
            if ($Force) { Write-Host "$stage $detail" }
            return
        }
        if ($rate -ge 0) {
            $script:samples.Enqueue($rate)
            if ($script:samples.Count -gt 24) { [void]$script:samples.Dequeue() }
        }
        $peak = [Math]::Max(1, ($script:samples | Measure-Object -Maximum).Maximum)
        $graph = -join @($script:samples | ForEach-Object {
            '._-=+*#@'[[int][Math]::Floor(7 * $_ / $peak)]
        })
        $filled = [int][Math]::Floor(25 * [Math]::Max(0,[Math]::Min(1,$fraction)))
        $bar = ('#' * $filled) + ('.' * (25 - $filled))
        $right = @(
            'SESSION MANAGER  /  WINDOWS'
            ''
            $stage
            ('[{0}] {1,3}%' -f $bar, ([int](100*$fraction)))
            $detail
            ''
            ('Network  |{0,-24}|' -f $graph)
            ('Elapsed   {0:00.0}s' -f $clock.Elapsed.TotalSeconds)
            ''
        ) + $script:finished
        $angle = $clock.Elapsed.TotalSeconds * 2
        [Console]::SetCursorPosition(0,0)
        for ($row = 0; $row -le 12; $row++) {
            $y = ($row - 6) / 6.0
            $planet = -join $(for ($col = 0; $col -le 24; $col++) {
                $x = ($col - 12) / 12.0
                $disc = 1 - $x*$x - $y*$y
                if ($disc -lt 0) { ' '; continue }
                $z = [Math]::Sqrt($disc)
                $lon = [Math]::Atan2($x,$z) + $angle
                $surface = [Math]::Sin(4*$lon + $y*5) + 0.6*[Math]::Cos(7*$lon - $y*4)
                $light = 0.7*$z - 0.4*$x - 0.3*$y
                $shade = [int][Math]::Floor([Math]::Max(0,[Math]::Min(7,3+3*$light+1.1*$surface)))
                '.,:;+*#@'[$shade]
            })
            $label = if ($row -lt $right.Count) { [string]$right[$row] } else { '' }
            [Console]::ForegroundColor = 'Cyan'
            [Console]::Write($planet + '   ')
            [Console]::ForegroundColor = if ($row -ge 9) { 'Green' } else { 'White' }
            [Console]::WriteLine($label.PadRight(45))
        }
        [Console]::ResetColor()
    } catch [System.IO.IOException] {
        if ($Force) { Write-Host "$stage $detail" }
    } catch [System.ArgumentOutOfRangeException] {
        if ($Force) { Write-Host "$stage $detail" }
    }
}

function Complete($label) {
    $script:finished += "[OK] $label"
}

function Download($path) {
    Add-Type -AssemblyName System.Net.Http
    [Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12
    $http = New-Object Net.Http.HttpClient
    $http.Timeout = [TimeSpan]::FromSeconds(60)
    $cancel = New-Object Threading.CancellationTokenSource
    $cancel.CancelAfter(120000)
    $response = $source = $target = $null
    try {
        $request = $http.GetAsync($url,[Net.Http.HttpCompletionOption]::ResponseHeadersRead,$cancel.Token)
        while (-not $request.IsCompleted) {
            Draw 'Connecting to GitHub' 0 'Waiting for response'
            Start-Sleep -Milliseconds 65
        }
        $response = $request.GetAwaiter().GetResult()
        [void]$response.EnsureSuccessStatusCode()
        $total = $response.Content.Headers.ContentLength
        $source = $response.Content.ReadAsStreamAsync().GetAwaiter().GetResult()
        $target = [IO.File]::Create($path)
        $buffer = New-Object byte[] 65536
        $bytes = 0L
        $previous = 0L
        $sampleTime = $clock.Elapsed.TotalSeconds
        $speed = 0.0
        $progress = 0.0
        $status = "Waiting for archive data"
        do {
            $read = $source.ReadAsync($buffer,0,$buffer.Length,$cancel.Token)
            while (-not $read.IsCompleted) {
                Draw 'Downloading project' $progress $status $speed
                Start-Sleep -Milliseconds 35
            }
            $count = $read.GetAwaiter().GetResult()
            $target.Write($buffer,0,$count)
            $bytes += $count
            if ($bytes -gt 32MB) { throw 'Unexpected archive size.' }
            $progress = if ($total -gt 0) { $bytes / $total } else { 0.0 }
            $elapsed = $clock.Elapsed.TotalSeconds - $sampleTime
            if ($elapsed -ge 0.15) {
                $speed = ($bytes - $previous) / $elapsed / 1MB
                $previous = $bytes
                $sampleTime = $clock.Elapsed.TotalSeconds
            }
            $status = '{0:0.0} MiB  /  {1:0.00} MiB/s' -f ($bytes / 1MB), $speed
            Draw 'Downloading project' $progress $status $speed
        } while ($count -gt 0)
        if ($total -gt 0 -and $total -ne $bytes) { throw 'GitHub download was incomplete.' }
        Complete 'Archive downloaded'
    } finally {
        if ($target) { $target.Dispose() }
        if ($source) { $source.Dispose() }
        if ($response) { $response.Dispose() }
        $cancel.Dispose()
        $http.Dispose()
    }
}

$exitCode = 1
$stageDir = $null
$mutex = $null
$locked = $false
try {
    if (-not $mode) { $mode = 'start' }
    if ($mode -notin @('start','stop','setup','local')) { throw 'Usage: SessionManager.bat [start|stop|setup|local]' }
    if ($env:PROCESSOR_ARCHITECTURE -ne 'AMD64' -and $env:PROCESSOR_ARCHITEW6432 -ne 'AMD64') {
        throw 'This package requires Windows x64 (AMD64).'
    }
    if ($interactive) { Clear-Host }
    [void](New-Item -ItemType Directory -Force -Path $root)
    $mutex = New-Object Threading.Mutex($false, 'Local\SessionManagerInstaller')
    try { $locked = $mutex.WaitOne(0) } catch [Threading.AbandonedMutexException] { $locked = $true }
    if (-not $locked) { throw 'Another SessionManager installer is running.' }
    if (-not ((Test-Path -LiteralPath $python -PathType Leaf) -and
              (Test-Path -LiteralPath $manager -PathType Leaf))) {
        if ($mode -eq 'stop') { throw 'Run the installer before using stop.' }
        $stageDir = Join-Path $root ('install-' + [Guid]::NewGuid().ToString('N'))
        [void](New-Item -ItemType Directory -Path $stageDir)
        $archive = Join-Path $stageDir 'project.zip'
        if ($mode -eq 'local') {
            $archive = Join-Path (Split-Path -LiteralPath $env:SM_BATCH) 'SessionManager.zip'
            if (-not (Test-Path -LiteralPath $archive -PathType Leaf)) { throw 'Place SessionManager.zip beside this BAT file.' }
            Complete 'Local archive opened'
        } else {
            Draw 'Connecting to GitHub' 0 'Preparing download' -Force
            Download $archive
        }
        Draw 'Verifying archive' 0.5 'SHA-256' -Force
        if ((Get-FileHash -LiteralPath $archive -Algorithm SHA256).Hash -ne $expected) {
            throw 'Archive SHA-256 does not match this installer.'
        }
        Complete 'SHA-256 verified'
        Add-Type -AssemblyName System.IO.Compression.FileSystem
        $unpacked = Join-Path $stageDir 'payload'
        $zip = [IO.Compression.ZipFile]::OpenRead($archive)
        try {
            $index = 0
            foreach ($entry in $zip.Entries) {
                $destination = [IO.Path]::GetFullPath((Join-Path $unpacked $entry.FullName))
                $prefix = $unpacked + [IO.Path]::DirectorySeparatorChar
                if (-not $destination.StartsWith($prefix,[StringComparison]::OrdinalIgnoreCase)) {
                    throw 'Invalid path inside archive.'
                }
                [void][IO.Directory]::CreateDirectory([IO.Path]::GetDirectoryName($destination))
                [IO.Compression.ZipFileExtensions]::ExtractToFile($entry,$destination)
                $index++
                Draw 'Extracting project' ($index / $zip.Entries.Count) "$index of $($zip.Entries.Count) files"
            }
        } finally { $zip.Dispose() }
        if (Test-Path -LiteralPath $install) { throw "Incomplete installation directory exists: $install" }
        [IO.Directory]::Move($unpacked,$install)
        Complete 'Project extracted'
    } else {
        Complete 'Installed files located'
    }
    Draw 'Installer complete' 1 'Opening SessionManager' -Force
    $mutex.ReleaseMutex()
    $locked = $false
    if ($mode -eq 'local') { $mode = 'start' }
    & $python -B $manager $mode
    $exitCode = $LASTEXITCODE
} catch {
    [Console]::ResetColor()
    [Console]::Error.WriteLine($_.Exception.Message)
    [Console]::Error.WriteLine('Project archive: ' + $url)
} finally {
    if ($stageDir -and (Test-Path -LiteralPath $stageDir)) {
        Remove-Item -LiteralPath $stageDir -Recurse -Force -ErrorAction SilentlyContinue
    }
    if ($locked) { $mutex.ReleaseMutex() }
    if ($mutex) { $mutex.Dispose() }
}
exit $exitCode
