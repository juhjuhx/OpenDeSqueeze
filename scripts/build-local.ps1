param(
  [ValidateSet('web', 'android', 'core', 'blood-android', 'blood-desktop', 'blood-wasm', 'help')]
  [string]$Target = 'web'
)
Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'
function Require-Command([string]$Name) {
  if (-not (Get-Command $Name -ErrorAction SilentlyContinue)) { throw "Missing $Name. See BUILDING.md" }
}
function Run-Checked([string]$Program, [string[]]$ArgsList) {
  & $Program @ArgsList
  if ($LASTEXITCODE -ne 0) { throw "$Program failed with exit code $LASTEXITCODE" }
}
Push-Location (Join-Path $PSScriptRoot '..')
try {
  switch ($Target) {
    'web' {
      Require-Command 'node'
      Run-Checked 'node' @('scripts/check-web.mjs')
      New-Item -ItemType Directory -Force 'dist' | Out-Null
      $stage = Join-Path ([IO.Path]::GetTempPath()) ('ods-web-' + [guid]::NewGuid().ToString('N'))
      try {
        New-Item -ItemType Directory -Force (Join-Path $stage 'assets') | Out-Null
        foreach ($name in @('index.html','sw.js','manifest.webmanifest','LICENSE','assets/icon.svg')) {
          Copy-Item -LiteralPath (Join-Path 'web' $name) -Destination (Join-Path $stage $name) -ErrorAction Stop
        }
        $output = Join-Path (Get-Location).Path 'dist/OpenDeSqueeze-Web.zip'
        Compress-Archive -Path (Join-Path $stage '*') -DestinationPath $output -Force
        if (-not (Test-Path -LiteralPath $output)) { throw 'Web ZIP missing' }
        Write-Output "Web PWA: $output"
      } finally {
        if (Test-Path -LiteralPath $stage) { Remove-Item -LiteralPath $stage -Recurse -Force }
      }
    }
    'android' {
      Require-Command 'java'
      Require-Command 'gradle'
      Require-Command 'bash'
      Run-Checked 'bash' @('scripts/run-host-tests.sh')
      Run-Checked 'bash' @('scripts/verify-source.sh')
      Run-Checked 'gradle' @(':app:assembleDebug','--stacktrace')
      if (-not (Test-Path -LiteralPath 'app/build/outputs/apk/debug/app-debug.apk')) { throw 'APK missing' }
      Write-Output 'APK: app/build/outputs/apk/debug/app-debug.apk'
    }
    'core' {
      Require-Command 'blood'
      Push-Location 'blood-core'
      try {
        Run-Checked 'blood' @('test')
        Run-Checked 'blood' @('check')
        Run-Checked 'blood' @('lint')
      } finally { Pop-Location }
    }
    'blood-android' {
      Require-Command 'blood'
      $ndk = if ($env:ANDROID_NDK_HOME) { $env:ANDROID_NDK_HOME } else { $env:ANDROID_NDK_ROOT }
      if (-not $ndk -or -not (Test-Path -LiteralPath $ndk -PathType Container)) { throw 'Set ANDROID_NDK_HOME to an installed NDK' }
      $env:ANDROID_NDK_HOME = $ndk
      Push-Location 'blood-core'
      try {
        Run-Checked 'blood' @('test')
        Run-Checked 'blood' @('check')
        Run-Checked 'blood' @('lint')
        New-Item -ItemType Directory -Force 'out/android' | Out-Null
        Run-Checked 'blood' @('build','desqueeze','--target','android-arm64','--emit','cdylib','--emit-header','out/android/desqueeze.h','-o','out/android/libdesqueeze.so')
        if (-not (Test-Path -LiteralPath 'out/android/libdesqueeze.so')) { throw 'Blood library missing' }
      } finally { Pop-Location }
      Write-Output 'Android Blood library: blood-core/out/android/libdesqueeze.so'
    }
    'blood-desktop' {
      Require-Command 'blood'
      if ([Runtime.InteropServices.RuntimeInformation]::OSArchitecture -ne [Runtime.InteropServices.Architecture]::X64) {
        throw 'Blood windows-x64 geometry target currently requires an x64 Windows host'
      }
      Push-Location 'blood-core'
      try {
        Run-Checked 'blood' @('test')
        Run-Checked 'blood' @('check')
        Run-Checked 'blood' @('lint')
        New-Item -ItemType Directory -Force 'out/desktop' | Out-Null
        Run-Checked 'blood' @('build','desqueeze','--target','windows-x64','--emit','cdylib','--emit-header','out/desktop/desqueeze.h','-o','out/desktop/desqueeze.dll')
        if (-not (Test-Path -LiteralPath 'out/desktop/desqueeze.dll')) { throw 'Blood Windows DLL missing' }
      } finally { Pop-Location }
      Write-Output 'Blood desktop geometry DLL: blood-core/out/desktop/desqueeze.dll'
    }
    'blood-wasm' {
      Require-Command 'blood'
      Require-Command 'clang'
      Require-Command 'wasm-ld'
      Push-Location 'blood-core'
      try {
        Run-Checked 'blood' @('test')
        Run-Checked 'blood' @('check')
        Run-Checked 'blood' @('lint')
        New-Item -ItemType Directory -Force 'out/wasm' | Out-Null
        Run-Checked 'blood' @('build','desqueeze','--target','wasm32-unknown','--emit','cdylib','-o','out/wasm/desqueeze.wasm')
        if (-not (Test-Path -LiteralPath 'out/wasm/desqueeze.wasm')) { throw 'Blood WebAssembly module missing' }
      } finally { Pop-Location }
      Write-Output 'Blood geometry WebAssembly: blood-core/out/wasm/desqueeze.wasm'
    }
    'help' {
      Write-Output 'Targets: web, android, core, blood-android, blood-desktop, blood-wasm'
      Write-Output 'Web: Node.js 22 -> dist/OpenDeSqueeze-Web.zip'
      Write-Output 'Android: JDK 17, Gradle 9.5, SDK 36, Bash -> debug APK'
      Write-Output 'blood-desktop compiles an experimental Windows x64 geometry DLL.'
      Write-Output 'iOS XCFramework: use bash scripts/build-local.sh blood-ios on macOS.'
      Write-Output 'No native Windows/Linux/macOS desktop apps or signed IPA available.'
    }
  }
} finally { Pop-Location }
