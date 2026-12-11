param(
    [string]$OutDir = "E:\nouveau-projet-de-jeu\.impeccable\godot_captures",
    [string]$GodotExe = "E:\Godot_v4.6.1-stable_win64.exe\Godot_v4.6.1-stable_win64_console.exe"
)
New-Item -ItemType Directory -Force -Path $OutDir | Out-Null
$pages = @("home", "garage", "career", "settings")
$resolutions = @("1280x720", "1600x900")

foreach ($res in $resolutions) {
    foreach ($pg in $pages) {
        $outPng = Join-Path $OutDir "${pg}_${res}.png"
        Write-Host "Capturing $pg at $res -> $outPng"
        if ($pg -eq "home") {
            & $GodotExe --path "E:\nouveau-projet-de-jeu" --resolution $res scenes/menu.tscn -- --capture-menu "$outPng"
        } else {
            & $GodotExe --path "E:\nouveau-projet-de-jeu" --resolution $res scenes/menu.tscn -- --capture-menu "$outPng" --open-page $pg
        }
    }
}
Get-ChildItem $OutDir -Filter "*.png" | Select-Object Name, @{N='KB';E={[math]::Round($_.Length/1KB,1)}}
