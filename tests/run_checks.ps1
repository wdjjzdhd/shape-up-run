param(
	[ValidateSet("headless", "logic", "kb", "mimic", "themes", "capture", "all")]
	[string]$Mode = "all",
	[switch]$Import,
	[int]$TimeoutSeconds = 45
)

$ErrorActionPreference = "Stop"
$godot = "D:\develop\Godot_v4.8-stable_win64.exe\Godot_v4.8-stable_win64_console.exe"
if (-not (Test-Path $godot)) {
	Write-Error "Godot console binary not found: $godot"
	exit 1
}
if (-not (Test-Path ".\project.godot")) {
	Write-Error "Must run from worktree root containing project.godot (current: $(Get-Location))"
	exit 1
}

function Invoke-GodotCheck {
	param(
		[string]$Label,
		[string[]]$GodotArgs,
		[string]$MustMatch = "",
		[switch]$ZeroWarnings
	)
	Write-Host "=== $Label ==="
	$tmpOut = [System.IO.Path]::GetTempFileName()
	$tmpErr = [System.IO.Path]::GetTempFileName()
	try {
		$proc = Start-Process -FilePath $godot -ArgumentList $GodotArgs -WorkingDirectory (Get-Location).Path -NoNewWindow -PassThru -RedirectStandardOutput $tmpOut -RedirectStandardError $tmpErr
		[void]$proc.Handle
		if (-not $proc.WaitForExit($TimeoutSeconds * 1000)) {
			try { Stop-Process -Id $proc.Id -Force -ErrorAction SilentlyContinue } catch {}
			Write-Error "$Label timed out after ${TimeoutSeconds}s (killed PID $($proc.Id))"
			exit 124
		}
		$proc.WaitForExit()
		$code = $proc.ExitCode
		$outText = if (Test-Path $tmpOut) { Get-Content $tmpOut -Raw -ErrorAction SilentlyContinue } else { "" }
		$errText = if (Test-Path $tmpErr) { Get-Content $tmpErr -Raw -ErrorAction SilentlyContinue } else { "" }
		$text = ($outText + "`n" + $errText).Trim()
		if ($code -ne 0) {
			Write-Host $text
			Write-Error "$Label failed with exit code $code"
			exit $code
		}
		$badPattern = if ($ZeroWarnings) { "(?m)^(ERROR:|SCRIPT ERROR:|WARNING:)" } else { "(?m)^(ERROR:|SCRIPT ERROR:)" }
		if ($text -match $badPattern) {
			Write-Host $text
			Write-Error "$Label emitted diagnostic errors/warnings"
			exit 1
		}
		if ($MustMatch -and ($text -notmatch [regex]::Escape($MustMatch))) {
			Write-Host $text
			Write-Error "$Label missing expected marker: $MustMatch"
			exit 1
		}
		Write-Host "PASS: $Label"
	} finally {
		Remove-Item $tmpOut,$tmpErr -Force -ErrorAction SilentlyContinue
	}
}

if ($Import) {
	Invoke-GodotCheck -Label "IMPORT" -GodotArgs @("--headless", "--path", ".", "--import", "--quit")
}

if ($Mode -in @("headless", "all")) {
	Invoke-GodotCheck -Label "HEADLESS_60F" -GodotArgs @("--headless", "--path", ".", "--verbose", "--quit-after", "60") -ZeroWarnings
}
if ($Mode -in @("logic", "all")) {
	Invoke-GodotCheck -Label "LOGIC_SMOKE" -GodotArgs @("--headless", "--path", ".", "-s", "res://tests/logic_smoke.gd", "--quit-after", "120") -MustMatch "SMOKE_SINGLE_GUN_AND_ARCADE_UI_OK"
}
if ($Mode -in @("kb", "all")) {
	Invoke-GodotCheck -Label "KB_CHASM_E2E" -GodotArgs @("--headless", "--path", ".", "-s", "res://tests/kb_chasm_e2e_smoke.gd", "--quit-after", "120") -MustMatch "SMOKE_KB_CHASM_E2E_OK"
}
if ($Mode -in @("mimic", "all")) {
	Invoke-GodotCheck -Label "JELLY_MIMIC_E2E" -GodotArgs @("--headless", "--path", ".", "-s", "res://tests/jelly_mimic_e2e_smoke.gd", "--quit-after", "120") -MustMatch "SMOKE_WALL_MIMIC_E2E_OK"
}
if ($Mode -in @("themes", "all")) {
	Invoke-GodotCheck -Label "ALL_THEMES_E2E" -GodotArgs @("--headless", "--path", ".", "-s", "res://tests/all_themes_e2e_smoke.gd", "--quit-after", "180") -MustMatch "SMOKE_ALL_5_THEMES_OK"
}
if ($Mode -in @("capture", "all")) {
	Invoke-GodotCheck -Label "CAPTURE_UI" -GodotArgs @("--path", ".", "-s", "res://tests/capture_ui.gd", "--quit-after", "120") -MustMatch "CAPTURE_UI_OK"
	Invoke-GodotCheck -Label "CAPTURE_WALL_MAP" -GodotArgs @("--path", ".", "-s", "res://tests/capture_wall_and_map.gd", "--quit-after", "120") -MustMatch "CAPTURE_WALL_AND_MAP_OK"
}

Write-Host "ALL_CHECKS_PASSED ($Mode)"
