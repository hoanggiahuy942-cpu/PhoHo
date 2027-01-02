param([Parameter(Mandatory=$true)][string]$Editor)
$ErrorActionPreference='Stop'
$repo=Split-Path $PSScriptRoot -Parent
Set-Location $repo
python Unity5/prepare.py
if($LASTEXITCODE){ throw 'Asset conversion failed' }
$managed=Join-Path $Editor 'Data/Managed'
$mono=Join-Path $Editor 'Data/Mono/lib/mono/2.0'
$vswhere="${env:ProgramFiles(x86)}\Microsoft Visual Studio\Installer\vswhere.exe"
$csc=& $vswhere -latest -products '*' -find 'MSBuild\**\Bin\Roslyn\csc.exe' | Select-Object -First 1
if(!$csc){throw 'Visual Studio Build Tools with Roslyn required'}
$common=@('/nologo','/noconfig','/nostdlib','/target:library','/langversion:7.3','/codepage:65001',
  "/r:$mono/mscorlib.dll","/r:$mono/System.dll","/r:$mono/System.Core.dll","/r:$managed/UnityEngine.dll")
$src=Get-ChildItem Assets/Scripts/*.cs | ForEach-Object { $_.FullName }
$game='build/Unity56/Assets/Plugins/PhoHo.dll'
& $csc @common /define:UNITY56_PORT /optimize+ "/out:$game" @src
if($LASTEXITCODE){throw 'Compiler rejected game code for Unity 5.6'}
& $csc @common "/r:$managed/UnityEditor.dll" "/r:$game" /out:build/EditorTest.dll Unity5/Build56.cs Unity5/Start56.cs
if($LASTEXITCODE){throw 'Compiler rejected Unity 5.6 build script'}
