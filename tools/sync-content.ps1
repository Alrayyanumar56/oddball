# Copies the content packs into the Flutter app's bundled assets.
# Run from the repository root after editing anything in content/packs:
#   powershell -ExecutionPolicy Bypass -File tools/sync-content.ps1
$root = Split-Path -Parent $PSScriptRoot
python "$root/content/validate_content.py"
if ($LASTEXITCODE -ne 0) { Write-Error "Content has problems; not copying."; exit 1 }
Copy-Item "$root/content/packs/*.json" "$root/app/assets/content/" -Force
Copy-Item "$root/content/packs/decks/*.json" "$root/app/assets/content/decks/" -Force
Write-Host "Content copied into app/assets/content."
