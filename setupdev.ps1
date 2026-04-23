# ============================================================
#  setupdev.ps1
#
#  COMO RODAR EM QUALQUER PC (cole no Win+R ou no PowerShell):
#  powershell -ep bypass -c "irm bit.ly/SUAURL | iex"
#
#  Após o primeiro setup, em qualquer PC novo basta digitar:
#  pcsetup
# ============================================================

$ErrorActionPreference = "SilentlyContinue"

function Write-Step   { param([string]$msg) Write-Host "[+] $msg" -ForegroundColor Green }
function Write-Warn   { param([string]$msg) Write-Host "[!] $msg" -ForegroundColor Yellow }
function Write-Header { param([string]$msg) Write-Host "`n=== $msg ===" -ForegroundColor Cyan }

# ─── 1. GIT ──────────────────────────────────────────────────
Write-Header "Git"
if (Get-Command git -ErrorAction SilentlyContinue) {
    Write-Step "Git ja instalado: $(git --version)"
} else {
    Write-Step "Instalando Git..."
    winget install --id Git.Git -e --source winget --accept-package-agreements --accept-source-agreements --silent
    $env:PATH += ";C:\Program Files\Git\cmd"
    if (Get-Command git -ErrorAction SilentlyContinue) {
        Write-Step "Git instalado: $(git --version)"
    } else {
        Write-Warn "Git instalado. Reinicie o terminal se o comando nao funcionar."
    }
}

Write-Header "Configurando Git"
$gitName  = Read-Host "Seu nome (ex: Joao Silva)"
$gitEmail = Read-Host "Seu e-mail do GitHub"
git config --global user.name  "$gitName"
git config --global user.email "$gitEmail"
git config --global init.defaultBranch "main"
git config --global color.ui auto
Write-Step "Git configurado!"

# ─── 2. PYTHON ───────────────────────────────────────────────
Write-Header "Python"
if (Get-Command python -ErrorAction SilentlyContinue) {
    Write-Step "Python ja instalado: $(python --version)"
} else {
    Write-Step "Instalando Python 3.12..."
    winget install --id Python.Python.3.12 -e --source winget --accept-package-agreements --accept-source-agreements --silent
    # Atualiza PATH para a sessão atual
    $env:PATH += ";$env:LOCALAPPDATA\Programs\Python\Python312"
    $env:PATH += ";$env:LOCALAPPDATA\Programs\Python\Python312\Scripts"
    if (Get-Command python -ErrorAction SilentlyContinue) {
        Write-Step "Python instalado: $(python --version)"
    } else {
        Write-Warn "Python instalado. Reinicie o terminal se o comando nao funcionar."
    }
}

# ─── 3. GOOGLE ANTIGRAVITY ───────────────────────────────────
Write-Header "Google Antigravity"
python -m pip install antigravity --quiet 2>$null
Write-Step "Antigravity instalado! Rode: python -c 'import antigravity'"

# ─── 4. NODE.JS via FNM ──────────────────────────────────────
Write-Header "Node.js via fnm"
$fnmExe = "$env:APPDATA\fnm\fnm.exe"

if (-not (Test-Path $fnmExe)) {
    Write-Step "Baixando fnm do GitHub (sem admin)..."
    $fnmDir = "$env:APPDATA\fnm"
    New-Item -ItemType Directory -Force -Path $fnmDir | Out-Null
    try {
        Invoke-WebRequest -Uri "https://github.com/Schniz/fnm/releases/latest/download/fnm-windows.zip" `
            -OutFile "$env:TEMP\fnm.zip" -UseBasicParsing
        Expand-Archive -Path "$env:TEMP\fnm.zip" -DestinationPath $fnmDir -Force
        Remove-Item "$env:TEMP\fnm.zip" -Force
        Write-Step "fnm baixado!"
    } catch {
        Write-Warn "Falha ao baixar fnm. Verifique sua conexao."
    }
}

if (Test-Path $fnmExe) {
    $env:PATH += ";$env:APPDATA\fnm"
    $currentPath = [Environment]::GetEnvironmentVariable("PATH", "User")
    if ($currentPath -notlike "*fnm*") {
        [Environment]::SetEnvironmentVariable("PATH", "$currentPath;$env:APPDATA\fnm", "User")
    }

    Write-Step "Instalando Node.js LTS..."
    & $fnmExe install --lts 2>&1 | Out-Null
    & $fnmExe use lts-latest 2>&1 | Out-Null
    $fnmEnv = & $fnmExe env --shell power-shell 2>$null
    if ($fnmEnv) { $fnmEnv | Invoke-Expression }

    if (Get-Command node -ErrorAction SilentlyContinue) {
        Write-Step "Node: $(node --version) | npm: $(npm --version)"
    } else {
        Write-Warn "Node instalado. Reinicie o terminal e rode: fnm use lts-latest"
    }
} else {
    Write-Warn "fnm nao instalado. Node.js indisponivel neste PC."
}

# ─── 5. TEMA ESCURO ──────────────────────────────────────────
Write-Header "Tema escuro"
try {
    $reg = "HKCU:\SOFTWARE\Microsoft\Windows\CurrentVersion\Themes\Personalize"
    Set-ItemProperty -Path $reg -Name "AppsUseLightTheme"    -Value 0 -Type DWord -Force
    Set-ItemProperty -Path $reg -Name "SystemUsesLightTheme" -Value 0 -Type DWord -Force
    Write-Step "Tema escuro ativado!"
} catch { Write-Warn "Nao foi possivel alterar o tema." }

# ─── 6. TASKBAR MINIMALISTA ──────────────────────────────────
Write-Header "Taskbar minimalista"
try {
    $tb = "HKCU:\SOFTWARE\Microsoft\Windows\CurrentVersion\Explorer\Advanced"
    Set-ItemProperty -Path $tb -Name "ShowTaskViewButton" -Value 0 -Type DWord -Force
    Set-ItemProperty -Path $tb -Name "ShowCopilotButton"  -Value 0 -Type DWord -Force
    Set-ItemProperty -Path $tb -Name "ShowCortanaButton"  -Value 0 -Type DWord -Force
    Set-ItemProperty -Path $tb -Name "TaskbarAl"          -Value 0 -Type DWord -Force
    Write-Step "Taskbar simplificada, icones alinhados a esquerda!"
} catch { Write-Warn "Nao foi possivel alterar a taskbar." }

Write-Step "Reiniciando Explorer..."
Stop-Process -Name explorer -Force
Start-Sleep -Seconds 2
Start-Process explorer

# ─── 7. PERFIL DO POWERSHELL (aliases + fnm + pcsetup) ───────
Write-Header "Configurando perfil do PowerShell"
$profileDir = Split-Path $PROFILE
New-Item -ItemType Directory -Force -Path $profileDir | Out-Null

# URL do seu script no GitHub (troque pela sua URL real ou bit.ly)
$scriptUrl = "https://raw.githubusercontent.com/ikermagno-png/setupdev/refs/heads/main/setupdev.ps1"

$profileContent = @"

# ── fnm (Node version manager) ────────────
if (Get-Command fnm -ErrorAction SilentlyContinue) {
    fnm env --shell power-shell | Invoke-Expression
}

# ── setupdev aliases ──────────────────────
function ll    { Get-ChildItem -Force @args }
function gs    { git status }
function ga    { git add @args }
function gc    { git commit -m @args }
function gp    { git push @args }
function gl    { git log --oneline --graph --all }
function serve { python -m http.server 8080 }

# ── pcsetup: roda o script de qualquer PC ─
function pcsetup {
    Write-Host "Baixando e rodando setupdev..." -ForegroundColor Cyan
    Invoke-Expression (Invoke-RestMethod -Uri "$scriptUrl")
}
"@

if (-not (Test-Path $PROFILE) -or -not (Select-String -Path $PROFILE -Pattern "setupdev aliases" -Quiet)) {
    Add-Content -Path $PROFILE -Value $profileContent
    Write-Step "Perfil configurado! Aliases e comando 'pcsetup' disponiveis."
} else {
    Write-Step "Perfil ja configurado, nada alterado."
}

# ─── RESUMO ──────────────────────────────────────────────────
Write-Host "`n========================================" -ForegroundColor Cyan
Write-Host "  Setup concluido!" -ForegroundColor Cyan
Write-Host "========================================`n" -ForegroundColor Cyan
Write-Host @"
  [GIT]        gs / ga / gc / gp / gl
  [PYTHON]     python --version
  [NODE]       node --version  (reinicie o terminal)
  [ANTIGRAV]   python -c 'import antigravity'
  [ALIASES]    ll, serve
  [PROXIMA VEZ] digite apenas:  pcsetup

  Cole no Win+R para rodar em um PC zerado:
  powershell -ep bypass -c "irm bit.ly/SUAURL | iex"

  Reinicie o terminal para tudo funcionar!
"@ -ForegroundColor White
