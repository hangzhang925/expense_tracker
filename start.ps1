$ErrorActionPreference = "Stop"

$root = Split-Path -Parent $MyInvocation.MyCommand.Path
$frontend = Join-Path $root "frontend"
$railsPidFile = Join-Path $root "tmp\pids\server.pid"

if (-not (Test-Path $frontend)) {
  throw "frontend directory not found at $frontend"
}

if (-not (Test-Path (Join-Path $frontend "node_modules"))) {
  throw "Frontend dependencies are missing. Run 'cd frontend; npm install' first."
}

if (Test-Path $railsPidFile) {
  Remove-Item $railsPidFile -Force -ErrorAction SilentlyContinue
}

$railsCommand = "Set-Location '$root'; bundle exec bin/rails server -b 127.0.0.1 -p 3000"
$viteCommand = "Set-Location '$frontend'; npm run dev"

Write-Host "Starting Rails API on http://127.0.0.1:3000"
$railsProcess = Start-Process powershell -ArgumentList "-NoExit", "-Command", $railsCommand -PassThru

Write-Host "Starting Vite frontend on http://127.0.0.1:5173"
$viteProcess = Start-Process powershell -ArgumentList "-NoExit", "-Command", $viteCommand -PassThru

Write-Host ""
Write-Host "Started processes:"
Write-Host "Rails PID: $($railsProcess.Id)"
Write-Host "Vite PID:  $($viteProcess.Id)"
Write-Host ""
Write-Host "Close those PowerShell windows or stop the processes to shut them down."
