#Requires -Version 5.1
[CmdletBinding()]
param(
    [string] $FirefoxDir,
    [switch] $Undo
)

$ErrorActionPreference = 'Stop'

if ($env:OS -ne 'Windows_NT') {
    throw 'This script is for Firefox desktop on Windows.'
}

if (-not $FirefoxDir) {
    $basePaths = @(
        $env:ProgramW6432
        $env:ProgramFiles
        [Environment]::GetEnvironmentVariable('ProgramFiles(x86)')
        $env:LOCALAPPDATA
    )
    $installs = @(
        $basePaths | Where-Object { $_ } |
            ForEach-Object { Join-Path $_ 'Mozilla Firefox' } |
            Select-Object -Unique | Where-Object {
                Test-Path -LiteralPath (Join-Path $_ 'firefox.exe') -PathType Leaf
            }
    )
    if ($installs.Count -ne 1) {
        throw 'Could not select one Firefox installation. Pass -FirefoxDir with the folder containing firefox.exe.'
    }
    $FirefoxDir = $installs[0]
}

$FirefoxDir = (Resolve-Path -LiteralPath $FirefoxDir).ProviderPath
$prefDir = Join-Path $FirefoxDir 'defaults\pref'
if (-not (Test-Path -LiteralPath (Join-Path $FirefoxDir 'firefox.exe') -PathType Leaf) -or
    -not (Test-Path -LiteralPath $prefDir -PathType Container)) {
    throw "Expected firefox.exe and a defaults\pref folder in '$FirefoxDir'."
}

$loader = Join-Path $prefDir 'disable-nova.js'
$config = Join-Path $FirefoxDir 'disable-nova.cfg'
$loaderText = @'
// Load the local Firefox appearance preference at startup.
pref("general.config.filename", "disable-nova.cfg");
pref("general.config.obscure_value", 0);
'@
$configText = @'
//
unlockPref("browser.nova.enabled");
pref("browser.nova.enabled", false);
unlockPref("browser.newtabpage.activity-stream.nova.enabled");
pref("browser.newtabpage.activity-stream.nova.enabled", false);
pref("pdfjs.enableNova", false);
'@

function Assert-ManagedFile([string] $Path, [string] $Expected) {
    if (-not (Test-Path -LiteralPath $Path)) {
        return
    }
    $item = Get-Item -LiteralPath $Path -Force
    if ($item.PSIsContainer -or ($item.Attributes -band [IO.FileAttributes]::ReparsePoint)) {
        throw "Expected a regular file at '$Path'."
    }
    $actualText = [IO.File]::ReadAllText($Path) -replace '\r?\n', [Environment]::NewLine
    $expectedText = $Expected -replace '\r?\n', [Environment]::NewLine
    if ($actualText.TrimEnd() -cne $expectedText.TrimEnd()) {
        throw "Existing file differs from this fix: '$Path'."
    }
}

function Add-ManagedFile([string] $Path, [string] $Content) {
    if (Test-Path -LiteralPath $Path) {
        return
    }
    $staged = Join-Path (Split-Path -Parent $Path) ([guid]::NewGuid().ToString('N') + '.tmp')
    try {
        $windowsText = $Content -replace '\r?\n', [Environment]::NewLine
        [IO.File]::WriteAllText($staged, $windowsText + [Environment]::NewLine, [Text.Encoding]::ASCII)
        [IO.File]::Move($staged, $Path)
    } finally {
        if (Test-Path -LiteralPath $staged) {
            Remove-Item -LiteralPath $staged
        }
    }
}

try {
    Assert-ManagedFile $loader $loaderText
    Assert-ManagedFile $config $configText

    if ($Undo) {
        foreach ($path in @($loader, $config)) {
            if (Test-Path -LiteralPath $path) {
                Remove-Item -LiteralPath $path
            }
        }
        Write-Output "AutoConfig fix removed from '$FirefoxDir'. Fully quit and reopen Firefox."
    } else {
        $otherLoaders = Get-ChildItem -LiteralPath $prefDir -Filter '*.js' -File -Force |
            Where-Object { $_.FullName -ne $loader } |
            Select-String -SimpleMatch 'general.config.filename' -List
        if ($otherLoaders) {
            throw "Existing Firefox AutoConfig loader: $($otherLoaders.Path -join ', ')."
        }
        Add-ManagedFile $config $configText
        Add-ManagedFile $loader $loaderText
        Write-Output "AutoConfig fix installed in '$FirefoxDir'. Fully quit and reopen Firefox."
    }
} catch [UnauthorizedAccessException] {
    throw "Windows denied access to '$FirefoxDir'. Open PowerShell as Administrator and try again."
}
