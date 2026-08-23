# PetGPT one-click Windows launcher.
# Starts the QQ/NapCat prerequisite first, then launches PetGPT.

Set-StrictMode -Version Latest
$ErrorActionPreference = "Stop"

$PetGptRoot = (Resolve-Path (Join-Path $PSScriptRoot "..") -ErrorAction Stop).Path
$WorkspaceRoot = (Resolve-Path (Join-Path $PetGptRoot "..\..") -ErrorAction Stop).Path
$QqMcpRoot = if ($env:PETGPT_QQMCP_ROOT) {
    $env:PETGPT_QQMCP_ROOT
} else {
    Join-Path $WorkspaceRoot "qqmcp\Amadeus-QQ-MCP-main\Amadeus-QQ-MCP-main"
}
$NapCatStartScript = Join-Path $QqMcpRoot "scripts\start-docker-windows.ps1"
$LogDir = Join-Path $env:LOCALAPPDATA "PetGPTLauncher"
$LogFile = Join-Path $LogDir "launcher.log"

New-Item -ItemType Directory -Path $LogDir -Force | Out-Null

function Write-LauncherLog {
    param([string]$Message)
    $line = "[{0}] {1}" -f (Get-Date -Format "yyyy-MM-dd HH:mm:ss"), $Message
    Add-Content -Path $LogFile -Value $line -Encoding UTF8
    Write-Host $Message
}

function Resolve-PetGptExe {
    $candidates = @(
        (Join-Path $env:LOCALAPPDATA "Programs\PetGPT\PetGPT.exe"),
        (Join-Path $env:ProgramFiles "PetGPT\PetGPT.exe"),
        (Join-Path ${env:ProgramFiles(x86)} "PetGPT\PetGPT.exe"),
        (Join-Path $PetGptRoot "src-tauri\target\release\petgpt.exe"),
        (Join-Path $PetGptRoot "src-tauri\target\release\PetGPT.exe")
    )

    foreach ($candidate in $candidates) {
        if ($candidate -and (Test-Path $candidate)) {
            return $candidate
        }
    }

    return $null
}

Write-LauncherLog "Starting PetGPT stack..."

if (-not (Test-Path $NapCatStartScript)) {
    throw "NapCat startup script not found: $NapCatStartScript"
}

Write-LauncherLog "Starting NapCat/Docker prerequisite..."
& $NapCatStartScript
if ($LASTEXITCODE -ne 0) {
    throw "NapCat startup script failed with exit code $LASTEXITCODE"
}

$petGptExe = Resolve-PetGptExe
if ($petGptExe) {
    Write-LauncherLog "Launching PetGPT executable: $petGptExe"
    Start-Process -FilePath $petGptExe -WorkingDirectory (Split-Path $petGptExe -Parent)
    Write-LauncherLog "PetGPT launched."
    exit 0
}

Write-LauncherLog "No installed/release PetGPT executable found. Falling back to development startup."
$devArgs = @(
    "-NoExit",
    "-NoProfile",
    "-ExecutionPolicy", "Bypass",
    "-Command",
    "Set-Location '$PetGptRoot'; npm run tauri:dev:win"
)
Start-Process -FilePath "powershell.exe" -ArgumentList $devArgs -WorkingDirectory $PetGptRoot
Write-LauncherLog "PetGPT development startup launched."
