$ErrorActionPreference = 'Stop'

$tag = '1.6.47'
$base = "https://raw.githubusercontent.com/nono303/memcached/$tag/libevent-2.1/x64"
$dir = 'C:\memcached'

# Don't start another instance if Memcached is already listening.
$client = [System.Net.Sockets.TcpClient]::new()
try {
    $client.Connect('127.0.0.1', 11211)
    Write-Host 'Memcached is already running.'
    return
}
catch {
    $client.Dispose()
}

New-Item -ItemType Directory -Path $dir -Force | Out-Null

$files = @(
    'memcached.exe',
    'cygwin1.dll',
    'cygcrypto-3.dll',
    'cygssl-3.dll',
    'cygz.dll',
    'cygevent-2-1-7.dll',
    'cygevent_core-2-1-7.dll',
    'cygevent_extra-2-1-7.dll',
    'cygevent_openssl-2-1-7.dll',
    'cygevent_pthreads-2-1-7.dll'
)

foreach ($file in $files) {
    $path = Join-Path $dir $file

    if (-not (Test-Path $path)) {
        Invoke-WebRequest -Uri "$base/$file" `
            -OutFile $path -UseBasicParsing
    }
}

$process = Start-Process `
    -FilePath "$dir\memcached.exe" `
    -WorkingDirectory $dir `
    -WindowStyle Hidden `
    -PassThru

# Wait for the service to become available.
$ready = $false

for ($i = 0; $i -lt 20; $i++) {
    Start-Sleep -Milliseconds 500

    if ($process.HasExited) {
        throw 'Memcached exited unexpectedly.'
    }

    $client = [System.Net.Sockets.TcpClient]::new()

    try {
        $client.Connect('127.0.0.1', 11211)
        $ready = $true
        break
    }
    catch {
        # Keep waiting.
    }
    finally {
        $client.Dispose()
    }
}

if (-not $ready) {
    throw 'Memcached failed to start on port 11211.'
}

Write-Host "Memcached started (PID $($process.Id))."
