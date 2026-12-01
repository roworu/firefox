# windows version of uninstall.sh: resets firefox to stock, removing what install.ps1 set up
# usage, from an admin powershell: powershell -ExecutionPolicy Bypass -File uninstall.ps1 [-ProfileDir <dir>]
#Requires -RunAsAdministrator
param([string]$ProfileDir)
$ErrorActionPreference = 'Stop'
$utf8 = New-Object System.Text.UTF8Encoding $false

# --- profile: from the argument or the profiles firefox knows about
if (-not $ProfileDir) {
  $root = Join-Path $env:APPDATA 'Mozilla\Firefox'
  $ini = Join-Path $root 'profiles.ini'
  if (-not (Test-Path $ini)) { throw 'no firefox profile found, pass its path as an argument' }
  $profiles = @(Get-Content $ini | Where-Object { $_ -like 'Path=*' } | ForEach-Object {
    $p = $_.Substring(5)
    if ([IO.Path]::IsPathRooted($p)) { $p } else { Join-Path $root $p }
  })
  if (-not $profiles) { throw 'no firefox profile found, pass its path as an argument' }
  # tst.css is only ever put there by this script, so it marks an existing install to update
  $installed = @($profiles | Where-Object { Test-Path (Join-Path $_ 'chrome\tst.css') })
  if ($installed) { $profiles = $installed }
  if ($profiles.Count -eq 1) {
    $ProfileDir = $profiles[0]
  } else {
    for ($i = 0; $i -lt $profiles.Count; $i++) { Write-Host "$($i + 1)) $($profiles[$i])" }
    do { $n = (Read-Host 'uninstall from which profile?') -as [int] } until ($n -ge 1 -and $n -le $profiles.Count)
    $ProfileDir = $profiles[$n - 1]
  }
}
if (-not (Test-Path $ProfileDir -PathType Container)) { throw "not a directory: $ProfileDir" }
Write-Host "profile: $ProfileDir"

# --- css: put the original back from the first backup, or delete the file if there was none
foreach ($f in 'userChrome.css', 'userContent.css', 'tst.css') {
  $dst = Join-Path $ProfileDir "chrome\$f"
  if (Test-Path "$dst.bak") { Move-Item -Force "$dst.bak" $dst } else { Remove-Item -Force $dst -ErrorAction SilentlyContinue }
}

# --- user.js: firefox copies every user.js pref that differs from its default into prefs.js, so drop those
# lines from prefs.js, then delete user.js
$js = Join-Path $ProfileDir 'user.js'
$prefs = Join-Path $ProfileDir 'prefs.js'
if ((Test-Path $js) -and (Test-Path $prefs)) {
  if (Get-Process firefox -ErrorAction SilentlyContinue) { throw 'close firefox first, it rewrites prefs.js on exit' }
  $ours = @(Get-Content $js | Select-String '^user_pref\("[^"]*",' | ForEach-Object { $_.Matches[0].Value })
  if (-not (Test-Path "$prefs.bak")) { Copy-Item $prefs "$prefs.bak" }
  $kept = Get-Content $prefs | Where-Object { $line = $_; -not ($ours | Where-Object { $line.StartsWith($_) }) }
  [IO.File]::WriteAllText($prefs, (($kept -join "`n") + "`n"), $utf8)
}
Remove-Item -Force $js -ErrorAction SilentlyContinue

# --- policies: put the original back from the first backup, or delete the file if there was none
$policies = Join-Path $env:ProgramFiles 'Mozilla Firefox\distribution\policies.json'
if (Test-Path "$policies.bak") { Move-Item -Force "$policies.bak" $policies } else { Remove-Item -Force $policies -ErrorAction SilentlyContinue }

Write-Host ''
Write-Host 'done, restart firefox. extensions the policy installed stay until you remove them in about:addons.'
