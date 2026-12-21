$ErrorActionPreference = 'Stop'
# Keep the system SDK intact. Only expose the compatible D8 to AIR.
$root = Join-Path $env:LOCALAPPDATA 'BVN\air-sdk33'
foreach ($part in 'build-tools\33.0.2', 'platforms', 'platform-tools') {
    $source = (Get-Item -LiteralPath (Join-Path $env:ANDROID_SDK $part)).FullName
    $link = Join-Path $root $part
    if (Test-Path -LiteralPath $link) {
        if ((Get-Item -LiteralPath $link).Target -notcontains $source) {
            throw "Unexpected SDK link at $link. Expected $source."
        }
    } else {
        New-Item -Type Directory -Path (Split-Path $link) -Force | Out-Null
        New-Item -Type Junction -Path $link -Target $source | Out-Null
    }
}
