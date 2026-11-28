# Простой веб-сервер для папки с программой. Остановить: закрыть окно или Ctrl+C.
param([int]$Port = 8000)
$root = Split-Path -Parent $MyInvocation.MyCommand.Path
$types = @{ '.html'='text/html; charset=utf-8'; '.js'='text/javascript'; '.mjs'='text/javascript'; '.css'='text/css';
            '.json'='application/json'; '.png'='image/png'; '.jpg'='image/jpeg'; '.svg'='image/svg+xml'; '.ico'='image/x-icon' }
$listener = [System.Net.Sockets.TcpListener]::new([System.Net.IPAddress]::Any, $Port)
$listener.Start()
$ips = (Get-NetIPAddress -AddressFamily IPv4 -ErrorAction SilentlyContinue | Where-Object { $_.IPAddress -notlike '127.*' -and $_.IPAddress -notlike '169.254.*' }).IPAddress
Write-Host ""
Write-Host "Программа запущена." -ForegroundColor Green
Write-Host "  На этом компьютере:  http://localhost:$Port"
foreach ($ip in $ips) { Write-Host "  С iPhone (та же Wi-Fi сеть):  http://${ip}:$Port" }
Write-Host "Не закрывайте это окно, пока пользуетесь программой."
Write-Host ""
try {
  while ($true) {
    $client = $listener.AcceptTcpClient()
    try {
      $stream = $client.GetStream()
      $reader = [System.IO.StreamReader]::new($stream)
      $line = $reader.ReadLine()
      while (($h = $reader.ReadLine()) -ne $null -and $h -ne '') { }
      $path = '/'
      if ($line -match '^[A-Z]+ (\S+)') { $path = [Uri]::UnescapeDataString(($Matches[1] -split '\?')[0]) }
      if ($path -eq '/') { $path = '/index.html' }
      $file = [System.IO.Path]::GetFullPath((Join-Path $root $path.TrimStart('/')))
      if ($file.StartsWith($root) -and (Test-Path $file -PathType Leaf)) {
        $body = [System.IO.File]::ReadAllBytes($file)
        $ct = $types[[System.IO.Path]::GetExtension($file).ToLower()]; if (-not $ct) { $ct = 'application/octet-stream' }
        $status = '200 OK'
      } else {
        $body = [System.Text.Encoding]::UTF8.GetBytes('Not found'); $ct = 'text/plain'; $status = '404 Not Found'
      }
      $head = "HTTP/1.1 $status`r`nContent-Type: $ct`r`nContent-Length: $($body.Length)`r`nCache-Control: no-cache`r`nConnection: close`r`n`r`n"
      $hb = [System.Text.Encoding]::ASCII.GetBytes($head)
      $stream.Write($hb, 0, $hb.Length); $stream.Write($body, 0, $body.Length); $stream.Flush()
      Write-Host "$(Get-Date -Format HH:mm:ss) $status $path"
    } catch { } finally { $client.Close() }
  }
} finally { $listener.Stop() }
