# Windows, Android SDK 34 Google APIs x86_64. Never targets a USB phone.
[CmdletBinding()]
param(
    [Parameter(Position = 0)]
    [ValidateSet('Prepare', 'Start', 'Status', 'Install', 'Viewport', 'Stop')]
    [string]$Action = 'Status',
    [ValidateSet('Regular', 'Compact', 'Wide')]
    [string]$Size = 'Regular',
    [ValidateSet('1.0', '1.3', '2.0')]
    [string]$FontScale = '1.0',
    [ValidateSet('auto', 'host', 'software')]
    [string]$Gpu = 'auto',
    [switch]$Headless,
    [string]$EmulatorDir,
    [string]$Apk
)
$ErrorActionPreference = 'Stop'
$avd = 'ZenHome_UI_API34'
$serial = 'emulator-5570'
$sdk = if ($env:ANDROID_HOME) { $env:ANDROID_HOME } elseif ($env:ANDROID_SDK_ROOT) { $env:ANDROID_SDK_ROOT } else { "$env:LOCALAPPDATA\Android\Sdk" }
if (-not $EmulatorDir) { $EmulatorDir = Join-Path $sdk 'emulator' }
$emulator = Join-Path $EmulatorDir 'emulator.exe'
$adb = Join-Path $sdk 'platform-tools\adb.exe'
$manager = Join-Path $sdk 'cmdline-tools\latest\bin\avdmanager.bat'
$dev = 'com.example.zenhome_app.dev'
$avdRoot = if ($env:ANDROID_AVD_HOME) { $env:ANDROID_AVD_HOME } elseif ($env:ANDROID_USER_HOME) { Join-Path $env:ANDROID_USER_HOME 'avd' } else { "$env:USERPROFILE\.android\avd" }
$config = Join-Path $avdRoot "$avd.avd\config.ini"

function Invoke-UiAdb {
    $result = & $adb -s $serial @args
    if ($LASTEXITCODE -ne 0) { throw "ADB failed on $serial." }
    $result
}

function Assert-UiAvd {
    param([switch]$AllowBooting)
    $name = @(Invoke-UiAdb emu avd name)[0]
    if ($name.Trim() -ne $avd) { throw "Port 5570 must belong to $avd." }
    if ($AllowBooting) { return }
    if ((Invoke-UiAdb shell getprop ro.kernel.qemu) -ne '1' -or
        (Invoke-UiAdb shell getprop ro.product.cpu.abi) -ne 'x86_64' -or
        (Invoke-UiAdb shell getprop ro.build.version.sdk) -ne '34' -or
        (Invoke-UiAdb shell getprop sys.boot_completed) -ne '1') {
        throw 'Expected a fully booted API 34 x86_64 emulator.'
    }
}

if ($Action -eq 'Prepare') {
    if (Test-Path -LiteralPath $config) {
        Write-Output "$avd already exists. Configuration and data kept."
        return
    }
    if (-not (Test-Path "$sdk\system-images\android-34\google_apis\x86_64\system.img")) {
        throw 'Install system-images;android-34;google_apis;x86_64 with SDK Manager first.'
    }
    'no' | & $manager create avd --name $avd --package 'system-images;android-34;google_apis;x86_64' --device pixel_4
    if ($LASTEXITCODE -ne 0) { throw 'avdmanager failed. No existing device was overwritten.' }
    $values = [ordered]@{
        'hw.cpu.ncore' = '2'; 'hw.ramSize' = '1536'; 'vm.heapSize' = '256M'
        'hw.lcd.width' = '720'; 'hw.lcd.height' = '1520'; 'hw.lcd.density' = '320'
        'hw.lcd.vsync' = '60'; 'hw.gpu.enabled' = 'yes'; 'hw.gpu.mode' = 'auto'
        'hw.keyboard' = 'yes'; 'showDeviceFrame' = 'no'; 'disk.dataPartition.size' = '6G'
        'hw.camera.front' = 'none'; 'hw.camera.back' = 'none'
    }
    $lines = @(Get-Content -LiteralPath $config | Where-Object { -not $values.Contains(($_ -split '=', 2)[0].Trim()) })
    $lines += $values.Keys | ForEach-Object { "$_=$($values[$_])" }
    [IO.File]::WriteAllLines($config, [string[]]$lines, [Text.UTF8Encoding]::new($false))
    Write-Output "Created $avd."
    return
}

if ($Action -eq 'Start') {
    if (-not (Test-Path -LiteralPath $config)) { throw 'Run Prepare first.' }
    if (-not (& $adb devices | Select-String "^$serial\s")) {
        $options = @('-avd', $avd, '-port', '5570', '-no-snapshot', '-no-audio', '-no-boot-anim', '-gpu', $Gpu, '-prop', 'persist.sys.locale=vi-VN', '-timezone', 'Asia/Ho_Chi_Minh')
        if ($Headless) { $options += '-no-window' }
        $log = Join-Path $env:TEMP 'zenhome-ui-5570'
        # Some SDK builds miss transitive QEMU DLLs unless lib64 is on PATH.
        $previousPath = $env:PATH
        try {
            $env:PATH = "$EmulatorDir\lib64;$EmulatorDir\lib64\qt\lib;$EmulatorDir;$previousPath"
            $process = Start-Process -FilePath $emulator -WorkingDirectory $EmulatorDir -ArgumentList $options -WindowStyle Hidden -PassThru -RedirectStandardOutput "$log.out.log" -RedirectStandardError "$log.err.log"
        } finally { $env:PATH = $previousPath }
        $limit = (Get-Date).AddMinutes(4)
        do {
            Start-Sleep -Seconds 2
            if ($process.HasExited -and $process.ExitCode -ne 0) { throw "AVD failed. See $log.err.log and $log.out.log." }
            $ready = & $adb -s $serial shell getprop sys.boot_completed 2>$null
        } until ($ready -eq '1' -or (Get-Date) -gt $limit)
    }
}
Assert-UiAvd -AllowBooting:($Action -eq 'Stop')

switch ($Action) {
    'Stop' { Invoke-UiAdb emu kill; return }
    'Start' {
        # Wait for package manager and the launcher to settle after a cold boot.
        Start-Sleep -Seconds 12
        Invoke-UiAdb shell svc power stayon true
    }
    'Viewport' {
        $pixels = @{ Compact = '640x1280'; Regular = 'reset'; Wide = '824x1784' }
        Invoke-UiAdb shell wm density reset
        Invoke-UiAdb shell wm size $pixels[$Size]
        Invoke-UiAdb shell settings put system font_scale $FontScale
    }
    'Install' {
        $file = (Get-Item -LiteralPath $Apk -ErrorAction Stop).FullName
        $aapt = Get-ChildItem "$sdk\build-tools\*\aapt.exe" | Sort-Object FullName -Descending | Select-Object -First 1
        $info = & $aapt.FullName dump badging $file
        if ($LASTEXITCODE -ne 0 -or -not ($info -match "^package: name='com\.example\.zenhome_app\.dev' ") -or
            -not ($info -match "^native-code: .*'x86_64'")) {
            throw 'Expected ZenHome Dev x86_64. No app was installed.'
        }
        foreach ($port in 15443, 18189, 19199) {
            Invoke-UiAdb reverse "tcp:$port" "tcp:$port"
        }
        Invoke-UiAdb install -r -t $file
        Start-Sleep -Seconds 3
        Invoke-UiAdb shell am start -n "$dev/com.example.zenhome_app.MainActivity"
    }
}
Write-Output "$avd / $serial"
Invoke-UiAdb shell wm size
Invoke-UiAdb shell wm density
Write-Output "font_scale = $(Invoke-UiAdb shell settings get system font_scale)"
