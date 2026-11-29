param(
    [string]$AddOnsPath = 'C:\Program Files (x86)\World of Warcraft\_forever_\Interface\AddOns'
)
$ErrorActionPreference = 'Stop'
Push-Location $PSScriptRoot
try {
    python scripts/test.py
    if ($LASTEXITCODE -ne 0) { throw 'Tests failed; installation stopped.' }
    python scripts/package.py
    if ($LASTEXITCODE -ne 0) { throw 'Package validation failed; installation stopped.' }
    $toc = Get-Content -LiteralPath (Join-Path $PSScriptRoot 'Converse.toc')
    $versionLine = $toc | Where-Object { $_ -match '^## Version:' }
    $version = ($versionLine -replace '^## Version:\s*', '').Trim()
    $zip = Join-Path $PSScriptRoot "releases\Converse-$version.zip"
    $root = [IO.Path]::GetFullPath($AddOnsPath)
    if (-not (Test-Path -LiteralPath $root -PathType Container)) { throw "AddOns folder does not exist: $root" }
    $destination = [IO.Path]::GetFullPath((Join-Path $root 'Converse'))
    if ([IO.Path]::GetDirectoryName($destination) -ne $root.TrimEnd('\')) { throw 'Invalid install destination.' }
    $stage = Join-Path $PSScriptRoot ('releases\install-' + [guid]::NewGuid().ToString('N'))
    Expand-Archive -LiteralPath $zip -DestinationPath $stage
    if (Test-Path -LiteralPath $destination) {
        $backup = Join-Path $PSScriptRoot ('backups\Converse-' + (Get-Date -Format 'yyyyMMdd-HHmmss-fff'))
        New-Item -ItemType Directory -Path $backup -Force | Out-Null
        Copy-Item -LiteralPath $destination -Destination $backup -Recurse
        Write-Output "Existing installation backed up: $backup"
    }
    New-Item -ItemType Directory -Path $destination -Force | Out-Null
    $source = Join-Path $stage 'Converse'
    foreach ($file in Get-ChildItem -LiteralPath $source -Recurse -File) {
        $relative = $file.FullName.Substring($source.Length + 1)
        $target = Join-Path $destination $relative
        New-Item -ItemType Directory -Path (Split-Path -Parent $target) -Force | Out-Null
        Copy-Item -LiteralPath $file.FullName -Destination $target -Force
        if ((Get-FileHash -LiteralPath $file.FullName).Hash -ne (Get-FileHash -LiteralPath $target).Hash) {
            throw "Installed file differs: $relative"
        }
    }
    Write-Output "Installed and byte-verified Converse $version at $destination"
    Write-Output 'Enable Converse at character selection, then type /converse. In-game behavior still needs the smoke test.'
} finally {
    Pop-Location
}
