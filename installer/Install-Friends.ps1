<#
.SYNOPSIS
  Friends installer: choose components in a checklist window (or on the command line) and install them.

.DESCRIPTION
  Each component checks its prerequisites, installs only what is missing, and can be re-run safely to repair itself.
  Everything it creates is recorded in a manifest so -Uninstall can remove it again. Programs come from winget
  (the official Windows package manager); Python and Node packages are installed at pinned versions into
  per-component folders under the root you choose, never globally.

  Secrets (Discord token, API keys) are typed into hidden prompts and written ONLY to your user environment
  variables. They are never written to files, logs or the manifest.

.EXAMPLE
  .\Install-Friends.cmd                                   # double-click: checklist window
  .\Install-Friends.ps1 -Components core,obsidian -Root D:\Friends -Vault D:\Friends\Vault
  .\Install-Friends.ps1 -Components all -DryRun           # show what would happen, change nothing
  .\Install-Friends.ps1 -Uninstall                        # remove what this installer added
#>
[CmdletBinding()]
param(
    [string[]]$Components,
    [string]$Root = (Join-Path $env:SystemDrive 'Friends'),
    [string]$Vault,
    [string]$SourcePath,                       # an existing Friends source checkout (until the source is published)
    [string]$SourceRepo,                       # or a git URL to clone it from
    [switch]$DryRun,
    [switch]$Uninstall,
    [switch]$NoPrompt                          # skip secret prompts (set the variables yourself later)
)
Set-StrictMode -Version 2
$ErrorActionPreference = 'Stop'

$Script:Pins = @{
    BridgePip   = @('discord.py==2.7.1', 'aiohttp==3.14.5', 'python-dotenv==1.2.4')
    MediaPip    = @('faster-whisper==1.2.1', 'ctranslate2==4.9.1', 'opencv-python==5.1.0.95', 'rapidocr-onnxruntime==1.4.4',
                    'pillow==13.0.0', 'numpy==2.5.5')
    MarkItDown  = 'markitdown[pdf,docx,pptx,xlsx]==0.1.10'
    Defuddle    = @('defuddle@0.19.13', 'linkedom', 'turndown')
    OmniRoute   = 'omniroute@3.8.55'
}
$Script:ManifestPath = Join-Path $env:LOCALAPPDATA 'Friends\install-manifest.json'
$Script:Log = New-Object System.Collections.Generic.List[string]

function Write-Step([string]$msg, [string]$kind = 'info') {
    $line = '[{0}] {1}' -f $kind.ToUpper(), $msg
    $Script:Log.Add($line)
    $color = @{ info = 'Gray'; ok = 'Green'; warn = 'Yellow'; fail = 'Red'; dry = 'Cyan' }[$kind]
    Write-Host $line -ForegroundColor $color
}

# ------------------------------------------------------------------ manifest (names and paths only, never values)
function Get-Manifest {
    if (Test-Path $Script:ManifestPath) {
        $m = Get-Content $Script:ManifestPath -Raw | ConvertFrom-Json
        return @{ envVars = @($m.envVars); folders = @($m.folders); tasks = @($m.tasks); winget = @($m.winget);
                  components = @($m.components); root = $m.root }
    }
    return @{ envVars = @(); folders = @(); tasks = @(); winget = @(); components = @(); root = $Root }
}
function Save-Manifest($m) {
    if ($DryRun) { return }
    New-Item -ItemType Directory -Force (Split-Path $Script:ManifestPath) | Out-Null
    ($m | ConvertTo-Json -Depth 4) | Set-Content -Path $Script:ManifestPath -Encoding UTF8
}
function Add-Unique($m, [string]$key, [string]$value) { if ($m[$key] -notcontains $value) { $m[$key] = @($m[$key]) + $value } }

# ------------------------------------------------------------------ helpers
function Test-Command([string]$name) { [bool](Get-Command $name -ErrorAction SilentlyContinue) }

function Install-Winget($m, [string]$id, [string]$command) {
    if ($command -and (Test-Command $command)) { Write-Step "$id already present ($command found)" 'ok'; return }
    if (-not (Test-Command 'winget')) { throw "winget is not available; install 'App Installer' from the Microsoft Store, then re-run." }
    if ($DryRun) { Write-Step "would run: winget install --id $id -e" 'dry'; return }
    Write-Step "installing $id with winget"
    & winget install --id $id -e --accept-package-agreements --accept-source-agreements --disable-interactivity | Out-Host
    if ($LASTEXITCODE -ne 0 -and $LASTEXITCODE -ne -1978335189) { throw "winget install $id failed (exit $LASTEXITCODE)" }   # -1978335189 = already installed
    Add-Unique $m 'winget' $id
    Write-Step "$id installed (open a new terminal if its command is not found yet)" 'ok'
}

function New-Folder($m, [string]$path) {
    if (Test-Path $path) { return }
    if ($DryRun) { Write-Step "would create folder $path" 'dry'; return }
    New-Item -ItemType Directory -Force $path | Out-Null
    Add-Unique $m 'folders' $path
}

function Get-Python312 {
    if (Test-Command 'py') { $v = & py -3.12 -c "import sys;print(sys.executable)" 2>$null; if ($LASTEXITCODE -eq 0 -and $v) { return $v.Trim() } }
    $c = Join-Path $env:LOCALAPPDATA 'Programs\Python\Python312\python.exe'
    if (Test-Path $c) { return $c }
    return $null
}

function New-Venv($m, [string]$dir, [string[]]$packages) {
    $py = Get-Python312
    if (-not $py) { if ($DryRun) { Write-Step "would create venv $dir (Python 3.12 needed)" 'dry'; return }; throw 'Python 3.12 not found; install the Core component first.' }
    $venvPy = Join-Path $dir '.venv\Scripts\python.exe'
    if ($DryRun) { Write-Step "would create $dir\.venv and pip install $($packages -join ' ')" 'dry'; return }
    New-Folder $m $dir
    if (-not (Test-Path $venvPy)) { & $py -m venv (Join-Path $dir '.venv'); if ($LASTEXITCODE) { throw "venv creation failed in $dir" } }
    & $venvPy -m pip install --disable-pip-version-check -q @packages | Out-Host
    if ($LASTEXITCODE) { throw "pip install failed in $dir" }
    & $venvPy -m pip freeze | Set-Content (Join-Path $dir 'requirements.lock') -Encoding UTF8
    Write-Step "environment ready: $dir (lock file written)" 'ok'
}

function Set-UserVar($m, [string]$name, [string]$value) {
    if ($DryRun) { Write-Step "would set user environment variable $name" 'dry'; return }
    [Environment]::SetEnvironmentVariable($name, $value, 'User')
    Set-Item -Path "Env:$name" -Value $value
    Add-Unique $m 'envVars' $name
}

function Read-Secret($m, [string]$name, [string]$prompt) {
    if ([Environment]::GetEnvironmentVariable($name, 'User')) { Write-Step "$name already set (not shown)" 'ok'; return }
    if ($NoPrompt -or $DryRun) { Write-Step "$name not set: set it later as a user environment variable" 'warn'; return }
    $sec = Read-Host -AsSecureString $prompt
    $b = [Runtime.InteropServices.Marshal]::SecureStringToBSTR($sec)
    try { $plain = [Runtime.InteropServices.Marshal]::PtrToStringBSTR($b) } finally { [Runtime.InteropServices.Marshal]::ZeroFreeBSTR($b) }
    if (-not $plain) { Write-Step "$name left empty: set it later" 'warn'; return }
    Set-UserVar $m $name $plain.Trim()
    $plain = $null
    Write-Step "$name saved to your user environment (value not shown)" 'ok'
}

function Get-Source {
    if ($SourcePath -and (Test-Path (Join-Path $SourcePath 'bridge'))) { return (Resolve-Path $SourcePath).Path }
    $dest = Join-Path $Root 'src'
    if (Test-Path (Join-Path $dest 'bridge')) { return $dest }
    if ($SourceRepo) {
        if ($DryRun) { Write-Step "would clone $SourceRepo into $dest" 'dry'; return $dest }
        & git clone --depth 1 $SourceRepo $dest | Out-Host
        if ($LASTEXITCODE) { throw "git clone $SourceRepo failed" }
        return $dest
    }
    return $null
}

function Register-FriendsTask($m, [string]$name, [string]$script, $trigger) {
    if ($DryRun) { Write-Step "would register scheduled task $name -> $script" 'dry'; return }
    $action = New-ScheduledTaskAction -Execute 'powershell.exe' -Argument "-NoProfile -ExecutionPolicy Bypass -File `"$script`""
    Register-ScheduledTask -TaskName $name -Action $action -Trigger $trigger -Force | Out-Null
    Add-Unique $m 'tasks' $name
    Write-Step "scheduled task $name registered" 'ok'
}

# ------------------------------------------------------------------ components
$Script:Catalog = [ordered]@{
    core = @{ Title = 'Core (required)'; Size = '~300 MB'
        Description = 'Python 3.12, Git, the folder layout, the Discord bot secrets, and the bridge (when the source is available).'
        Install = {
            param($m)
            Install-Winget $m 'Python.Python.3.12' 'py'
            Install-Winget $m 'Git.Git' 'git'
            foreach ($d in 'AgentWorkspace\briefs', 'Tools', 'Secrets') { New-Folder $m (Join-Path $Root $d) }
            Set-UserVar $m 'FRIENDS_ROOT' $Root
            Set-UserVar $m 'FRIENDS_BRIEF_ROOT' (Join-Path $Root 'AgentWorkspace\briefs')
            Read-Secret $m 'DISCORD_BOT_TOKEN' 'Discord bot token (hidden)'
            Read-Secret $m 'DISCORD_ALLOWED_USER_IDS' 'Your Discord user ID (only this account can use the bot)'
            $src = Get-Source
            if ($src) {
                New-Venv $m (Join-Path $src 'bridge-env') $Script:Pins.BridgePip
                Write-Step "bridge source: $src (start it with: bridge-env\.venv\Scripts\python.exe -m bridge.main)" 'ok'
            } else {
                Write-Step 'Friends source not found: re-run with -SourcePath <checkout> or -SourceRepo <git url> once it is published' 'warn'
            }
        } }
    models = @{ Title = 'Local models (LM Studio)'; Size = 'app ~500 MB + models 5-20 GB'
        Description = 'Installs LM Studio. Download a coder model inside it and load coders with a 32768 context.'
        Install = { param($m) Install-Winget $m 'ElementLabs.LMStudio' $null
                    Write-Step 'In LM Studio: download a coder (e.g. gpt-oss-20b) and set context length to 32768' 'info' } }
    router = @{ Title = 'Cloud router (OmniRoute)'; Size = '~150 MB'
        Description = 'Node.js LTS and OmniRoute (pinned, local folder) to route between cloud AI vendors on loopback.'
        Install = {
            param($m)
            Install-Winget $m 'OpenJS.NodeJS.LTS' 'npm'
            $dir = Join-Path $Root 'Tools\omniroute'
            if ($DryRun) { Write-Step "would npm install --ignore-scripts $($Script:Pins.OmniRoute) in $dir" 'dry' }
            else {
                New-Folder $m $dir
                Push-Location $dir
                try { if (-not (Test-Path package.json)) { '{"name":"friends-omniroute","private":true}' | Set-Content package.json -Encoding ASCII }
                      & npm install --ignore-scripts --no-fund --no-audit $Script:Pins.OmniRoute | Out-Host
                      if ($LASTEXITCODE) { throw 'npm install omniroute failed' } } finally { Pop-Location }
                Write-Step "OmniRoute installed in $dir (run: npx omniroute; keep it on 127.0.0.1)" 'ok'
            }
            Read-Secret $m 'OMNIROUTE_API_KEY' 'OmniRoute API key you configured (hidden; Enter to skip)'
        } }
    obsidian = @{ Title = 'Obsidian tools'; Size = '~400 MB'
        Description = 'Obsidian, your vault folder, and pinned converters for !clip: defuddle (web pages) and markitdown (PDF/Office).'
        Install = {
            param($m)
            Install-Winget $m 'Obsidian.Obsidian' $null
            $v = if ($Vault) { $Vault } else { Join-Path $Root 'Vault' }
            New-Folder $m (Join-Path $v 'Friends\Clippings')
            Set-UserVar $m 'FRIENDS_VAULT' $v
            Install-Winget $m 'OpenJS.NodeJS.LTS' 'npm'
            $dd = Join-Path $Root 'Tools\defuddle'
            if ($DryRun) { Write-Step "would npm install --ignore-scripts $($Script:Pins.Defuddle -join ' ') in $dd" 'dry' }
            else {
                New-Folder $m $dd
                Push-Location $dd
                try { if (-not (Test-Path package.json)) { '{"name":"friends-defuddle","private":true}' | Set-Content package.json -Encoding ASCII }
                      & npm install --ignore-scripts --no-fund --no-audit @($Script:Pins.Defuddle) | Out-Host
                      if ($LASTEXITCODE) { throw 'npm install defuddle failed' }
                      "@echo off`r`nnode `"%~dp0node_modules\defuddle\dist\cli.js`" %*" | Set-Content defuddle.cmd -Encoding ASCII
                } finally { Pop-Location }
                Set-UserVar $m 'FRIENDS_DEFUDDLE' (Join-Path $dd 'defuddle.cmd')
            }
            $md = Join-Path $Root 'Tools\markitdown'
            New-Venv $m $md @($Script:Pins.MarkItDown)
            Set-UserVar $m 'FRIENDS_MARKITDOWN' (Join-Path $md '.venv\Scripts\markitdown.exe')
            Write-Step "Open $v as a vault in Obsidian and turn on the Bases core plugin" 'info'
        } }
    coaching = @{ Title = 'Gameplay coaching'; Size = '~2-5 GB'
        Description = 'FFmpeg and a media environment: local speech transcription, HUD reading, heat maps, strat boards.'
        Install = { param($m) Install-Winget $m 'Gyan.FFmpeg' 'ffmpeg'
                    New-Venv $m (Join-Path $Root 'Media') $Script:Pins.MediaPip } }
    trading = @{ Title = 'Paper trading research'; Size = 'small'
        Description = 'Alpaca PAPER keys only. The Friends paper client refuses any non-paper host. Never enter live keys.'
        Install = { param($m)
                    Read-Secret $m 'APCA_API_KEY_ID' 'Alpaca PAPER API key ID (hidden)'
                    Read-Secret $m 'APCA_API_SECRET_KEY' 'Alpaca PAPER API secret (hidden)' } }
    gameguard = @{ Title = 'Game Guard'; Size = 'none'
        Description = 'A scheduled task (every 2 minutes) that pauses AI work while you are playing a game. Needs the Friends source.'
        Install = {
            param($m)
            $src = Get-Source
            $script = if ($src) { Join-Path $src 'autonomy\scheduled\gameguard.ps1' } else { $null }
            if (-not $script -or -not (Test-Path $script)) {
                if ($DryRun) { Write-Step 'would register Friends-GameGuard (needs the source checkout)' 'dry'; return }
                Write-Step 'Game Guard needs the Friends source (-SourcePath / -SourceRepo); skipped' 'warn'; return
            }
            $t = New-ScheduledTaskTrigger -Once -At (Get-Date).AddMinutes(1) -RepetitionInterval (New-TimeSpan -Minutes 2)
            Register-FriendsTask $m 'Friends-GameGuard' $script $t
        } }
    docker = @{ Title = 'MarketNode (Docker)'; Size = '~3 GB + data'
        Description = 'Docker Desktop for the market-data collector. Large; only if you want the trading data pipeline.'
        Install = { param($m) Install-Winget $m 'Docker.DockerDesktop' 'docker' } }
}

# ------------------------------------------------------------------ uninstall
function Invoke-Uninstall {
    $m = Get-Manifest
    foreach ($t in $m.tasks) { if ($DryRun) { Write-Step "would remove scheduled task $t" 'dry' } else { Unregister-ScheduledTask -TaskName $t -Confirm:$false -ErrorAction SilentlyContinue; Write-Step "removed task $t" 'ok' } }
    foreach ($v in $m.envVars) { if ($DryRun) { Write-Step "would remove user variable $v" 'dry' } else { [Environment]::SetEnvironmentVariable($v, $null, 'User'); Write-Step "removed variable $v" 'ok' } }
    foreach ($f in ($m.folders | Sort-Object Length -Descending)) {
        if (-not (Test-Path $f)) { continue }
        if ((Get-ChildItem $f -Recurse -File -ErrorAction SilentlyContinue | Where-Object { $_.FullName -match '\\(Vault|Secrets)\\' }).Count) {
            Write-Step "kept $f (contains your vault or secrets)" 'warn'; continue }
        if ($DryRun) { Write-Step "would delete folder $f" 'dry' } else { Remove-Item $f -Recurse -Force; Write-Step "deleted $f" 'ok' }
    }
    if ($m.winget.Count) { Write-Step ("programs installed via winget were left in place; remove them in Settings > Apps if wanted: " + ($m.winget -join ', ')) 'info' }
    if (-not $DryRun -and (Test-Path $Script:ManifestPath)) { Remove-Item $Script:ManifestPath }
}

# ------------------------------------------------------------------ checklist window
function Show-Checklist {
    Add-Type -AssemblyName System.Windows.Forms, System.Drawing
    $form = New-Object Windows.Forms.Form -Property @{ Text = 'Friends installer'; Width = 720; Height = 600; StartPosition = 'CenterScreen' }
    $intro = New-Object Windows.Forms.Label -Property @{ Text = 'Choose what to install. Everything is optional except Core, and can be re-run or uninstalled later.'; Left = 12; Top = 10; Width = 680; Height = 32 }
    $list = New-Object Windows.Forms.CheckedListBox -Property @{ Left = 12; Top = 46; Width = 680; Height = 230; CheckOnClick = $true }
    $desc = New-Object Windows.Forms.Label -Property @{ Left = 12; Top = 284; Width = 680; Height = 60 }
    $rootLbl = New-Object Windows.Forms.Label -Property @{ Text = 'Install folder:'; Left = 12; Top = 352; Width = 100 }
    $rootBox = New-Object Windows.Forms.TextBox -Property @{ Text = $Root; Left = 120; Top = 350; Width = 470 }
    $srcLbl = New-Object Windows.Forms.Label -Property @{ Text = 'Source (optional):'; Left = 12; Top = 384; Width = 105 }
    $srcBox = New-Object Windows.Forms.TextBox -Property @{ Text = "$SourcePath$SourceRepo"; Left = 120; Top = 382; Width = 470 }
    $dry = New-Object Windows.Forms.CheckBox -Property @{ Text = 'Dry run (show what would happen, change nothing)'; Left = 12; Top = 416; Width = 400 }
    $ok = New-Object Windows.Forms.Button -Property @{ Text = 'Install'; Left = 500; Top = 500; Width = 90; DialogResult = 'OK' }
    $cancel = New-Object Windows.Forms.Button -Property @{ Text = 'Cancel'; Left = 600; Top = 500; Width = 90; DialogResult = 'Cancel' }
    $keys = @($Script:Catalog.Keys)
    foreach ($k in $keys) { $c = $Script:Catalog[$k]; [void]$list.Items.Add(('{0}   ({1})' -f $c.Title, $c.Size), ($k -eq 'core')) }
    $list.add_SelectedIndexChanged({ $desc.Text = $Script:Catalog[$keys[$list.SelectedIndex]].Description })
    $list.add_ItemCheck({ param($s, $e) if ($keys[$e.Index] -eq 'core') { $e.NewValue = 'Checked' } })
    $form.Controls.AddRange(@($intro, $list, $desc, $rootLbl, $rootBox, $srcLbl, $srcBox, $dry, $ok, $cancel))
    $form.AcceptButton = $ok; $form.CancelButton = $cancel
    if ($form.ShowDialog() -ne 'OK') { return $null }
    $sel = @(); for ($i = 0; $i -lt $keys.Count; $i++) { if ($list.GetItemChecked($i)) { $sel += $keys[$i] } }
    $s = $srcBox.Text.Trim()
    return @{ Components = $sel; Root = $rootBox.Text.Trim(); DryRun = $dry.Checked; Source = $s }
}

# ------------------------------------------------------------------ main
if ($Uninstall) { Invoke-Uninstall; return }
if (-not $Components) {
    $choice = Show-Checklist
    if (-not $choice) { Write-Step 'cancelled' 'warn'; return }
    $Components = $choice.Components; $Root = $choice.Root
    if ($choice.DryRun) { $DryRun = $true }
    if ($choice.Source -match '^(https?://|git@)') { $SourceRepo = $choice.Source } elseif ($choice.Source) { $SourcePath = $choice.Source }
}
if ($Components -contains 'all') { $Components = @($Script:Catalog.Keys) }
$unknown = @($Components | Where-Object { -not $Script:Catalog.Contains($_) })
if ($unknown.Count) { throw "unknown component(s): $($unknown -join ', '). Choose from: $($Script:Catalog.Keys -join ', '), all" }
if ($Components -notcontains 'core') { $Components = @('core') + $Components }

$m = Get-Manifest
$m.root = $Root
$results = [ordered]@{}
foreach ($k in $Script:Catalog.Keys) {
    if ($Components -notcontains $k) { continue }
    Write-Step "=== $($Script:Catalog[$k].Title) ==="
    try { & $Script:Catalog[$k].Install $m; $results[$k] = 'ok'; Add-Unique $m 'components' $k }
    catch { $results[$k] = "FAILED: $($_.Exception.Message)"; Write-Step "$k failed: $($_.Exception.Message)" 'fail' }
    Save-Manifest $m
}
Write-Host ''
Write-Step ('summary: ' + (($results.GetEnumerator() | ForEach-Object { "$($_.Key)=$($_.Value)" }) -join '; ')) $(if ($results.Values -match 'FAILED') { 'warn' } else { 'ok' })
if ($DryRun) { Write-Step 'dry run: nothing was changed' 'dry' }
