# Single-window launcher for Jujutsu Kaisen 2D. Leave editors and other projects alone.
[CmdletBinding()]
param(
    [switch] $CloseOnly,
    [switch] $Megumi,
    [switch] $Todo,
    [switch] $Nobara,
    [switch] $Login,
    [string] $GodotPath
)

$ErrorActionPreference = 'Stop'
if (!$GodotPath) { $GodotPath = Join-Path $PSScriptRoot '..\Tools\Godot-4.5.1\Godot_v4.5.1-stable_win64.exe' }
$engine = (Resolve-Path -LiteralPath $GodotPath).Path
$project = (Resolve-Path -LiteralPath $PSScriptRoot).Path
$projectPattern = '(?:^|\s)--path\s+"?' + [regex]::Escape($project.Replace('\','/')) + '/?"?(?=\s|$)'
$running = Get-CimInstance Win32_Process -Filter "Name LIKE 'Godot%.exe'"
foreach ($instance in $running) {
    if ($instance.ExecutablePath -ne $engine -or !$instance.CommandLine) { continue }
    $line = $instance.CommandLine.Replace('\','/')
    if ($line -notmatch $projectPattern -or $line -match '(?:^|\s)(?:--editor|-e|--headless|--script|--project-manager)(?=\s|$)') { continue }
    $game = Get-Process -Id $instance.ProcessId -ErrorAction SilentlyContinue
    if (!$game -or $game.MainWindowTitle -notmatch '^(Sakura Passage|Jujutsu Kaisen)') { continue }
    if (!$game.CloseMainWindow() -or !$game.WaitForExit(6000)) {
        throw "The existing Jujutsu Kaisen 2D game is still open. No second window was started."
    }
}
if ($CloseOnly) { return }
$options = @('--path', ('"'+$project+'"'), '--fullscreen','--log-file','user://logs/sakura-debug.log')
# Debug starts as a guest. Pass -Login to test the normal account flow.
if ($Nobara) {
    $options[-1] = 'user://logs/nobara-kite.log'
    $options += @('--script', 'res://characters/nobara/kite_preview.gd')
}
elseif ($Todo) { $options += 'res://characters/enemies/story/todo_practice.tscn' }
elseif ($Megumi) { $options += 'res://characters/megumi/practice.tscn' }
elseif ($Login) { $options += @('--', '--login') }
$game = Start-Process -FilePath $engine -WorkingDirectory $project -WindowStyle Normal -ArgumentList $options -PassThru
if (!$game.WaitForInputIdle(10000)) { throw 'Game is still starting.' }
for ($attempt = 0; $attempt -lt 80; $attempt++) {
    $game.Refresh()
    if ($game.HasExited) { throw 'Godot closed during startup.' }
    if ($game.MainWindowTitle -match '^(Sakura Passage|Jujutsu Kaisen)') { break }
    Start-Sleep -Milliseconds 100
}
$game | Select-Object Id, MainWindowTitle
