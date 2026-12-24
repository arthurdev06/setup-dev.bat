@echo off
setlocal
chcp 65001 >nul
title Setup de Programacao - Windows (dez/2026)
set "SETUP_FILE=%~f0"
powershell -NoProfile -ExecutionPolicy Bypass -Command "$t=[IO.File]::ReadAllText($env:SETUP_FILE,[Text.Encoding]::UTF8); $m='#'+'#PS-INICIO'; $i=$t.LastIndexOf($m); Invoke-Expression $t.Substring($i)"
echo.
pause
exit /b

##PS-INICIO
# =====================================================================
#  SETUP DE PROGRAMACAO PARA WINDOWS  -  dezembro de 2026
#  Rode com DUPLO CLIQUE, SEM "Executar como administrador".
#  Quando o Windows pedir permissao (janela "Sim/Nao"), clique em Sim.
#  Pode rodar de novo quantas vezes quiser: o que ja estiver instalado
#  e apenas atualizado ou pulado.
# =====================================================================

[Console]::OutputEncoding = [Text.Encoding]::UTF8
$ErrorActionPreference = 'Continue'
$ProgressPreference = 'SilentlyContinue'

$global:Ok = New-Object System.Collections.ArrayList
$global:Falhas = New-Object System.Collections.ArrayList
$global:Avisos = New-Object System.Collections.ArrayList
$LogFile = Join-Path $env:USERPROFILE 'setup-dev-log.txt'
$LocalBin = Join-Path $env:USERPROFILE '.local\bin'

function Titulo([string]$t) {
    Write-Host ''
    Write-Host ('=' * 64) -ForegroundColor DarkCyan
    Write-Host "  $t" -ForegroundColor Cyan
    Write-Host ('=' * 64) -ForegroundColor DarkCyan
}

function Instalar([string]$Id, [string]$Nome, [string[]]$Extra = @()) {
    Write-Host ''
    Write-Host "-> $Nome  [$Id]" -ForegroundColor Yellow
    $a = @('install', '--id', $Id, '-e', '--source', 'winget',
           '--accept-package-agreements', '--accept-source-agreements',
           '--disable-interactivity', '--silent') + $Extra
    & winget @a
    $c = $LASTEXITCODE
    # 0 = instalado | -1978335189 = ja na ultima versao | -1978335135 = ja instalado
    if ($c -eq 0 -or $c -eq -1978335189 -or $c -eq -1978335135) {
        [void]$global:Ok.Add($Nome)
    } else {
        [void]$global:Falhas.Add("$Nome (winget codigo $c)")
        Write-Host "   !! $Nome falhou (codigo $c). O script continua." -ForegroundColor Red
    }
}

function Atualizar-Path {
    $m = [Environment]::GetEnvironmentVariable('Path', 'Machine')
    $u = [Environment]::GetEnvironmentVariable('Path', 'User')
    $env:Path = "$m;$u;$LocalBin"
}

function Adicionar-PathUsuario([string]$Dir) {
    $u = [Environment]::GetEnvironmentVariable('Path', 'User')
    if (-not $u) { $u = '' }
    $partes = $u -split ';' | Where-Object { $_ -ne '' }
    if ($partes -notcontains $Dir) {
        [Environment]::SetEnvironmentVariable('Path', (($partes + $Dir) -join ';'), 'User')
    }
}

function Tem([string]$cmd) { [bool](Get-Command $cmd -ErrorAction SilentlyContinue) }

# ---------------------------------------------------------------------
# 0. Verificacoes
# ---------------------------------------------------------------------
Titulo 'Setup de programação — Windows'

$admin = ([Security.Principal.WindowsPrincipal][Security.Principal.WindowsIdentity]::GetCurrent()).IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)
if ($admin) {
    Write-Host ''
    Write-Host 'Você abriu como ADMINISTRADOR. Feche e rode de novo com duplo clique normal.' -ForegroundColor Red
    Write-Host '(Como administrador o winget recusa pacotes do usuário — foi o erro do Claude Code.)' -ForegroundColor Red
    return
}

if (-not (Tem 'winget')) {
    Write-Host 'O winget não foi encontrado. Instale o "Instalador de Aplicativo" (App Installer)' -ForegroundColor Red
    Write-Host 'pela Microsoft Store e rode este arquivo de novo.' -ForegroundColor Red
    Start-Process 'ms-windows-store://pdp/?ProductId=9NBLGGH4NNS1'
    return
}

# ---------------------------------------------------------------------
# 1. Perguntas (todas agora, depois pode sair de perto do PC)
# ---------------------------------------------------------------------
Write-Host ''
Write-Host 'Escolha o pacote:' -ForegroundColor White
Write-Host '  [1] ESSENCIAL  — terminal bonito, Git, VS Code, Node.js, Python, ferramentas de linha de comando, Claude Code'
Write-Host '  [2] COMPLETO   — tudo do 1 + Go, Java, .NET, Rust (com Build Tools do C++), WSL, Docker, PowerToys'
Write-Host '                   (o 2 baixa bem mais — uns 10 a 15 GB — e pede reiniciar no final)' -ForegroundColor DarkGray
do { $perfil = (Read-Host 'Digite 1 ou 2').Trim() } until ($perfil -in @('1', '2'))
$completo = ($perfil -eq '2')

Write-Host ''
Write-Host 'Configuração do Git (aparece como autor dos seus commits). Pode deixar em branco para pular.' -ForegroundColor White
$gitNome = (Read-Host 'Seu nome (ex.: Arthur Rocha)').Trim()
$gitEmail = (Read-Host 'Seu e-mail (de preferência o mesmo do GitHub)').Trim()

$usarNeovim = (Read-Host 'Instalar Neovim com LazyVim e Catppuccin? [S/n]') -notmatch '^\s*n'

try { Start-Transcript -Path $LogFile -Append | Out-Null } catch { }

# PowerShell bloqueia scripts por padrao, o que quebra npm/pnpm no terminal.
# RemoteSigned (so para o seu usuario) e o padrao recomendado para quem programa.
Titulo 'Liberando scripts locais no PowerShell (RemoteSigned, só seu usuário)'
try { Set-ExecutionPolicy -Scope CurrentUser -ExecutionPolicy RemoteSigned -Force -ErrorAction Stop; Write-Host 'OK' }
catch { [void]$global:Avisos.Add('Não consegui ajustar a política de execução do PowerShell.') }

Titulo 'Atualizando o catálogo do winget'
winget source update --disable-interactivity

# ---------------------------------------------------------------------
# 2. Terminal e shell
# ---------------------------------------------------------------------
Titulo 'Terminal: Windows Terminal + PowerShell 7 + Oh My Posh + fonte Nerd Font'
if (Get-AppxPackage -Name 'Microsoft.WindowsTerminal' -ErrorAction SilentlyContinue) {
    Write-Host '-> Windows Terminal já vem instalado no seu Windows. Pulando.' -ForegroundColor Yellow
    [void]$global:Ok.Add('Windows Terminal (já instalado)')
} else {
    Instalar 'Microsoft.WindowsTerminal' 'Windows Terminal'
}
Instalar 'Microsoft.PowerShell'          'PowerShell 7'
Instalar 'JanDeDobbeleer.OhMyPosh'       'Oh My Posh (prompt bonito)'
Instalar 'DEVCOM.JetBrainsMonoNerdFont'  'Fonte JetBrainsMono Nerd Font'

# ---------------------------------------------------------------------
# 3. Base: Git, GitHub, editor
# ---------------------------------------------------------------------
Titulo 'Base: Git, GitHub CLI, VS Code, 7-Zip'
Instalar 'Git.Git'                     'Git (inclui Git Bash)'
Instalar 'GitHub.cli'                  'GitHub CLI (gh)'
Instalar 'Microsoft.VisualStudioCode'  'Visual Studio Code'
Instalar '7zip.7zip'                   '7-Zip'

# ---------------------------------------------------------------------
# 4. Linguagens principais
# ---------------------------------------------------------------------
Titulo 'JavaScript/TypeScript: Node.js LTS, pnpm, Bun'
Instalar 'OpenJS.NodeJS.LTS'  'Node.js LTS (inclui npm)'
Instalar 'pnpm.pnpm'          'pnpm'
Instalar 'Oven-sh.Bun'        'Bun'

Titulo 'Python: uv (gerencia Python, pacotes e ambientes)'
Instalar 'astral-sh.uv' 'uv'

# ---------------------------------------------------------------------
# 5. Ferramentas de linha de comando
# ---------------------------------------------------------------------
Titulo 'Ferramentas de terminal'
Instalar 'BurntSushi.ripgrep.MSVC'  'ripgrep (busca em arquivos: rg)'
Instalar 'sharkdp.fd'               'fd (acha arquivos)'
Instalar 'junegunn.fzf'             'fzf (busca interativa)'
Instalar 'ajeetdsouza.zoxide'       'zoxide (cd inteligente: z)'
Instalar 'sharkdp.bat'              'bat (cat com cores)'
Instalar 'eza-community.eza'        'eza (ls com ícones)'
Instalar 'jqlang.jq'                'jq (lê JSON)'
Instalar 'JesseDuffield.lazygit'    'lazygit (Git visual no terminal)'
Instalar 'Gyan.FFmpeg'              'FFmpeg (áudio/vídeo)'
Instalar 'yt-dlp.yt-dlp'            'yt-dlp (baixa vídeos)'

# ---------------------------------------------------------------------
# 6. Pacote completo
# ---------------------------------------------------------------------
if ($completo) {
    Titulo 'Extras: Go, Java, .NET'
    Instalar 'GoLang.Go'                       'Go'
    Instalar 'EclipseAdoptium.Temurin.25.JDK'  'Java 25 (Temurin JDK)'
    Instalar 'Microsoft.DotNet.SDK.10'         '.NET 10 SDK (C#)'

    Titulo 'Rust (precisa das Build Tools do C++ — download grande, demora)'
    Instalar 'Microsoft.VisualStudio.BuildTools' 'Build Tools do Visual Studio (C++)' @(
        '--override', '--wait --passive --norestart --add Microsoft.VisualStudio.Workload.VCTools --includeRecommended')
    Instalar 'Rustlang.Rustup' 'Rust (rustup)'

    Titulo 'Linux e containers: WSL + Docker Desktop'
    Instalar 'Microsoft.WSL'          'WSL (Linux dentro do Windows)'
    Instalar 'Docker.DockerDesktop'   'Docker Desktop'

    Titulo 'Produtividade'
    Instalar 'Microsoft.PowerToys'    'PowerToys'
}

Atualizar-Path

# ---------------------------------------------------------------------
# 7. Claude Code (instalador oficial, atualiza sozinho)
# ---------------------------------------------------------------------
Titulo 'Claude Code'
if ((Tem 'claude') -or (Test-Path (Join-Path $LocalBin 'claude.exe'))) {
    Write-Host 'Claude Code já está instalado. Pulando.'
    [void]$global:Ok.Add('Claude Code (já instalado)')
} else {
    powershell -NoProfile -ExecutionPolicy Bypass -Command "irm https://claude.ai/install.ps1 | iex"
    if (Test-Path (Join-Path $LocalBin 'claude.exe')) { [void]$global:Ok.Add('Claude Code') }
    else { [void]$global:Falhas.Add('Claude Code (rode depois: irm https://claude.ai/install.ps1 | iex)') }
}
# Pasta usada pelo Claude Code e pelo uv: coloca no PATH (resolve o "claude nao reconhecido")
Adicionar-PathUsuario $LocalBin
Atualizar-Path

# ---------------------------------------------------------------------
# 8. Python + ferramentas Python
# ---------------------------------------------------------------------
Titulo 'Instalando o Python (última versão estável) pelo uv'
if (Tem 'uv') {
    uv python install --default
    if ($LASTEXITCODE -ne 0) { uv python install --preview --default }
    if ($LASTEXITCODE -eq 0) { [void]$global:Ok.Add('Python (via uv)') } else { [void]$global:Falhas.Add('Python via uv') }

    Write-Host ''
    Write-Host '-> MarkItDown (converte PDF/Word/Excel/PowerPoint em Markdown)' -ForegroundColor Yellow
    uv tool install 'markitdown[all]'
    if ($LASTEXITCODE -eq 0) { [void]$global:Ok.Add('MarkItDown') } else { [void]$global:Avisos.Add('MarkItDown não instalou (rode depois: uv tool install "markitdown[all]")') }
} else {
    [void]$global:Falhas.Add('uv não encontrado — Python não foi instalado')
}

# ---------------------------------------------------------------------
# 9. Pequenos ajustes por linguagem
# ---------------------------------------------------------------------
if ($completo -and (Tem 'rustup')) {
    Titulo 'Rust: deixando a versão estável como padrão'
    rustup default stable
}

if (Tem 'git') {
    Titulo 'Configurando o Git'
    if ($gitNome)  { git config --global user.name  "$gitNome" }
    if ($gitEmail) { git config --global user.email "$gitEmail" }
    git config --global init.defaultBranch main
    git config --global core.autocrlf true
    Write-Host 'OK (branch padrão: main)'
}

# ---------------------------------------------------------------------
# 10. Visual: perfil do PowerShell 7
# ---------------------------------------------------------------------
Titulo 'Deixando o PowerShell 7 bonito (tema Catppuccin Mocha)'
if (Tem 'pwsh') {
    $perfilPs = (& pwsh -NoProfile -Command '$PROFILE').Trim()
    $bloco = @'
# >>> setup-dev >>>
if (Get-Command oh-my-posh -ErrorAction SilentlyContinue) {
    oh-my-posh init pwsh --config 'https://raw.githubusercontent.com/JanDeDobbeleer/oh-my-posh/main/themes/catppuccin_mocha.omp.json' | Invoke-Expression
}
if (Get-Command zoxide -ErrorAction SilentlyContinue) {
    Invoke-Expression (& { (zoxide init powershell | Out-String) })
}
try {
    Set-PSReadLineOption -PredictionSource HistoryAndPlugin -PredictionViewStyle ListView
    Set-PSReadLineKeyHandler -Key Tab -Function MenuComplete
} catch { }
if (Get-Command eza -ErrorAction SilentlyContinue) {
    function ll { eza -la --icons --git --group-directories-first @args }
    function lt { eza --tree --level=2 --icons @args }
}
# <<< setup-dev <<<
'@
    $dirPerfil = Split-Path $perfilPs -Parent
    if (-not (Test-Path $dirPerfil)) { New-Item -ItemType Directory -Path $dirPerfil -Force | Out-Null }
    $atual = ''
    if (Test-Path $perfilPs) { $atual = [IO.File]::ReadAllText($perfilPs) }
    $atual = [regex]::Replace($atual, '(?s)# >>> setup-dev >>>.*?# <<< setup-dev <<<\r?\n?', '')
    [IO.File]::WriteAllText($perfilPs, ($atual.TrimEnd() + "`r`n`r`n" + $bloco + "`r`n").TrimStart(), (New-Object Text.UTF8Encoding($true)))
    Write-Host "OK -> $perfilPs"
} else {
    [void]$global:Avisos.Add('PowerShell 7 não encontrado: perfil bonito não configurado.')
}

# ---------------------------------------------------------------------
# 11. Visual: Windows Terminal
# ---------------------------------------------------------------------
Titulo 'Configurando o Windows Terminal (PowerShell 7 padrão, fonte e tema)'
$pwshGuid = '{574e775e-4f2a-5b96-ac1e-a2962a402336}'
$fragDir = Join-Path $env:LOCALAPPDATA 'Microsoft\Windows Terminal\Fragments\SetupDev'
New-Item -ItemType Directory -Path $fragDir -Force | Out-Null
$fragmento = @'
{
  "profiles": [
    {
      "updates": "{574e775e-4f2a-5b96-ac1e-a2962a402336}",
      "font": { "face": "JetBrainsMono Nerd Font", "size": 11 },
      "colorScheme": "Catppuccin Mocha",
      "opacity": 95,
      "useAcrylic": true
    }
  ],
  "schemes": [
    {
      "name": "Catppuccin Mocha",
      "cursorColor": "#F5E0DC",
      "selectionBackground": "#585B70",
      "background": "#1E1E2E",
      "foreground": "#CDD6F4",
      "black": "#45475A",
      "red": "#F38BA8",
      "green": "#A6E3A1",
      "yellow": "#F9E2AF",
      "blue": "#89B4FA",
      "purple": "#F5C2E7",
      "cyan": "#94E2D5",
      "white": "#BAC2DE",
      "brightBlack": "#585B70",
      "brightRed": "#F38BA8",
      "brightGreen": "#A6E3A1",
      "brightYellow": "#F9E2AF",
      "brightBlue": "#89B4FA",
      "brightPurple": "#F5C2E7",
      "brightCyan": "#94E2D5",
      "brightWhite": "#A6ADC8"
    }
  ]
}
'@
[IO.File]::WriteAllText((Join-Path $fragDir 'setup-dev.json'), $fragmento, (New-Object Text.UTF8Encoding($false)))
Write-Host 'OK: tema e fonte aplicados no perfil do PowerShell 7.'

$wtSettings = Join-Path $env:LOCALAPPDATA 'Packages\Microsoft.WindowsTerminal_8wekyb3d8bbwe\LocalState\settings.json'
if (Test-Path $wtSettings) {
    Copy-Item $wtSettings "$wtSettings.backup-setup-dev" -Force
    $txt = [IO.File]::ReadAllText($wtSettings)
    if ($txt -match '"defaultProfile"\s*:\s*"[^"]*"') {
        $txt = [regex]::Replace($txt, '"defaultProfile"\s*:\s*"[^"]*"', ('"defaultProfile": "' + $pwshGuid + '"'))
        [IO.File]::WriteAllText($wtSettings, $txt, (New-Object Text.UTF8Encoding($false)))
        Write-Host 'OK: PowerShell 7 agora abre por padrão (backup salvo ao lado do settings.json).'
    }
} else {
    [void]$global:Avisos.Add('Windows Terminal: abra uma vez e, em Configurações > Inicialização > Perfil padrão, escolha "PowerShell" (o preto, versão 7).')
}

# ---------------------------------------------------------------------
# 12. VS Code: extensões e configurações
# ---------------------------------------------------------------------
Titulo 'VS Code: extensões e tema'
if (Tem 'code') {
    $extensoes = @(
        'Catppuccin.catppuccin-vsc',          # tema
        'Catppuccin.catppuccin-vsc-icons',    # ícones
        'anthropic.claude-code',              # Claude Code dentro do VS Code
        'esbenp.prettier-vscode',             # formata JS/TS/HTML/CSS
        'dbaeumer.vscode-eslint',             # aponta erros em JS/TS
        'bradlc.vscode-tailwindcss',          # Tailwind (React/Lovable)
        'ms-python.python',                   # Python
        'charliermarsh.ruff',                 # formata/lint Python
        'usernamehw.errorlens',               # erros na própria linha
        'eamodio.gitlens',                    # Git turbinado
        'yzhang.markdown-all-in-one',         # Markdown
        'christian-kohler.path-intellisense', # autocompletar caminhos
        'ms-vscode-remote.remote-wsl'         # abrir projetos do WSL
    )
    if ($completo) { $extensoes += @('golang.go', 'rust-lang.rust-analyzer', 'vscjava.vscode-java-pack', 'ms-dotnettools.csdevkit', 'ms-azuretools.vscode-containers') }
    foreach ($e in $extensoes) {
        Write-Host "-> $e" -ForegroundColor Yellow
        & code --install-extension $e --force 2>&1 | Out-Null
    }
    [void]$global:Ok.Add("Extensões do VS Code ($($extensoes.Count))")

    $vsSettings = Join-Path $env:APPDATA 'Code\User\settings.json'
    if (-not (Test-Path $vsSettings)) {
        New-Item -ItemType Directory -Path (Split-Path $vsSettings -Parent) -Force | Out-Null
        $cfg = @'
{
  "workbench.colorTheme": "Catppuccin Mocha",
  "workbench.iconTheme": "catppuccin-mocha",
  "editor.fontFamily": "'JetBrainsMono Nerd Font', Consolas, monospace",
  "editor.fontLigatures": true,
  "editor.fontSize": 14,
  "editor.formatOnSave": true,
  "editor.defaultFormatter": "esbenp.prettier-vscode",
  "[python]": { "editor.defaultFormatter": "charliermarsh.ruff" },
  "editor.minimap.enabled": false,
  "editor.bracketPairColorization.enabled": true,
  "editor.guides.bracketPairs": "active",
  "editor.cursorSmoothCaretAnimation": "on",
  "files.autoSave": "onFocusChange",
  "terminal.integrated.fontFamily": "'JetBrainsMono Nerd Font'",
  "terminal.integrated.defaultProfile.windows": "PowerShell",
  "git.autofetch": true,
  "git.confirmSync": false
}
'@
        [IO.File]::WriteAllText($vsSettings, $cfg, (New-Object Text.UTF8Encoding($false)))
        Write-Host 'OK: configurações do VS Code criadas.'
    } else {
        [void]$global:Avisos.Add('VS Code já tinha configurações; não mexi. Tema: Ctrl+K Ctrl+T > Catppuccin Mocha.')
    }
} else {
    [void]$global:Avisos.Add('Comando "code" não encontrado agora; abra o VS Code e instale o tema Catppuccin pela aba Extensões.')
}

function Configurar-Neovim {
    $ErrorActionPreference = 'Stop'
    $origem = Join-Path (Split-Path -Parent $env:SETUP_FILE) 'nvim'
    $destino = Join-Path $env:LOCALAPPDATA 'nvim'
    $tmp = Join-Path $env:LOCALAPPDATA ("setup-nvim-" + [guid]::NewGuid())
    $novo = Join-Path $tmp 'novo'
    $sufixo = Get-Date -Format '.bak-yyyyMMdd-HHmmss-fff'
    New-Item -ItemType Directory -Path $tmp | Out-Null
    try {
        if (!(Test-Path -LiteralPath "$origem\init.lua")) {
            Invoke-WebRequest -UseBasicParsing 'https://codeload.github.com/arthurdev06/setup-dev.bat/zip/refs/heads/main' -OutFile "$tmp\repo.zip"
            Expand-Archive -LiteralPath "$tmp\repo.zip" -DestinationPath $tmp
            $origem = "$tmp\setup-dev.bat-main\nvim"
        }
        if (!(Test-Path -LiteralPath "$origem\init.lua")) { throw 'Configuração nvim ausente' }
        Copy-Item -LiteralPath $origem -Destination $novo -Recurse -Force
        [IO.File]::WriteAllText((Join-Path $novo '.setup-dev'), 'setup-dev.bat')
        if (Test-Path -LiteralPath $destino) {
            if (Test-Path -LiteralPath "$destino\.setup-dev") {
                $meus = 'lua\plugins\meus.lua'
                if (Test-Path -LiteralPath "$destino\$meus") {
                    Copy-Item -LiteralPath "$destino\$meus" -Destination "$novo\$meus" -Force
                }
            } elseif (Test-Path -LiteralPath "$destino-data") {
                Move-Item -LiteralPath "$destino-data" -Destination "$destino-data$sufixo"
            }
            Move-Item -LiteralPath $destino -Destination "$destino$sufixo"
            Write-Host "Backup: $destino$sufixo"
        }
        try { Move-Item -LiteralPath $novo -Destination $destino }
        catch {
            if (Test-Path -LiteralPath "$destino$sufixo") {
                Move-Item -LiteralPath "$destino$sufixo" -Destination $destino
            }
            throw
        }
    } finally {
        Remove-Item -LiteralPath $tmp -Recurse -Force
    }
}

if ($usarNeovim) {
    Titulo 'Neovim + LazyVim'
    Instalar 'Neovim.Neovim' 'Neovim'
    Instalar 'Zig.Zig' 'Zig (compilador para Tree-sitter)'
    Atualizar-Path
    try {
        if (!(Tem 'tree-sitter')) {
            npm.cmd install -g tree-sitter-cli
            if ($LASTEXITCODE) { throw 'Falha ao instalar tree-sitter-cli' }
        }
        nvim --clean --headless "+lua if vim.fn.has('nvim-0.11.2') == 0 then vim.cmd('cquit') end" +qa
        if ($LASTEXITCODE) { throw 'É necessário Neovim 0.11.2 ou superior' }
        Configurar-Neovim
        nvim --headless '+Lazy! sync' '+Lazy! load mason.nvim' "+lua dofile(vim.fn.stdpath('config') .. '/verificar.lua')" +qa
        if ($LASTEXITCODE) { throw 'Confira os plugins e o Mason' }
        [void]$global:Ok.Add('LazyVim e Catppuccin (nvim, Ctrl+n abre a árvore)')
    } catch {
        [void]$global:Falhas.Add("Neovim: $_")
    }
}

# ---------------------------------------------------------------------
# 13. Resumo
# ---------------------------------------------------------------------
Titulo 'RESUMO'
Write-Host ''
Write-Host "Deu certo ($($global:Ok.Count)):" -ForegroundColor Green
$global:Ok | ForEach-Object { Write-Host "  + $_" -ForegroundColor Green }
if ($global:Avisos.Count) {
    Write-Host ''
    Write-Host 'Avisos:' -ForegroundColor Yellow
    $global:Avisos | ForEach-Object { Write-Host "  ! $_" -ForegroundColor Yellow }
}
if ($global:Falhas.Count) {
    Write-Host ''
    Write-Host 'Falharam (rode o arquivo de novo; se repetir, me mande o log):' -ForegroundColor Red
    $global:Falhas | ForEach-Object { Write-Host "  x $_" -ForegroundColor Red }
}
Write-Host ''
Write-Host 'PRÓXIMOS PASSOS' -ForegroundColor Cyan
if ($completo) { Write-Host '  0. REINICIE o PC (WSL e Docker precisam). Depois, para ter Ubuntu: wsl --install -d Ubuntu' }
Write-Host '  1. Feche esta janela e abra o "Terminal" pelo menu Iniciar.'
Write-Host '  2. Teste:  node -v   pnpm -v   python --version   git --version   claude --version'
Write-Host '  3. Conecte o GitHub:  gh auth login'
Write-Host '  4. Entre no Claude Code:  claude'
Write-Host ''
Write-Host "Log completo: $LogFile" -ForegroundColor DarkGray
try { Stop-Transcript | Out-Null } catch { }
