# Points WezTerm at this repo: writes ~/.wezterm.lua as a one-line loader of wezterm.lua next to this script.
# Safe to run again. An existing ~/.wezterm.lua that isn't the loader is kept as .wezterm.lua.bak.
$ErrorActionPreference = "Stop"

$target = Join-Path $HOME ".wezterm.lua"
$source = (Join-Path $PSScriptRoot "wezterm.lua") -replace "\\", "/"
$loader = "return dofile(`"$source`")`n"

if ((Test-Path $target) -and (Get-Content $target -Raw) -ne $loader) {
  Copy-Item $target "$target.bak" -Force
  Write-Host "Kept the old config as $target.bak"
}
[IO.File]::WriteAllText($target, $loader, [Text.UTF8Encoding]::new($false))
Write-Host "Wrote $target -> $source"
