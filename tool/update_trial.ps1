# Walks a clean Windows through every way to this Konsou: from the shipped
# 0.7.0 (exe and msi), and from this version to the next one by itself. Run by
# .github/workflows/update_trial.yml, never on a PC somebody uses: it installs,
# removes and writes over Konsou and its lists.
$ErrorActionPreference = "Stop"
if ($env:GITHUB_ACTIONS -ne "true") { throw "This is only for the clean PC of the workflow." }

$work = "$env:RUNNER_TEMP\trial"
$here = "$env:LOCALAPPDATA\Konsou"
$oldList = "$env:APPDATA\com.konsou.app\konsou.db"
$newData = "$env:APPDATA\com.konsou\konsou"
$uninstall = "HKCU:\Software\Microsoft\Windows\CurrentVersion\Uninstall\Konsou"
$oldSwitches = "/P /R /UPDATE /ARGS"
New-Item -ItemType Directory -Force $work, "$work\feed" | Out-Null

function Wait-Until([string]$what, [scriptblock]$test, [int]$seconds = 60) {
  $end = (Get-Date).AddSeconds($seconds)
  while ((Get-Date) -lt $end) {
    if (& $test) { Write-Host "ok    $what"; return }
    Start-Sleep -Milliseconds 500
  }
  Write-Host "FAILED  $what"
  Get-ChildItem $here, $newData -ErrorAction SilentlyContinue | Out-Host
  Get-Content "$newData\logs\latest.log" -ErrorAction SilentlyContinue | Out-Host
  throw "Not so: $what"
}

function Read-Number([string]$database, [string]$sql) {
  $code = "import sqlite3,sys; print(sqlite3.connect(sys.argv[1]).execute(sys.argv[2]).fetchone()[0])"
  python -c $code $database $sql
}

function Read-Log { Get-Content "$newData\logs\latest.log" -Raw -ErrorAction SilentlyContinue }

function Get-Konsou { Get-Process konsou -ErrorAction SilentlyContinue }

function Stop-Konsou {
  Get-Konsou | Stop-Process -Force
  Wait-Until "Konsou is gone" { -not (Get-Konsou) }
}

function Test-Version([string]$version) {
  (Get-ItemProperty $uninstall -ErrorAction SilentlyContinue).DisplayVersion -eq $version
}

function Test-Update([string]$version, [string]$how) {
  Wait-Until "$how, version $version is in" { Test-Version $version }
  Wait-Until "$how, Konsou opened from its folder" {
    @(Get-Konsou).Count -eq 1 -and (Get-Konsou).Path -eq "$here\konsou.exe"
  }
  Wait-Until "$how, it drew its window" { (Get-Konsou).MainWindowHandle -ne 0 }
  Wait-Until "$how, its log is from $version" { (Read-Log) -match [regex]::Escape($version) }
  Wait-Until "$how, the three titles are there" {
    (Read-Number "$newData\konsou.db" "SELECT count(*) FROM entry") -eq 3
  }
}

# a list as old Konsou itself makes it, with three made-up titles
function Write-OldList([string]$exe) {
  Start-Process $exe
  Wait-Until "0.7.0 opened and made its list" { Test-Path $oldList } 120
  Start-Sleep 5
  Stop-Konsou
  @"
import sqlite3
db = sqlite3.connect(r"$oldList")
for i, status in enumerate(["completed", "watching", "plan_to_watch"], 1):
    db.execute("INSERT INTO anime_list (anilist_id, title_romaji, status, episodes_watched, score, added_at, updated_at)"
               " VALUES (?, ?, ?, ?, ?, 1700000000000, 1700000000000)", (i, f"Title {i}", status, i, 7.5))
db.commit()
"@ | python -
  if ($LASTEXITCODE) { throw "The old list was not written." }
}

function Build-Installer([string]$version) {
  (Get-Content pubspec.yaml) -replace "^version: .*", "version: $version+1" | Set-Content pubspec.yaml
  flutter build windows --release "--dart-define=UPDATE_FEED=http://127.0.0.1:8123/latest.json" "--dart-define=UPDATE_KEY=$key"
  if ($LASTEXITCODE) { throw "No build of $version." }
  dart run tool/release.dart installer build/windows/x64/runner/Release $work "${env:ProgramFiles(x86)}\NSIS\makensis.exe"
  if ($LASTEXITCODE) { throw "No installer of $version." }
}

# --- what is needed ---
npx --yes "@tauri-apps/cli@2.11.2" signer generate --ci -p trial -w "$work\test.key"
$key = (Get-Content "$work\test.key.pub" -Raw).Trim()
Build-Installer "1.0.0"
Build-Installer "1.0.1"
$first = "$work\Konsou_1.0.0_x64-setup.exe"
$next = "$work\Konsou_1.0.1_x64-setup.exe"
npx --yes "@tauri-apps/cli@2.11.2" signer sign -f "$work\test.key" -p trial $next
if ($LASTEXITCODE) { throw "Not signed." }
dart run "-DUPDATE_KEY=$key" "-DUPDATE_DOWNLOADS=http://127.0.0.1:8123" tool/release.dart feed $next "$next.sig"
if ($LASTEXITCODE) { throw "No feed." }
New-Item -ItemType Directory -Force "$work\feed\v1.0.1" | Out-Null
Copy-Item $next "$work\feed\v1.0.1"
gh release download v0.7.0 -R ashenvii/Konsou -p "*x64-setup.exe" -p "*.msi" -D $work

# --- the exe of 0.7.0 ---
Start-Process "$work\Konsou_0.7.0_x64-setup.exe" "/S" -Wait
Write-OldList "$here\konsou.exe"
$before = (Get-FileHash $oldList).Hash
Start-Process $first $oldSwitches
Test-Update "1.0.0" "from the 0.7.0 exe"
if ((Get-FileHash $oldList).Hash -ne $before) { throw "The old list was changed." }
if ((Read-Number "$newData\konsou.db" "SELECT score FROM entry LIMIT 1") -ne 8) { throw "The scores did not come over." }

# --- by itself, from 1.0.0 to 1.0.1 ---
Stop-Konsou
$server = Start-Process python "-m http.server 8123 --bind 127.0.0.1" -WorkingDirectory "$work\feed" -PassThru -WindowStyle Hidden
Copy-Item "$work\latest.json" "$work\feed"
Start-Process "$here\konsou.exe"
Wait-Until "1.0.1 was fetched and checked" { (Read-Log) -match "1\.0\.1 is ready" }
Wait-Until "the window is up" { (Get-Konsou).MainWindowHandle -ne 0 }
(Get-Konsou).CloseMainWindow() | Out-Null
Wait-Until "1.0.1 went in as Konsou closed" { Test-Version "1.0.1" }
Start-Sleep 3
if (Get-Konsou) { throw "Konsou opened by itself after it was closed." }
if (-not (Get-ChildItem "$newData\copies\*-update.db")) { throw "No copy of the list from before the update." }
Start-Process "$here\konsou.exe"
Test-Update "1.0.1" "by itself"
Stop-Konsou
Stop-Process $server.Id

# --- removed, the list stays ---
Start-Process "$here\uninstall.exe" "/S" -Wait
Wait-Until "Konsou is removed" { -not (Test-Path "$here\konsou.exe") -and -not (Test-Path $uninstall) }
if (-not (Test-Path "$newData\konsou.db")) { throw "Removing Konsou took the list." }

# --- the msi of 0.7.0 ---
Remove-Item -Recurse -Force $newData, "$env:APPDATA\com.konsou.app"
Start-Process msiexec "/i `"$work\Konsou_0.7.0_x64_en-US.msi`" /qn /norestart" -Wait
Write-OldList "$env:ProgramFiles\Konsou\konsou.exe"
Start-Process $first $oldSwitches
Test-Update "1.0.0" "from the 0.7.0 msi"
Wait-Until "the msi is gone" { -not (Test-Path "$env:ProgramFiles\Konsou\konsou.exe") }
Wait-Until "there is a shortcut to the new one" {
  Test-Path "$env:APPDATA\Microsoft\Windows\Start Menu\Programs\Konsou.lnk"
}
Stop-Konsou

# --- on a PC that never had it ---
Start-Process "$here\uninstall.exe" "/S" -Wait
Wait-Until "Konsou is removed" { -not (Test-Path "$here\konsou.exe") }
Remove-Item -Recurse -Force $newData, "$env:APPDATA\com.konsou.app"
Start-Process $first "/S /R" -Wait
Wait-Until "a first install opens" { (Get-Konsou).MainWindowHandle -ne 0 }
Wait-Until "with an empty library" {
  (Test-Path "$newData\konsou.db") -and (Read-Number "$newData\konsou.db" "SELECT count(*) FROM entry") -eq 0
}
Stop-Konsou
Write-Host "Every way works."
