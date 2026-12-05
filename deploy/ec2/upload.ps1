# Builds the web app and copies it, with the server, to the EC2 machine.
# Run in PowerShell from the app folder:
#   .\deploy\ec2\upload.ps1 -Server ubuntu@1.2.3.4 -Key C:\keys\gamekid.pem
# Options:
#   -SkipBuild   copy the existing build\web (no `flutter build web`)
#   -Texts       also list the sentences for the voice pack (server\voice_texts.json)
#   -VoicePack   also copy server\voice_pack (if you made it on this computer)
# The first time, then run on EC2:  bash ~/gamekid/deploy/ec2/setup.sh
# Later uploads restart the app server by themselves.
param(
  [Parameter(Mandatory = $true)][string]$Server,
  [Parameter(Mandatory = $true)][string]$Key,
  [switch]$SkipBuild,
  [switch]$Texts,
  [switch]$VoicePack
)
$ErrorActionPreference = 'Stop'
$root = Resolve-Path "$PSScriptRoot\..\.."
Set-Location $root

if (-not $SkipBuild) {
  Write-Host '== Building the web app (a few minutes)' -ForegroundColor Magenta
  flutter build web --no-web-resources-cdn --no-wasm-dry-run
  if ($LASTEXITCODE -ne 0) { throw 'flutter build web failed' }
}
if (-not (Test-Path build\web\index.html)) { throw 'build\web is missing: run without -SkipBuild' }

if ($Texts) {
  Write-Host '== Listing the sentences for the voice pack' -ForegroundColor Magenta
  $env:VOICE_TEXTS = 'server/voice_texts.json'
  flutter test test/voice_texts_test.dart
  Remove-Item Env:VOICE_TEXTS
  if ($LASTEXITCODE -ne 0) { throw 'listing the sentences failed' }
}

Write-Host '== Packing' -ForegroundColor Magenta
$tgz = Join-Path $env:TEMP 'gamekid-upload.tgz'
if (Test-Path $tgz) { Remove-Item $tgz }
$exclude = @('--exclude=server/tts_cache', '--exclude=server/voices', '--exclude=server/.dart_tool')
if (-not $VoicePack) { $exclude += '--exclude=server/voice_pack' }
& "$env:WINDIR\System32\tar.exe" -czf $tgz @exclude server build/web assets/piper/vi deploy
if ($LASTEXITCODE -ne 0) { throw 'tar failed' }
'{0:N1} MB' -f ((Get-Item $tgz).Length / 1MB)

Write-Host "== Copying to $Server" -ForegroundColor Magenta
scp -i $Key -o StrictHostKeyChecking=accept-new $tgz "${Server}:gamekid-upload.tgz"
if ($LASTEXITCODE -ne 0) { throw 'scp failed (is port 22 open in the security group, and allowed by your network?)' }

$remote = @'
set -e
mkdir -p ~/gamekid
rm -rf ~/gamekid/build/web
tar -xzf ~/gamekid-upload.tgz -C ~/gamekid
rm ~/gamekid-upload.tgz
sed -i 's/\r$//' ~/gamekid/deploy/ec2/*.sh
if systemctl is-enabled --quiet gamekid 2>/dev/null; then
  sudo systemctl restart gamekid && echo 'Uploaded; app server restarted.'
else
  echo 'Uploaded. First time: run  bash ~/gamekid/deploy/ec2/setup.sh  (add DOMAIN=your.domain before it for HTTPS)'
fi
'@
ssh -i $Key $Server ($remote -replace "`r", '')
if ($LASTEXITCODE -ne 0) { throw 'unpacking on the server failed' }
Remove-Item $tgz
