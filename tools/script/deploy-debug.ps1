param(
    [ValidateSet('min','full','restore')][string]$Mode,
    [string]$Target
)
$ErrorActionPreference = 'Stop'
$test = Join-Path $PSScriptRoot '..\Test'
$adb = Join-Path $PSScriptRoot '..\platform-tools\adb.exe'
if (!(Test-Path $adb)) { $adb = (Get-Command adb.exe).Source }
$app = ([xml](Get-Content "$test\application.xml" -Raw -Encoding UTF8)).application.id
if ($app -notmatch '^[\w.-]+$') { throw 'Invalid application ID' }
$package = "air.$app"
$root = "/storage/emulated/0/Android/media/$package/BVN"

$online = @(& $adb devices -l | ForEach-Object {
    if ($_ -match '^(\S+)\s+device\s') { $Matches[1] }
})
if ($LASTEXITCODE) { throw 'Cannot list ADB devices' }
if (!$Target) {
    if (!$online.Count) {
        if ($Mode -eq 'restore') { throw 'No online device' }
        Write-Warning 'No online device. APK built only.'
        exit 0
    }
    for ($i=0; $i -lt $online.Count; $i++) {
        $model = & $adb -s $online[$i] shell getprop ro.product.model
        Write-Host "[$($i+1)] $model ($($online[$i]))"
    }
    $choice = Read-Host 'Select device number (Enter to skip)'
    if (!$choice) { exit 0 }
    if ($choice -notmatch '^[1-9]\d*$' -or [int]$choice -gt $online.Count) { throw 'Invalid selection' }
    $Target = $online[[int]$choice-1]
}
if ($online -cnotcontains $Target) { throw 'Selected device is not online' }

function Invoke-Device {
    & $adb -s $Target @args
    if ($LASTEXITCODE) { throw "ADB failed: $($args[0])" }
}
if ($Mode -ne 'restore') {
    $apk = if ($Mode -eq 'min') { 'bvn_min.apk' } else { 'bvn.apk' }
    Invoke-Device install -r "$test\$apk"
}
Invoke-Device shell am force-stop $package
# Keep all existing data. Never move a directory into an existing destination.
$active = "$root/assets"
$saved = "$root/assets_full"
$state = Invoke-Device shell "if [ -d $saved ]; then echo saved; elif [ -d $active ]; then echo active; else echo empty; fi"
if ($state -notin 'saved','active','empty') { throw 'Cannot inspect external assets' }
if ($Mode -eq 'min') {
    if ($state -eq 'active') {
        Invoke-Device shell "mv $active $saved"
    } elseif ($state -eq 'saved') {
        $files = Invoke-Device shell "if [ -d $active ]; then find $active -type f | head -n 1; fi"
        if ($files) { throw 'Both asset directories contain data. Run debug_mob.bat restore first.' }
    }
    Write-Host 'To restore external assets: debug_mob.bat restore'
} elseif ($state -eq 'saved') {
    $keep = "$root/assets.app_generated_$(Get-Date -Format yyyyMMddHHmmss)"
    Invoke-Device shell "if [ -e $active ]; then [ ! -e $keep ] && mv $active $keep || exit 1; fi; mv $saved $active"
    Write-Host 'External assets restored.'
}
if ($Mode -eq 'restore') { exit 0 }
$start = Invoke-Device shell am start -W -n "$package/.AppEntry"
$start | Out-Host
if ($start -notmatch 'Status: ok') { throw 'App did not start' }
Write-Host 'BVN logcat (Ctrl+C to stop)'
Invoke-Device logcat -T 1 -v time | Select-String 'air|bvn|trace|flash|DEBUG'
