<#
.SYNOPSIS
  Watchdog: if explorer.exe handle count or working set blows up, recycle it
  before desktop/taskbar go blank. Safe to run every few minutes via Task Scheduler.

  Thresholds (defaults):
    Handles  > 80_000
    Working set > 2.5 GB

  Does not touch rclone, Docker, Jellyfin, qBittorrent, etc.
#>
param(
    [int]$MaxHandles = 80000,
    [double]$MaxWorkingSetGB = 2.5,
    [switch]$Force
)

$ErrorActionPreference = 'Continue'
$LogDir = 'C:\Users\c\Scripts\ExplorerGuard'
$Log = Join-Path $LogDir 'guard.log'
$State = Join-Path $LogDir 'last-restart.txt'

function Write-Log([string]$msg) {
    $line = "[{0}] {1}" -f (Get-Date -Format 'yyyy-MM-dd HH:mm:ss'), $msg
    try { Add-Content -Path $Log -Value $line -ErrorAction SilentlyContinue } catch {}
}

# Rotate log if > 2 MB
try {
    if ((Test-Path $Log) -and ((Get-Item $Log).Length -gt 2MB)) {
        Move-Item $Log ($Log + '.old') -Force
    }
} catch {}

$procs = @(Get-Process explorer -ErrorAction SilentlyContinue)
if ($procs.Count -eq 0) {
    Write-Log 'No explorer process — starting shell'
    Start-Process explorer
    exit 0
}

# Pick the hungriest explorer (desktop shell is usually largest)
$p = $procs | Sort-Object WorkingSet64 -Descending | Select-Object -First 1
$handles = $p.Handles
$wsGB = [math]::Round($p.WS / 1GB, 3)
$pmGB = [math]::Round($p.PrivateMemorySize64 / 1GB, 3)

$bad = $Force -or ($handles -gt $MaxHandles) -or ($wsGB -gt $MaxWorkingSetGB)

if (-not $bad) {
    # Quiet health sample every run (short line)
    Write-Log ("OK PID={0} Handles={1} WS={2}GB PM={3}GB" -f $p.Id, $handles, $wsGB, $pmGB)
    exit 0
}

# Avoid thrashing: don't restart more than once per 5 minutes unless -Force
if (-not $Force -and (Test-Path $State)) {
    try {
        $last = Get-Content $State -ErrorAction Stop | Select-Object -First 1
        $lastDt = [datetime]::Parse($last)
        if ((Get-Date) - $lastDt -lt [timespan]::FromMinutes(5)) {
            Write-Log ("SKIP restart (cooldown) PID={0} Handles={1} WS={2}GB" -f $p.Id, $handles, $wsGB)
            exit 0
        }
    } catch {}
}

Write-Log ("RESTART explorer PID={0} Handles={1} WS={2}GB PM={3}GB (limits H>{4} WS>{5}GB)" -f `
    $p.Id, $handles, $wsGB, $pmGB, $MaxHandles, $MaxWorkingSetGB)

# Kill all explorer instances then relaunch desktop shell
Get-Process explorer -ErrorAction SilentlyContinue | Stop-Process -Force
Start-Sleep -Seconds 2
if (-not (Get-Process explorer -ErrorAction SilentlyContinue)) {
    Start-Process explorer
}
Start-Sleep -Seconds 2

$np = Get-Process explorer -ErrorAction SilentlyContinue | Select-Object -First 1
if ($np) {
    Write-Log ("Restarted OK new PID={0} Handles={1} WS_MB={2:N0}" -f $np.Id, $np.Handles, ($np.WS/1MB))
    Set-Content -Path $State -Value (Get-Date -Format 'o')
} else {
    Write-Log 'ERROR: explorer failed to restart'
    Start-Process explorer
    exit 1
}
