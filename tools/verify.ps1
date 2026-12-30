param([switch]$StructureOnly)
$ErrorActionPreference = 'Stop'
Push-Location (Join-Path $PSScriptRoot '..')
try {
$godot = '..\Tools\Godot-4.5.1\Godot_v4.5.1-stable_win64_console.exe'
if (-not (Test-Path -LiteralPath $godot)) { $godot = (Get-Command godot -ErrorAction Stop).Source }
function Invoke-CampusCheck([string[]] $Options) {
    $label = $Options -join ' '
    if ($StructureOnly -and $label -notin '--script res://tools/check_structure.gd', '--script res://tools/check_docs.gd') { return }
    $log = @(& $godot --headless --audio-driver Dummy @Options 2>&1 | ForEach-Object { "$_" })
    $code = $LASTEXITCODE
    if ($code -ne 0 -or $log -match 'ERROR:|Assertion failed') {
        $file = [IO.Path]::GetTempFileName()
        $log | Set-Content -LiteralPath $file
        $log | Select-Object -Last 10 | Out-Host
        throw "FAIL $label (exit $code) log $file"
    }
    $log -match 'WARNING:' | Select-Object -Unique | Write-Warning
    Write-Output "PASS $label"
}
Invoke-CampusCheck -Options @('--import')
Invoke-CampusCheck -Options @('--script', 'res://tools/check_structure.gd')
Invoke-CampusCheck -Options @('--script', 'res://tools/check_docs.gd')
Invoke-CampusCheck -Options @('--script', 'res://tools/figure/check_overlay.gd')
Invoke-CampusCheck -Options @('--script', 'res://check_campus.gd')
Invoke-CampusCheck -Options @('--script', 'res://tools/check_travel.gd')
Invoke-CampusCheck -Options @('--script', 'res://tools/check_builds.gd')
Invoke-CampusCheck -Options @('--script', 'res://tools/check_basic_attack.gd')
Invoke-CampusCheck -Options @('--script', 'res://tools/check_basic_attack_panel.gd')
Invoke-CampusCheck -Options @('--script', 'res://tools/check_gear_progression.gd')
Invoke-CampusCheck -Options @('--script', 'res://tools/check_wardrobe.gd')
Invoke-CampusCheck -Options @('--script', 'res://tools/check_wardrobe_panel.gd')
Invoke-CampusCheck -Options @('--script', 'res://tools/check_chests.gd')
Invoke-CampusCheck -Options @('--script', 'res://tools/check_chest_panel.gd')
Invoke-CampusCheck -Options @('--script', 'res://tools/check_entrance.gd')
Invoke-CampusCheck -Options @('--script', 'res://tools/check_detention.gd')
Invoke-CampusCheck -Options @('--script', 'res://tools/check_safe_zone.gd')
Invoke-CampusCheck -Options @('--script', 'res://tools/check_s05.gd')
Invoke-CampusCheck -Options @('--script', 'res://tools/check_regions.gd')
Invoke-CampusCheck -Options @('--script', 'res://tools/check_boss_domain.gd', '--', '--only=rules')
Invoke-CampusCheck -Options @('--script', 'res://tools/check_boss_domain.gd', '--', '--only=bosses')
Invoke-CampusCheck -Options @('--script', 'res://tools/check_player_domain.gd', '--', '--only=rules')
Invoke-CampusCheck -Options @('--script', 'res://tools/check_player_domain.gd', '--', '--only=classes')
Invoke-CampusCheck -Options @('--script', 'res://tools/check_yuji_domain.gd')
Invoke-CampusCheck -Options @('--script', 'res://tools/check_nobara_domain_fx.gd')
Invoke-CampusCheck -Options @('--script', 'res://tools/check_panda_domain_fx.gd')
Invoke-CampusCheck -Options @('--script', 'res://tools/check_dungeons.gd')
Invoke-CampusCheck -Options @('--script', 'res://tools/check_dungeon_panel.gd')
Invoke-CampusCheck -Options @('--script', 'res://tools/check_skill_bar.gd')
Invoke-CampusCheck -Options @('--script', 'res://tools/verify_region_ui.gd')
Invoke-CampusCheck -Options @('--script', 'res://tools/check_shop_trade.gd')
Invoke-CampusCheck -Options @('--script', 'res://tools/check_classes.gd')
Invoke-CampusCheck -Options @('--script', 'res://tools/check_area_skills.gd')
Invoke-CampusCheck -Options @('--script', 'res://tools/check_kiting.gd')
Invoke-CampusCheck -Options @('--script', 'res://tools/check_panda_fx.gd')
Invoke-CampusCheck -Options @('--script', 'res://tools/check_yuji_fx.gd')
Invoke-CampusCheck -Options @('--script', 'res://tools/check_megumi_fx.gd')
Invoke-CampusCheck -Options @('--script', 'res://tools/check_megumi_gate.gd')
Invoke-CampusCheck -Options @('--script', 'res://tools/check_nobara_fx.gd')
Invoke-CampusCheck -Options @('--script', 'res://tools/check_nobara_motion.gd')
Invoke-CampusCheck -Options @('--script', 'res://tools/check_nobara_pins.gd')
Invoke-CampusCheck -Options @('--script', 'res://tools/check_eight_skills.gd')
Invoke-CampusCheck -Options @('--script', 'res://tools/check_openings.gd')
Invoke-CampusCheck -Options @('--script', 'res://tools/check_stand.gd')
Invoke-CampusCheck -Options @('--script', 'res://tools/check_enemy_motion.gd')
Invoke-CampusCheck -Options @('--script', 'res://tools/check_new_boss_art.gd')
Invoke-CampusCheck -Options @('--script', 'res://tools/check_outfits.gd')
Invoke-CampusCheck -Options @('--script', 'res://tools/check_forms.gd')
Invoke-CampusCheck -Options @('--script', 'res://tools/check_form_field.gd')
Invoke-CampusCheck -Options @('--script', 'res://tools/check_mount_art.gd')
Invoke-CampusCheck -Options @('--script', 'res://tools/check_test_characters.gd')
Invoke-CampusCheck -Options @('--script', 'res://tools/check_activities.gd')
git diff --check
if ($LASTEXITCODE -ne 0) { throw 'Git diff check failed' }
git diff --cached --check
if ($LASTEXITCODE -ne 0) { throw 'Staged diff check failed' }
} finally { Pop-Location }