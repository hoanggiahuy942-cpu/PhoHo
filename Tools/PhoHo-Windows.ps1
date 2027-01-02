# Windows PowerShell 5.1+. No Unity credentials are read or uploaded.
[CmdletBinding()]
param(
    [string]$Editor = $env:UNITY5_EDITOR,
    [string]$AndroidSdk = $env:ANDROID_HOME,
    [string]$Java8 = $env:JAVA_HOME,
    [switch]$CheckOnly,
    [switch]$Publish
)
$ErrorActionPreference = 'Stop'
$repo = 'hoanggiahuy942-cpu/PhoHo'
$source = 'RELEASE_COMMIT'
$url = "https://github.com/$repo/releases/download/RELEASE_TAG/PhoHo-Unity5-Project.zip"
$sha = 'PROJECT_HASH'
if ($sha.Length -ne 64) {
    throw 'Use the packaged script from GitHub Releases, not the source template.'
}
if (!$CheckOnly) {
    if (!$Editor) {
        $Editor = @(
            "$env:ProgramFiles\Unity\Hub\Editor\5.6.7f1\Editor\Unity.exe"
            "$env:ProgramFiles\Unity\Editor\Unity.exe"
            "$env:ProgramFiles\Unity 5.6.7f1\Editor\Unity.exe"
        ) | Where-Object { Test-Path -LiteralPath $_ } | Select-Object -First 1
    }
    if (!$Editor -or !(Test-Path -LiteralPath $Editor)) {
        throw 'Unity Editor 5.6.7f1 required. Use -Editor with the full path to Unity.exe.'
    }
    $ver = (Get-Item -LiteralPath $Editor).VersionInfo
    if ($ver.ProductVersion -notlike '5.6.7*' -and $ver.FileVersion -notlike '5.6.7*') {
        throw 'Expected Unity 5.6.7f1. Refusing to upgrade the project in another editor.'
    }
    if (!(Test-Path (Join-Path (Split-Path $Editor) 'Data\PlaybackEngines\AndroidPlayer'))) {
        throw 'Android Build Support for Unity 5.6.7f1 is missing.'
    }
    if (!$AndroidSdk -or !(Test-Path "$AndroidSdk\platforms\android-*\android.jar")) {
        throw 'Use -AndroidSdk with a Unity 5 compatible Android SDK.'
    }
    if (!$Java8 -or !(Test-Path "$Java8\bin\javac.exe")) {
        throw 'Use -Java8 with a JDK 8 installation.'
    }
    $version = (Get-Item "$Java8\bin\javac.exe").VersionInfo.ProductVersion
    if ($version -notmatch '^(1[.])?8[.]') { throw 'Unity 5.6 requires JDK 8.' }
    $env:ANDROID_HOME = $AndroidSdk
    $env:JAVA_HOME = $Java8
    $verifier = Get-ChildItem "$AndroidSdk\build-tools\*\apksigner.bat" | Sort-Object FullName -Descending | Select-Object -First 1
    if (!$verifier) { throw 'Android SDK Build Tools with apksigner required.' }
    if ($Publish) {
        & gh auth status --hostname github.com --active
        if ($LASTEXITCODE) { throw 'GitHub CLI login required to publish.' }
    }
}
$work = Join-Path $env:TEMP ('PhoHo-' + [Guid]::NewGuid().ToString('N').Substring(0,10))
New-Item -ItemType Directory -Path $work | Out-Null
$project = Join-Path $work 'Unity56'
$zip = Join-Path $work 'Project.zip'
[Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12
Invoke-WebRequest -UseBasicParsing -Uri $url -OutFile $zip
if ((Get-FileHash $zip -Algorithm SHA256).Hash -ne $sha) { throw 'Project checksum mismatch.' }
Expand-Archive -LiteralPath $zip -DestinationPath $project
foreach ($f in @('Assets/Plugins/PhoHo.dll','Assets/Editor/Build56.cs','Assets/Resources/city.json','Blender/Hanh.blend','Blender/PhoHo.blend')) {
    if (!(Test-Path -LiteralPath (Join-Path $project $f))) { throw "Missing $f" }
}
Write-Host "Verified project in $project"
if ($CheckOnly) { return }
$log = Join-Path $work 'Unity.log'
$apk = Join-Path $project 'PhoHo-Unity5.apk'
$arguments = '-batchmode -quit -nographics -projectPath "{0}" -buildTarget Android -executeMethod Build56.Android -logFile "{1}"' -f $project,$log
$proc = Start-Process -FilePath $Editor -ArgumentList $arguments -WorkingDirectory $project -Wait -PassThru
if ($proc.ExitCode -or !(Test-Path $apk)) { throw "Unity export failed. See $log" }
$verify = $verifier.FullName
& $verify verify --verbose $apk
if ($LASTEXITCODE) { throw 'Invalid APK signature.' }
$hash = (Get-FileHash $apk -Algorithm SHA256).Hash.ToLowerInvariant()
$sums = Join-Path $work 'SHA256SUMS'
Set-Content -LiteralPath $sums -Encoding Ascii -Value "$hash  PhoHo-Unity5.apk"
Write-Host "Verified APK at $apk"
if ($Publish) {
    $tag = 'unity56-android-' + $hash.Substring(0,12)
    & gh release create $tag $apk $sums --repo $repo --target $source --prerelease --title 'Pho Ho - Unity 5.6 Android' --notes 'ARMv7, OpenGL ES 3. Test build. Map data (c) OpenStreetMap contributors, ODbL 1.0. https://www.openstreetmap.org/copyright'
    if ($LASTEXITCODE) { throw "Upload failed. APK saved at $apk" }
}
