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
$expected = '3a0d7c4494dc997af7e35884ead9f89ac29027be80d4e1f022a55788a4da06e3'
$url = 'https://raw.githubusercontent.com/alter413/TG-session-manager-/2383a6027c09dc273d8ff61ae0719dd5d4b223d3/SessionManager.zip'
$root = Join-Path $env:LOCALAPPDATA 'SessionManager'
$install = Join-Path $root ('app-' + $expected.Substring(0,16))
$python = Join-Path $install 'runtime\python.exe'
$manager = Join-Path $install 'manager.py'
$mode = $env:SM_MODE
$clock = [Diagnostics.Stopwatch]::StartNew()
$script:lastPaint = -1000
$script:samples = New-Object 'System.Collections.Generic.Queue[double]'
$script:finished = @()
$script:lookup = $null
$script:location = $null
$script:locationAt = 0.0
$script:locationLabel = 'Estimating IP location'
$interactive = -not [Console]::IsOutputRedirected -and -not [Console]::IsInputRedirected
$screenTop = 0

function Draw($stage, [double]$fraction, $detail, [switch]$Force) {
    if ($script:lookup -and $script:lookup.IsCompleted) {
        try {
            $geo = $script:lookup.GetAwaiter().GetResult() | ConvertFrom-Json
            if ($geo.success -and $null -ne $geo.latitude -and $null -ne $geo.longitude -and
                [Math]::Abs($geo.latitude) -le 90 -and [Math]::Abs($geo.longitude) -le 180) {
                $script:location = $geo
                $script:locationAt = $clock.Elapsed.TotalSeconds
                $script:locationLabel = 'o  Approx. IP location'
            } else { $script:locationLabel = 'IP location unavailable' }
        } catch { $script:locationLabel = 'IP location unavailable' }
        $script:lookup = $null
    }
    if (-not $Force -and ($clock.ElapsedMilliseconds - $script:lastPaint) -lt 95) { return }
    $script:lastPaint = $clock.ElapsedMilliseconds
    if (-not $interactive) {
        if ($Force) { Write-Host "$stage $detail" }
        return
    }
    try {
        if ([Console]::WindowWidth -lt 62 -or [Console]::WindowHeight -lt 16 -or
            [Console]::WindowTop -ne $screenTop) {
            if ($Force) { Write-Host "$stage $detail" }
            return
        }
        $peak = [Math]::Max(1.0, ($script:samples | Measure-Object -Maximum).Maximum)
        $graph = -join @($script:samples | ForEach-Object {
            '._-=+*#@'[[int][Math]::Floor(7 * $_ / $peak)]
        })
        if ($fraction -lt 0) {
            $start = [int][Math]::Floor($clock.Elapsed.TotalSeconds * 14) % 21
            $progress = '[{0}{1}{2}]' -f ('.' * $start), '#####', ('.' * (20 - $start))
        } else {
            $fraction = [Math]::Max(0.0, [Math]::Min(1.0, $fraction))
            $percent = [Math]::Floor(100 * $fraction)
            $filled = [int][Math]::Floor(25 * $fraction)
            $progress = '[{0}{1}] {2,3}%' -f ('#' * $filled), ('.' * (25 - $filled)), $percent
        }
        $right = @(
            '  __/>    SESSION MANAGER'
            ''
            $stage
            $progress
            $detail
            ('Network |{0,-24}|' -f $graph)
            ('Elapsed  {0:00.0}s' -f $clock.Elapsed.TotalSeconds)
            $script:locationLabel
            ''
        ) + $script:finished
        $angle = $clock.Elapsed.TotalSeconds * 1.15
        $markerCol = $markerRow = -1
        if ($script:location) {
            $latitude = $script:location.latitude * [Math]::PI / 180
            $angle = $script:location.longitude * [Math]::PI / 180 +
                ($clock.Elapsed.TotalSeconds - $script:locationAt) * 1.15
            $longitude = $script:location.longitude * [Math]::PI / 180 - $angle
            if ([Math]::Cos($longitude) -ge 0) {
                $markerCol = [int](12 + 11 * [Math]::Cos($latitude) * [Math]::Sin($longitude))
                $markerRow = [int](6 - 6 * [Math]::Sin($latitude))
            }
        }
        $lineWidth = [Math]::Min(54, [Console]::WindowWidth - 29)
        for ($row = 0; $row -le 12; $row++) {
            [Console]::SetCursorPosition(0, $screenTop + $row)
            $y = ($row - 6) / 6.0
            $planet = -join $(for ($col = 0; $col -le 24; $col++) {
                if ($row -eq $markerRow -and $col -eq $markerCol) { 'o'; continue }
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
            [Console]::ForegroundColor = 'White'
            [Console]::BackgroundColor = 'Black'
            if ($row -eq $markerRow -and $markerCol -ge 0) {
                [Console]::Write($planet.Substring(0, $markerCol))
                [Console]::ForegroundColor = 'Black'
                [Console]::BackgroundColor = 'White'
                [Console]::Write('o')
                [Console]::ForegroundColor = 'White'
                [Console]::BackgroundColor = 'Black'
                [Console]::Write($planet.Substring($markerCol + 1) + '   ')
            } else { [Console]::Write($planet + '   ') }
            [Console]::ResetColor()
            [Console]::ForegroundColor = if ($row -eq 0) { 'Cyan' } elseif ($row -ge 9) { 'Green' } else { 'White' }
            [Console]::Write($label.PadRight($lineWidth).Substring(0,$lineWidth))
        }
        [Console]::ResetColor()
        [Console]::SetCursorPosition(0, $screenTop + 14)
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
            Draw 'Connecting to GitHub' -1 'Waiting for response'
            Start-Sleep -Milliseconds 65
        }
        $response = $request.GetAwaiter().GetResult()
        [void]$response.EnsureSuccessStatusCode()
        $total = $response.Content.Headers.ContentLength
        if ($total -gt 32MB) { throw 'Unexpected archive size.' }
        $source = $response.Content.ReadAsStreamAsync().GetAwaiter().GetResult()
        $target = [IO.FileStream]::new($path, [IO.FileMode]::CreateNew, [IO.FileAccess]::Write,
                                      [IO.FileShare]::Read, 65536, $true)
        $previous = 0L
        $sampleTime = $clock.Elapsed.TotalSeconds
        $speed = 0.0
        $copy = $source.CopyToAsync($target, 65536, $cancel.Token)
        while (-not $copy.IsCompleted) {
            if ($cancel.IsCancellationRequested) { throw 'Timed out downloading the archive.' }
            $bytes = [IO.FileInfo]::new($path).Length
            if ($bytes -gt 32MB) { throw 'Unexpected archive size.' }
            $progress = if ($total -gt 0) { $bytes / $total } else { -1.0 }
            $elapsed = $clock.Elapsed.TotalSeconds - $sampleTime
            if ($elapsed -ge 0.15) {
                $speed = ($bytes - $previous) / $elapsed / 1MB
                $script:samples.Enqueue($speed)
                if ($script:samples.Count -gt 24) { [void]$script:samples.Dequeue() }
                $previous = $bytes
                $sampleTime = $clock.Elapsed.TotalSeconds
            }
            $status = if ($total -gt 0) {
                '{0:0.0}/{1:0.0} MiB | {2:0.00} MiB/s' -f ($bytes / 1MB), ($total / 1MB), $speed
            } else { '{0:0.0} MiB | {1:0.00} MiB/s' -f ($bytes / 1MB), $speed }
            Draw 'Downloading project' $progress $status
            Start-Sleep -Milliseconds 65
        }
        $copy.GetAwaiter().GetResult()
        $target.Flush()
        $bytes = $target.Length
        if ($bytes -gt 32MB) { throw 'Unexpected archive size.' }
        if ($total -gt 0 -and $total -ne $bytes) { throw 'GitHub download was incomplete.' }
        Complete 'Archive downloaded'
        Draw 'Download complete' 1 ('{0:0.0} MiB received' -f ($bytes / 1MB)) -Force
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
$geoClient = $null
$locked = $false
try {
    if (-not $mode) { $mode = 'start' }
    if ($mode -notin @('start','stop','setup','local')) { throw 'Usage: SessionManager.bat [start|stop|setup|local]' }
    if ($env:PROCESSOR_ARCHITECTURE -ne 'AMD64' -and $env:PROCESSOR_ARCHITEW6432 -ne 'AMD64') {
        throw 'This package requires Windows x64 (AMD64).'
    }
    if ($interactive) { Clear-Host; $screenTop = [Console]::WindowTop }
    [void](New-Item -ItemType Directory -Force -Path $root)
    $mutex = New-Object Threading.Mutex($false, 'Local\SessionManagerInstaller')
    try { $locked = $mutex.WaitOne(0) } catch [Threading.AbandonedMutexException] { $locked = $true }
    if (-not $locked) { throw 'Another SessionManager installer is running.' }
    if (-not ((Test-Path -LiteralPath $python -PathType Leaf) -and
              (Test-Path -LiteralPath $manager -PathType Leaf))) {
        if ($mode -eq 'stop') { throw 'Run the installer before using stop.' }
        if ($interactive -and $env:SM_NO_GEO -ne '1') {
            Add-Type -AssemblyName System.Net.Http
            [Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12
            $geoClient = New-Object Net.Http.HttpClient
            $geoClient.Timeout = [TimeSpan]::FromSeconds(3)
            $script:lookup = $geoClient.GetStringAsync('https://ipwho.is/?fields=success,latitude,longitude')
        } else { $script:locationLabel = 'IP location off' }
        $stageDir = Join-Path $root ('install-' + [Guid]::NewGuid().ToString('N'))
        [void](New-Item -ItemType Directory -Path $stageDir)
        $archive = Join-Path $stageDir 'project.zip'
        if ($mode -eq 'local') {
            $archive = Join-Path (Split-Path -LiteralPath $env:SM_BATCH) 'SessionManager.zip'
            if (-not (Test-Path -LiteralPath $archive -PathType Leaf)) { throw 'Place SessionManager.zip beside this BAT file.' }
            Complete 'Local archive opened'
        } else {
            Draw 'Connecting to GitHub' -1 'Preparing download' -Force
            Download $archive
        }
        Draw 'Verifying archive' -1 'SHA-256' -Force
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
                if ($entry.Name) {
                    [void][IO.Directory]::CreateDirectory([IO.Path]::GetDirectoryName($destination))
                    [IO.Compression.ZipFileExtensions]::ExtractToFile($entry,$destination)
                } else { [void][IO.Directory]::CreateDirectory($destination) }
                $index++
                Draw 'Extracting project' ($index / $zip.Entries.Count) "$index of $($zip.Entries.Count) files"
            }
        } finally { $zip.Dispose() }
        if (Test-Path -LiteralPath $install) { throw "Incomplete installation directory exists: $install" }
        if (Test-Path -LiteralPath (Join-Path $root 'manager.lock')) {
            Draw 'Updating SessionManager' -1 'Stopping the previous monitor' -Force
            & (Join-Path $unpacked 'runtime\python.exe') -B (Join-Path $unpacked 'manager.py') stop
            if ($LASTEXITCODE -ne 0) { throw 'The previous monitor did not stop. Run stop and try again.' }
        }
        [IO.Directory]::Move($unpacked,$install)
        Complete 'Project extracted'
    } else {
        Complete 'Installed files located'
        $script:locationLabel = ''
    }
    if ($script:lookup) {
        while ($script:lookup -and -not $script:lookup.IsCompleted) {
            Draw 'Finishing installation' 1 'Estimating IP location'
            Start-Sleep -Milliseconds 65
        }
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
        $resolvedStage = (Resolve-Path -LiteralPath $stageDir).ProviderPath
        if ([IO.Path]::GetDirectoryName($resolvedStage) -eq [IO.Path]::GetFullPath($root) -and
            [IO.Path]::GetFileName($resolvedStage) -match '^install-[0-9a-f]{32}$') {
            Remove-Item -LiteralPath $resolvedStage -Recurse -Force -ErrorAction SilentlyContinue
        }
    }
    if ($geoClient) { $geoClient.Dispose() }
    if ($locked) { $mutex.ReleaseMutex() }
    if ($mutex) { $mutex.Dispose() }
}
exit $exitCode
