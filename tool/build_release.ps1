param(
    [ValidateSet('apk-split', 'apk-universal', 'appbundle')]
    [string]$Format = 'apk-split',
    [string]$ApiBaseUrl = 'http://inviteme-backend-env.eba-pe4pe2ww.ap-southeast-2.elasticbeanstalk.com/api',
    [string]$WebBaseUrl = 'https://inviteme.vn',
    [string]$GoogleWebClientId = '740433719897-6l98mk3ug3nmtmq34du817k1iemj9dpl.apps.googleusercontent.com',
    [switch]$NoPub
)

$ErrorActionPreference = 'Stop'
$repoRoot = Split-Path -Parent $PSScriptRoot
Set-Location $repoRoot

Remove-Item Env:HTTP_PROXY -ErrorAction SilentlyContinue
Remove-Item Env:HTTPS_PROXY -ErrorAction SilentlyContinue

$commonArgs = @(
    '--release',
    '--flavor', 'prod',
    '-t', 'lib/main_prod.dart',
    '--obfuscate',
    '--split-debug-info=build/debug-info/prod',
    "--dart-define=API_BASE_URL=$ApiBaseUrl",
    "--dart-define=WEB_BASE_URL=$WebBaseUrl",
    "--dart-define=GOOGLE_WEB_CLIENT_ID=$GoogleWebClientId"
)
if ($NoPub) {
    $commonArgs = @('--no-pub') + $commonArgs
}

switch ($Format) {
    'apk-split' {
        & flutter build apk --split-per-abi @commonArgs
    }
    'apk-universal' {
        & flutter build apk @commonArgs
    }
    'appbundle' {
        & flutter build appbundle @commonArgs
    }
}

if ($LASTEXITCODE -ne 0) {
    exit $LASTEXITCODE
}

Write-Host "`nBuild completed ($Format)." -ForegroundColor Green
if ($Format -eq 'appbundle') {
    Get-Item 'build\app\outputs\bundle\prodRelease\app-prod-release.aab' | Select-Object Name, Length
} else {
    Get-ChildItem 'build\app\outputs\flutter-apk\app-*-prod-release.apk','build\app\outputs\flutter-apk\app-prod-release.apk' -ErrorAction SilentlyContinue |
        Select-Object Name, @{Name='SizeMB';Expression={[math]::Round($_.Length / 1MB, 2)}}, @{Name='SHA256';Expression={(Get-FileHash $_.FullName -Algorithm SHA256).Hash}}
}
