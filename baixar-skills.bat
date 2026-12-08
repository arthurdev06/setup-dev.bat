@echo off
setlocal
chcp 65001 >nul
title Baixar Claude Skills
set "SELF=%~f0"
powershell -NoProfile -ExecutionPolicy Bypass -Command "$t=[IO.File]::ReadAllText($env:SELF,[Text.Encoding]::UTF8); $m='#'+'#PS-INICIO'; $i=$t.LastIndexOf($m); Invoke-Expression $t.Substring($i)"
set "RC=%errorlevel%"
if not defined BS_MODO (
    echo.
    pause
)
exit /b %RC%

##PS-INICIO
# =====================================================================
#  BAIXAR CLAUDE SKILLS
#  Instala no Claude Code do PC (%USERPROFILE%\.claude\skills\) as skills
#  do guia "As 50 melhores Claude Skills" (Asimov) e as dos posts salvos
#  do Instagram, direto dos repositórios originais no GitHub.
#  Precisa de Git e Node.js (o setup-dev.bat instala os dois).
#  Rodar de novo ATUALIZA tudo.
#
#  Sem menu (para automação e CI):  set BS_MODO=1..6  antes de rodar.
#    1 tudo | 2 recomendado | 3 categorias (BS_CATEGORIAS=1,4) |
#    4 diagnóstico | 5 checar catálogo | 6 remover
# =====================================================================

[Console]::OutputEncoding = [Text.Encoding]::UTF8
$ErrorActionPreference = 'Continue'
$ProgressPreference = 'SilentlyContinue'

$Casa      = if ($env:USERPROFILE) { $env:USERPROFILE } else { $HOME }
$Claude    = Join-Path $Casa '.claude'
$Destino   = Join-Path $Claude 'skills'
$Manifesto = Join-Path $Claude 'skills-baixadas-pelo-script.txt'
$Tmp       = Join-Path ([IO.Path]::GetTempPath()) 'baixar-skills'
$LogFile   = Join-Path $Casa 'baixar-skills-log.txt'
$EsteRepo  = 'arthurdev06/setup-dev.bat'

$Categorias = [ordered]@{
    base     = 'Base e produtividade'
    plan     = 'Planejamento e specs'
    code     = 'Código, testes e segurança'
    design   = 'Design e front-end'
    conteudo = 'Escrita, conteúdo e marketing'
    video    = 'Vídeo, áudio e animação'
    memoria  = 'Memória, notas e economia de tokens'
}

# ---------------------------------------------------------------------
# CATÁLOGO
#   Tipo   skill  = copia pastas com SKILL.md (Inc: caminhos; * pega todas; '' = repo inteiro)
#          plugin = claude plugin marketplace add + install (Id = plugin@marketplace)
#          npx    = instalador oficial via npx
#          winget = programa do Windows
#   Nicho  = fica de fora no modo Recomendado
#   Requer = programas que a skill usa para funcionar (só avisa se faltar)
#   Depois = passo extra depois de instalar
#   Fonte  = de onde veio a indicação
# ---------------------------------------------------------------------
$Catalogo = @(
    # --- Base e produtividade ---
    @{ Nome='Find Skills'; Cat='base'; Tipo='skill'; Repo='vercel-labs/skills'; Inc=@('skills/find-skills'); Fonte='Asimov #01' }
    @{ Nome='Skills oficiais da Anthropic (Skill Creator, DOCX, PDF, PPTX, XLSX, Frontend Design...)'; Cat='base'; Tipo='skill'; Repo='anthropics/skills'; Inc=@('skills/*'); Fonte='Asimov #02,18,24-27,30,31,34-40,45,49,50; @gestordeaudiencia; @artem.novitckii' }
    @{ Nome='Superpowers'; Cat='base'; Tipo='skill'; Repo='obra/superpowers'; Inc=@('skills/*'); Fonte='Asimov #03' }
    @{ Nome='Caveman'; Cat='base'; Tipo='skill'; Repo='JuliusBrussee/caveman'; Inc=@('skills/*'); Fonte='Asimov #06' }
    @{ Nome='Last30Days'; Cat='base'; Tipo='skill'; Repo='mvanhorn/last30days-skill'; Inc=@('skills/last30days'); Fonte='Asimov #07' }
    @{ Nome='Karpathy Guidelines'; Cat='base'; Tipo='skill'; Repo='multica-ai/andrej-karpathy-skills'; Inc=@('skills/karpathy-guidelines'); Fonte='Asimov #33' }
    @{ Nome='I Have ADHD (resposta primeiro, sem enrolação)'; Cat='base'; Tipo='skill'; Repo='ayghri/i-have-adhd'; Inc=@('skills/i-have-adhd'); Fonte='@artem.novitckii' }
    @{ Nome='Prompt Master (prompts para qualquer ferramenta de IA)'; Cat='base'; Tipo='skill'; Repo='nidhinjs/prompt-master'; Inc=@(''); Pasta='prompt-master'; Fonte='@artem.novitckii' }

    # --- Planejamento e specs ---
    @{ Nome='Planning With Files'; Cat='plan'; Tipo='skill'; Repo='OthmanAdi/planning-with-files'; Inc=@('skills/planning-with-files'); Fonte='Asimov #09; @artem.novitckii' }
    @{ Nome='OpenSpec'; Cat='plan'; Tipo='skill'; Repo='Fission-AI/OpenSpec'; Inc=@('skills/*'); Fonte='Asimov #10' }
    @{ Nome='Spec-Driven Development'; Cat='plan'; Tipo='skill'; Repo='FredAntB/Spec-Driven-Development'; Inc=@(''); Pasta='spec-driven-development'; Fonte='Asimov #11' }
    @{ Nome='Allium'; Cat='plan'; Tipo='skill'; Repo='juxt/allium'; Inc=@('skills/*'); Fonte='Asimov #12' }
    @{ Nome='BMAD Skills'; Cat='plan'; Tipo='skill'; Repo='aj-geddes/claude-code-bmad-skills'; Inc=@('bmad-planning-orchestrator/skills/*'); Fonte='Asimov #14' }
    @{ Nome='GSD / Get Shit Done (comandos /gsd)'; Cat='plan'; Tipo='npx'; Pacote='get-shit-done-cc'; Args=@('--claude', '--global'); Remover=@('--claude', '--global', '--uninstall'); Fonte='Asimov #08' }
    @{ Nome='PAUL (comandos /paul)'; Cat='plan'; Tipo='npx'; Pacote='paul-framework'; Args=@('--global'); Fonte='Asimov #13' }

    # --- Código, testes e segurança ---
    @{ Nome='Grill Me, Git Guardrails, Improve Codebase Architecture'; Cat='code'; Tipo='skill'; Repo='mattpocock/skills'; Inc=@('skills/productivity/grill-me', 'skills/misc/git-guardrails-claude-code', 'skills/engineering/improve-codebase-architecture'); Fonte='Asimov #04,05,17' }
    @{ Nome='Claude Code Kit'; Cat='code'; Tipo='skill'; Repo='blencorp/claude-code-kit'; Inc=@('cli/core/skills/*', 'cli/kits/*/skills/*'); Fonte='Asimov #15' }
    @{ Nome='Playwright Skill'; Cat='code'; Tipo='skill'; Repo='lackeyjb/playwright-skill'; Inc=@('skills/playwright-skill'); Fonte='Asimov #28' }
    @{ Nome='Firecrawl'; Cat='code'; Tipo='skill'; Repo='firecrawl/cli'; Inc=@('skills/firecrawl-agent'); Fonte='Asimov #41'; Obs='precisa de conta/API key do Firecrawl' }
    @{ Nome='Printing Press'; Cat='code'; Tipo='skill'; Repo='mvanhorn/cli-printing-press'; Inc=@('skills/printing-press'); Fonte='Asimov #42' }
    @{ Nome='oh-my-claudecode (vários agentes trabalhando juntos)'; Cat='code'; Tipo='plugin'; Repo='Yeachan-Heo/oh-my-claudecode'; Id='oh-my-claudecode@omc'; Legado=$true; Obs='na primeira vez, digite /omc-setup dentro do claude' }
    @{ Nome='Chrome DevTools MCP (Claude controla e inspeciona o Chrome)'; Cat='code'; Tipo='plugin'; Repo='ChromeDevTools/chrome-devtools-mcp'; Id='chrome-devtools-mcp@chrome-devtools-plugins'; Legado=$true; Depois={ param($alvo) Instalar-ChromeSeFaltar } }
    @{ Nome='Understand Anything (mapa interativo de qualquer código)'; Cat='code'; Tipo='plugin'; Repo='Egonex-AI/Understand-Anything'; Id='understand-anything@understand-anything'; Fonte='@artem.novitckii' }
    @{ Nome='Jeff Allan Claude Skills'; Cat='code'; Tipo='skill'; Repo='jeffallan/claude-skills'; Inc=@('plugin/skills/*'); Nicho=$true; Fonte='Asimov #16' }
    @{ Nome='Trail of Bits Security'; Cat='code'; Tipo='skill'; Repo='trailofbits/skills'; Inc=@('plugins/*/skills/*'); Nicho=$true; Fonte='Asimov #29' }
    @{ Nome='Axiom (iOS/macOS)'; Cat='code'; Tipo='skill'; Repo='CharlesWiltgen/Axiom'; Inc=@('.claude-plugin/plugins/axiom/skills/*'); Nicho=$true; Fonte='Asimov #32'; Obs='só funciona em Mac com Xcode' }

    # --- Design e front-end ---
    @{ Nome='Vercel: Web Design, React Best Practices, Composition'; Cat='design'; Tipo='skill'; Repo='vercel-labs/agent-skills'; Inc=@('skills/web-design-guidelines', 'skills/react-best-practices', 'skills/composition-patterns'); Fonte='Asimov #19-21' }
    @{ Nome='UI UX Pro Max'; Cat='design'; Tipo='skill'; Repo='nextlevelbuilder/ui-ux-pro-max-skill'; Inc=@('.claude/skills/*'); Fonte='Asimov #22' }
    @{ Nome='Impeccable'; Cat='design'; Tipo='skill'; Repo='pbakaus/impeccable'; Inc=@('.claude/skills/impeccable'); Fonte='Asimov #23' }
    @{ Nome='Taste Skill (sites com cara de estúdio)'; Cat='design'; Tipo='skill'; Repo='Leonxlnx/taste-skill'; Inc=@('skills/taste-skill'); Fonte='@spotdesignn' }
    @{ Nome='Unslop (tira a cara de "feito por IA" do app)'; Cat='design'; Tipo='skill'; Repo='heydamir/unslop'; Inc=@('skills/unslop'); Fonte='@artem.novitckii' }

    # --- Escrita, conteúdo e marketing ---
    @{ Nome='Content Skills: Dumbify, Storytelling, Viral Hooks, Anti-AI Writing'; Cat='conteudo'; Tipo='skill'; Repo='artemnovitckii/content-skills'; Inc=@('dumbify', 'storytelling', 'viral-hooks', 'anti-ai-writing'); Fonte='@fabianocarvalhojr' }
    @{ Nome='Voice-DNA (escreve com a sua voz; perfil fica em .claude\voice-dna)'; Cat='conteudo'; Tipo='skill'; Repo=$EsteRepo; Inc=@('skills/*'); Fonte='@fabianocarvalhojr'; Obs='na primeira vez, peça "monta o meu voice-dna" e cole 10 a 20 textos seus' }
    @{ Nome='Deckset Presentation Expert'; Cat='conteudo'; Tipo='skill'; Repo='doudou1337/deckset-claude-skill'; Inc=@('skills/deckset-presentation-expert'); Fonte='Asimov #48' }
    @{ Nome='Marketing Skills (Corey Haines: copywriting, SEO, anúncios...)'; Cat='conteudo'; Tipo='plugin'; Repo='coreyhaines31/marketingskills'; Id='marketing-skills@marketingskills'; Legado=$true; Fonte='@artem.novitckii' }
    @{ Nome='Instagram Agent'; Cat='conteudo'; Tipo='plugin'; Repo='Jakeschincariol/instagram-agent-skill'; Id='instagram-agent@instagram-agent-skill'; Legado=$true; Obs='precisa da conta do Instagram' }

    # --- Vídeo, áudio e animação ---
    @{ Nome='Remotion (todas as skills oficiais)'; Cat='video'; Tipo='skill'; Repo='remotion-dev/skills'; Inc=@('skills/*'); Fonte='Asimov #44'; Obs='precisa de um projeto: npx create-video@latest' }
    @{ Nome='Remocn (vídeos com Remotion: /remocn:video)'; Cat='video'; Tipo='plugin'; Repo='Remocn/remocn'; Id='remocn@remocn'; Legado=$true }
    @{ Nome='HyperFrames + media-use (vídeo em HTML, trilha, efeitos, narração)'; Cat='video'; Tipo='plugin'; Repo='heygen-com/hyperframes'; Id='hyperframes@hyperframes'; Requer=@('node', 'ffmpeg'); Fonte='@gestordeaudiencia; @spotdesignn' }
    @{ Nome='video-use (edita vídeo conversando)'; Cat='video'; Tipo='skill'; Repo='browser-use/video-use'; Inc=@(''); Pasta='video-use'; Requer=@('uv', 'ffmpeg'); Fonte='@gestordeaudiencia'; Obs='coloque sua ELEVENLABS_API_KEY no arquivo .env da pasta da skill'; Depois={ param($alvo) Preparar-VideoUse $alvo } }
    @{ Nome='rea-video (desmonta vídeo viral cena por cena)'; Cat='video'; Tipo='plugin'; Repo='JuneYaooo/rea-video'; Id='rea-video@rea-video'; Requer=@('ffmpeg'); Fonte='@gestordeaudiencia' }
    @{ Nome='Reanimate (copia animações quadro a quadro)'; Cat='video'; Tipo='skill'; Repo='NiazMorshed2007/reanimate'; Inc=@('skills/reanimate'); Requer=@('bun'); Fonte='@gestordeaudiencia'; Obs='o autor ainda não testou no Windows' }
    @{ Nome='ElevenLabs (narração, efeitos sonoros, música, transcrição)'; Cat='video'; Tipo='skill'; Repo='elevenlabs/skills'; Inc=@('text-to-speech', 'speech-to-text', 'sound-effects', 'music', 'dubbing', 'voice-changer', 'voice-isolator', 'setup-api-key'); Fonte='@gestordeaudiencia'; Obs='precisa de API key da ElevenLabs (ELEVENLABS_API_KEY)' }
    @{ Nome='Brag (vídeo de lançamento do que você construiu)'; Cat='video'; Tipo='plugin'; Repo='latent-spaces/brag'; Id='brag@brag'; Fonte='@artem.novitckii' }
    @{ Nome='Music Creation'; Cat='video'; Tipo='skill'; Repo='bitwize-music-studio/claude-ai-music-skills'; Inc=@('skills/*'); Nicho=$true; Fonte='Asimov #46' }

    # --- Memória, notas e economia de tokens ---
    @{ Nome='Obsidian Skills oficiais (Markdown, Bases, Canvas, CLI)'; Cat='memoria'; Tipo='skill'; Repo='obsidianmd/obsidian-skills'; Inc=@('plugins/obsidian/skills/*'); Fonte='@artem.novitckii' }
    @{ Nome='Claude-Mem (lembra das sessões anteriores, /mem-search)'; Cat='memoria'; Tipo='plugin'; Repo='thedotmack/claude-mem'; Id='claude-mem@thedotmack'; Fonte='@spotdesignn; @artem.novitckii' }
    @{ Nome='Context Mode (arquivos pesados processados fora do chat)'; Cat='memoria'; Tipo='plugin'; Repo='mksglu/context-mode'; Id='context-mode@context-mode'; Fonte='@spotdesignn' }
    @{ Nome='RTK (enxuga a saída dos comandos e corta tokens)'; Cat='memoria'; Tipo='winget'; Id='rtk-ai.rtk'; Comando='rtk'; Repo='rtk-ai/rtk'; Fonte='@spotdesignn'; Depois={ param($alvo) Ativar-Rtk } }
)

# Fica de fora (avisado no resumo e no README)
$ForaDoPacote = @(
    '#47 Claude Art Skill: o repositório não está mais público no GitHub.'
    'get-brolls (@gestordeaudiencia): software fechado; o acesso é pela Comunidade dos Engenheiros de Vídeo.'
    'Claude no Chrome (@spotdesignn): é a extensão oficial do navegador, não uma skill. Instale pela Chrome Web Store.'
)

# =====================================================================
# Utilitários
# =====================================================================
function Titulo([string]$t) {
    Write-Host ''
    Write-Host ('=' * 66) -ForegroundColor DarkCyan
    Write-Host "  $t" -ForegroundColor Cyan
    Write-Host ('=' * 66) -ForegroundColor DarkCyan
}
function Ok([string]$t)    { Write-Host "   + $t" -ForegroundColor Green }
function Aviso([string]$t) { Write-Host "   ! $t" -ForegroundColor Yellow }
function Erro([string]$t)  { Write-Host "   x $t" -ForegroundColor Red }
function Cinza([string]$t) { Write-Host "     $t" -ForegroundColor DarkGray }

function Tem([string]$c) { [bool](Get-Command $c -ErrorAction SilentlyContinue) }

function Atualizar-Path {
    if ($env:OS -ne 'Windows_NT') { return }
    $env:Path = @(
        [Environment]::GetEnvironmentVariable('Path', 'Machine')
        [Environment]::GetEnvironmentVariable('Path', 'User')
        (Join-Path $Casa '.local\bin')
        (Join-Path $Casa '.bun\bin')
    ) -join ';'
}

function Rodar([string]$exe, [string[]]$argumentos) {
    # Roda um programa e devolve $true se terminou bem
    & $exe @argumentos | Out-Host
    return ($LASTEXITCODE -eq 0)
}

function Requisitos-Faltando($item) {
    $faltam = @()
    switch ($item.Tipo) {
        'plugin' { if (-not (Tem 'claude')) { $faltam += 'claude' } }
        'npx'    { if (-not (Tem 'npx'))    { $faltam += 'npx' } }
        'winget' { if (-not (Tem 'winget')) { $faltam += 'winget' } }
    }
    foreach ($r in @($item.Requer)) { if ($r -and -not (Tem $r)) { $faltam += $r } }
    return $faltam
}

$ComoInstalar = @{
    git    = 'rode o setup-dev.bat (ou: winget install Git.Git)'
    node   = 'rode o setup-dev.bat (ou: winget install OpenJS.NodeJS.LTS)'
    npx    = 'rode o setup-dev.bat (vem com o Node.js)'
    claude = 'rode o setup-dev.bat (instala o Claude Code)'
    uv     = 'rode o setup-dev.bat (ou: winget install astral-sh.uv)'
    ffmpeg = 'rode o setup-dev.bat (ou: winget install Gyan.FFmpeg)'
    bun    = 'rode o setup-dev.bat (ou: winget install Oven-sh.Bun)'
    winget = 'atualize o "Instalador de Aplicativo" pela Microsoft Store'
}

# ---------------------------------------------------------------------
# Manifesto: o que este script instalou
#   skill:<pasta>|<repo>   plugin:<id>   npx:<pacote>   winget:<id>
#   Linhas sem prefixo vêm da versão antiga do script (só skills).
# ---------------------------------------------------------------------
function Ler-Manifesto {
    $m = @{ Skills = @(); Plugins = @(); Npx = @(); Winget = @(); Antigo = $false }
    if (-not (Test-Path -LiteralPath $Manifesto)) { return $m }
    foreach ($l in (Get-Content -LiteralPath $Manifesto -Encoding UTF8)) {
        $l = $l.Trim()
        if (-not $l -or $l.StartsWith('#')) { continue }
        if ($l -match '^skill:([^|]+)\|?(.*)$') { $m.Skills += @{ Nome = $Matches[1]; Repo = $Matches[2] } }
        elseif ($l -match '^plugin:(.+)$')     { $m.Plugins += $Matches[1] }
        elseif ($l -match '^npx:(.+)$')        { $m.Npx += $Matches[1] }
        elseif ($l -match '^winget:(.+)$')     { $m.Winget += $Matches[1] }
        else { $m.Skills += @{ Nome = $l; Repo = '' }; $m.Antigo = $true }
    }
    return $m
}

function Salvar-Manifesto($m) {
    New-Item -ItemType Directory -Path $Claude -Force | Out-Null
    $linhas = @("# Instalado pelo baixar-skills.bat em $(Get-Date -Format 'yyyy-MM-dd HH:mm'). Rode o .bat e escolha 6 para remover.")
    $linhas += $m.Skills  | Sort-Object { $_.Nome } | ForEach-Object { "skill:$($_.Nome)|$($_.Repo)" }
    $linhas += $m.Plugins | Sort-Object -Unique | ForEach-Object { "plugin:$_" }
    $linhas += $m.Npx     | Sort-Object -Unique | ForEach-Object { "npx:$_" }
    $linhas += $m.Winget  | Sort-Object -Unique | ForEach-Object { "winget:$_" }
    Set-Content -LiteralPath $Manifesto -Value $linhas -Encoding UTF8
}

# ---------------------------------------------------------------------
# SKILL.md: confere o cabeçalho (---, name:, description:)
# Devolve $null se estiver tudo certo, ou o problema encontrado.
# ---------------------------------------------------------------------
function Ler-Cabecalho([string]$arquivo) {
    $linhas = @(Get-Content -LiteralPath $arquivo -Encoding UTF8 -TotalCount 80)
    if ($linhas.Count -eq 0 -or $linhas[0].Trim() -ne '---') { return $null }
    for ($k = 1; $k -lt $linhas.Count; $k++) {
        if ($linhas[$k].Trim() -eq '---') {
            if ($k -eq 1) { return @() }
            return @($linhas[1..($k - 1)])
        }
    }
    return $null
}

function Testar-SkillMd([string]$arquivo) {
    if (-not (Test-Path -LiteralPath $arquivo)) { return 'sem SKILL.md' }
    $cab = Ler-Cabecalho $arquivo
    if ($null -eq $cab) { return 'SKILL.md sem cabeçalho entre ---' }
    if (-not ($cab | Where-Object { $_ -match '^name:\s*\S' }))  { return 'cabeçalho sem name:' }
    if (-not ($cab | Where-Object { $_ -match '^description:' })) { return 'cabeçalho sem description:' }
    return $null
}

function Tamanho-Descricao([string]$arquivo) {
    $cab = Ler-Cabecalho $arquivo
    if ($null -eq $cab) { return 0 }
    $total = 0; $dentro = $false
    foreach ($l in $cab) {
        if ($l -match '^description:\s*(.*)$') { $dentro = $true; $total += $Matches[1].Trim().Length; continue }
        if ($dentro) {
            if ($l -match '^\S[^:]*:') { break }
            $total += $l.Trim().Length
        }
    }
    return $total
}

# Quando a pasta ganha o prefixo do autor, o name: do cabeçalho também muda,
# para não haver duas skills com o mesmo nome no Claude.
function Renomear-Skill([string]$arquivo, [string]$novo) {
    if (-not (Test-Path -LiteralPath $arquivo)) { return }
    $linhas = [IO.File]::ReadAllLines($arquivo, [Text.Encoding]::UTF8)
    if ($linhas.Count -lt 2 -or $linhas[0].Trim() -ne '---') { return }
    for ($k = 1; $k -lt $linhas.Count; $k++) {
        if ($linhas[$k].Trim() -eq '---') { break }
        if ($linhas[$k] -match '^name:') { $linhas[$k] = "name: $novo"; break }
    }
    [IO.File]::WriteAllLines($arquivo, $linhas, (New-Object Text.UTF8Encoding $false))
}

# ---------------------------------------------------------------------
# Git: baixa só as pastas necessárias (sparse checkout), com 1 nova tentativa
# ---------------------------------------------------------------------
function Clonar([string]$repo, [string[]]$padroes, [string]$dir) {
    # BS_LOCAL = pasta deste repositório (CI e testes): usa a cópia local em vez do GitHub
    if ($repo -eq $EsteRepo -and $env:BS_LOCAL -and (Test-Path -LiteralPath $env:BS_LOCAL)) {
        if (Test-Path -LiteralPath $dir) { Remove-Item -LiteralPath $dir -Recurse -Force }
        Copy-Item -LiteralPath $env:BS_LOCAL -Destination $dir -Recurse -Force
        return $true
    }
    for ($tentativa = 1; $tentativa -le 2; $tentativa++) {
        if (Test-Path -LiteralPath $dir) { Remove-Item -LiteralPath $dir -Recurse -Force }
        $url = "https://github.com/$repo.git"
        if (-not $padroes -or $padroes.Count -eq 0) {
            git -c core.longpaths=true clone --quiet --depth 1 $url $dir 2>&1 | Out-Null
            if ($LASTEXITCODE -eq 0) { return $true }
        } else {
            git -c core.longpaths=true clone --quiet --depth 1 --filter=blob:none --sparse $url $dir 2>&1 | Out-Null
            if ($LASTEXITCODE -eq 0) {
                # Liga o modo sem cone e grava os padrões direto no arquivo do git (UTF-8 sem
                # BOM, LF): por argumento, o PowerShell do Linux expande o *; pela entrada
                # padrão, o Windows PowerShell 5.1 põe um BOM na primeira linha.
                git -C $dir sparse-checkout set --no-cone '/LICENSE' 2>&1 | Out-Null
                [IO.File]::WriteAllText((Join-Path $dir '.git/info/sparse-checkout'), (($padroes -join "`n") + "`n"))
                git -C $dir -c core.longpaths=true sparse-checkout reapply 2>&1 | Out-Null
                if ($LASTEXITCODE -eq 0) { return $true }
            }
        }
        if ($tentativa -eq 1) { Cinza 'falhou, tentando de novo em 3 s...'; Start-Sleep -Seconds 3 }
    }
    return $false
}

function Padroes-Sparse($item) {
    if ($item.Inc -contains '') { return @() }
    return @($item.Inc | ForEach-Object { '/' + ($_ -replace '/?\*$', '') + '/' } | ForEach-Object { $_ -replace '^//$', '/*/' })
}

# Pastas de skill encontradas no clone: lista de @{ Origem; Nome }
function Achar-Skills($item, [string]$dir) {
    $achadas = @()
    foreach ($inc in $item.Inc) {
        if ($inc -eq '') {
            $achadas += @{ Origem = $dir; Nome = $item.Pasta }
            continue
        }
        $caminho = Join-Path $dir $inc
        foreach ($p in @(Get-Item -Path $caminho -Force -ErrorAction SilentlyContinue | Where-Object { $_.PSIsContainer })) {
            if (-not (Test-Path -LiteralPath (Join-Path $p.FullName 'SKILL.md'))) { continue }
            if ($p.Name -eq 'template') { continue }
            $achadas += @{ Origem = $p.FullName; Nome = $p.Name }
        }
    }
    return $achadas
}

# =====================================================================
# Passos extras de alguns itens
# =====================================================================
function Instalar-ChromeSeFaltar {
    if ($env:OS -ne 'Windows_NT') { return }
    $chrome = @("$env:ProgramFiles\Google\Chrome\Application\chrome.exe", "${env:ProgramFiles(x86)}\Google\Chrome\Application\chrome.exe", "$env:LOCALAPPDATA\Google\Chrome\Application\chrome.exe") | Where-Object { Test-Path $_ }
    if (-not $chrome -and (Tem 'winget')) {
        Cinza 'O Chrome DevTools MCP usa o Google Chrome (não o Brave). Instalando o Chrome...'
        winget install --id Google.Chrome -e --source winget --accept-package-agreements --accept-source-agreements --silent | Out-Null
    }
}

function Preparar-VideoUse([string]$alvo) {
    $env1 = Join-Path $alvo '.env'
    $exemplo = Join-Path $alvo '.env.example'
    if (-not (Test-Path -LiteralPath $env1) -and (Test-Path -LiteralPath $exemplo)) { Copy-Item -LiteralPath $exemplo -Destination $env1 }
    if (Tem 'uv') {
        Cinza 'Instalando as dependências Python do video-use (uv sync)...'
        Push-Location $alvo
        uv sync --quiet 2>&1 | Out-Null
        if ($LASTEXITCODE -ne 0) { $script:Pendencias += "video-use: o 'uv sync' falhou; rode-o dentro de $alvo" }
        Pop-Location
    }
}

function Ativar-Rtk {
    Atualizar-Path
    if (Tem 'rtk') {
        Cinza 'Ligando o RTK no Claude Code (rtk init -g)...'
        # Start-Process deixa o rtk falar direto com o console, caso ele faça perguntas
        $p = Start-Process -FilePath 'rtk' -ArgumentList @('init', '-g') -NoNewWindow -Wait -PassThru
        if ($p.ExitCode -ne 0) { $script:Pendencias += 'RTK: rode "rtk init -g" num terminal novo para ligar no Claude Code' }
    } else {
        $script:Pendencias += 'RTK: abra um terminal novo e rode "rtk init -g" para ligar no Claude Code'
    }
}

# =====================================================================
# Instaladores por tipo. Cada um devolve $true (ok) ou $false (falhou).
# =====================================================================
function Instalar-Skill($item) {
    $dir = Join-Path $Tmp ($item.Repo -replace '/', '_')
    if (-not (Clonar $item.Repo (Padroes-Sparse $item) $dir)) {
        $script:Falhas += "$($item.Nome) ($($item.Repo)): não consegui baixar"
        return $false
    }
    $achadas = @(Achar-Skills $item $dir)
    if ($achadas.Count -eq 0) {
        $script:Falhas += "$($item.Nome) ($($item.Repo)): nenhuma pasta com SKILL.md no caminho esperado. O repositório mudou de estrutura?"
        return $false
    }
    $owner = ($item.Repo -split '/')[0]
    foreach ($a in $achadas) {
        $nome = $a.Nome
        $alvo = Join-Path $Destino $nome
        # Não sobrescreve skill sua (que não veio deste script) nem outra deste mesmo run
        $ehNossa = ($script:NomesAntigos -contains $nome) -and -not ($script:InstaladasAgora.Nome -contains $nome)
        if (((Test-Path -LiteralPath $alvo) -and -not $ehNossa) -or ($script:InstaladasAgora.Nome -contains $nome)) {
            $nome = "$owner-$nome"
            $alvo = Join-Path $Destino $nome
        }
        if (Test-Path -LiteralPath $alvo) { Remove-Item -LiteralPath $alvo -Recurse -Force }
        New-Item -ItemType Directory -Path $alvo -Force | Out-Null
        Get-ChildItem -LiteralPath $a.Origem -Force | Where-Object { $_.Name -ne '.git' } | Copy-Item -Destination $alvo -Recurse -Force

        if ($nome -ne $a.Nome) { Renomear-Skill (Join-Path $alvo 'SKILL.md') $nome }
        $problema = Testar-SkillMd (Join-Path $alvo 'SKILL.md')
        if ($problema) { $script:Avisos += "$nome : $problema (o Claude pode não reconhecer)"; Aviso "$nome  ($problema)" }
        else { Ok $nome }
        $script:InstaladasAgora += @{ Nome = $nome; Repo = $item.Repo }
        if ($item.Depois) { & $item.Depois $alvo }
    }
    return $true
}

function Instalar-Plugin($item) {
    $marketplace = ($item.Id -split '@')[1]
    claude plugin marketplace add $item.Repo 2>&1 | Out-Host
    claude plugin marketplace update $marketplace 2>&1 | Out-Null
    claude plugin install $item.Id 2>&1 | Out-Host
    if ($LASTEXITCODE -ne 0) {
        $script:Falhas += "Plugin $($item.Nome) (no claude: /plugin marketplace add $($item.Repo)  e  /plugin install $($item.Id))"
        return $false
    }
    Ok "plugin $($item.Id)"
    $script:Manif.Plugins += $item.Id
    if ($item.Depois) { & $item.Depois $null }
    return $true
}

function Instalar-Npx($item) {
    if (-not (Rodar 'npx' (@('-y', "$($item.Pacote)@latest") + $item.Args))) {
        $script:Falhas += "$($item.Nome) (rode: npx $($item.Pacote)@latest $($item.Args -join ' '))"
        return $false
    }
    $script:Manif.Npx += $item.Pacote
    return $true
}

function Instalar-Winget($item) {
    if (Tem $item.Comando) {
        Cinza "$($item.Comando) já está instalado; atualizando se houver versão nova..."
        winget upgrade --id $item.Id -e --source winget --accept-package-agreements --accept-source-agreements --silent 2>&1 | Out-Null
    } else {
        winget install --id $item.Id -e --source winget --accept-package-agreements --accept-source-agreements --silent | Out-Host
        Atualizar-Path
        if (-not (Tem $item.Comando) -and $LASTEXITCODE -ne 0) {
            $script:Falhas += "$($item.Nome) (rode: winget install $($item.Id))"
            return $false
        }
    }
    Ok $item.Id
    $script:Manif.Winget += $item.Id
    if ($item.Depois) { & $item.Depois $null }
    return $true
}

# =====================================================================
# Modo 4: diagnóstico do que está no PC
# =====================================================================
function Diagnosticar {
    Titulo 'Programas que as skills usam'
    foreach ($c in @('git', 'node', 'npx', 'claude', 'uv', 'ffmpeg', 'bun', 'winget', 'rtk')) {
        if (Tem $c) { Ok $c }
        elseif ($ComoInstalar.ContainsKey($c)) { Aviso "$c  — falta: $($ComoInstalar[$c])" }
        else { Aviso "$c  — não encontrado" }
    }

    Titulo "Skills em $Destino"
    if (-not (Test-Path -LiteralPath $Destino)) { Aviso 'A pasta de skills ainda não existe.'; return }
    $m = Ler-Manifesto
    $nossas = @($m.Skills | ForEach-Object { $_.Nome })
    $lista = @(); $ruins = @(); $nomes = @{}
    foreach ($p in @(Get-ChildItem -LiteralPath $Destino -Directory -Force)) {
        $arq = Join-Path $p.FullName 'SKILL.md'
        $problema = Testar-SkillMd $arq
        if ($problema) { $ruins += "$($p.Name): $problema"; continue }
        $nomeCab = ((Ler-Cabecalho $arq) | Where-Object { $_ -match '^name:' } | Select-Object -First 1) -replace '^name:\s*', ''
        $nomeCab = $nomeCab.Trim(' ', '"', "'")
        if ($nomes.ContainsKey($nomeCab)) { $ruins += "$($p.Name): o name '$nomeCab' repete o de $($nomes[$nomeCab])" } else { $nomes[$nomeCab] = $p.Name }
        $lista += [pscustomobject]@{ Pasta = $p.Name; Desc = (Tamanho-Descricao $arq); Script = ($nossas -contains $p.Name) }
    }
    $somaDesc = ($lista | Measure-Object -Property Desc -Sum).Sum
    Ok ("{0} skills válidas ({1} instaladas por este script, {2} de outras origens)" -f $lista.Count, @($lista | Where-Object Script).Count, @($lista | Where-Object { -not $_.Script }).Count)
    Cinza ("As descrições somam {0:N0} caracteres. O Claude Code lê todas a cada conversa e corta as" -f $somaDesc)
    Cinza 'que não cabem; se ele estiver "esquecendo" skills, remova as que você não usa.'
    Write-Host ''
    Write-Host '  Descrições mais longas:' -ForegroundColor Cyan
    $lista | Sort-Object Desc -Descending | Select-Object -First 8 | ForEach-Object { Cinza ("{0,5}  {1}" -f $_.Desc, $_.Pasta) }
    if ($ruins.Count) {
        Write-Host ''
        Write-Host '  Com problema (o Claude não carrega ou confunde):' -ForegroundColor Yellow
        $ruins | ForEach-Object { Aviso $_ }
    }

    if (Tem 'claude') {
        Titulo 'Plugins do Claude Code'
        claude plugin list 2>&1 | Out-Host
    }
}

# =====================================================================
# Modo 5: checa o catálogo inteiro sem instalar nada (usado também no CI)
# =====================================================================
function Checar-Catalogo {
    $ruins = @(); $n = 0
    New-Item -ItemType Directory -Path $Tmp -Force | Out-Null
    foreach ($item in $Catalogo) {
        $n++
        $rotulo = "[{0,2}/{1}] {2,-6} {3}" -f $n, $Catalogo.Count, $item.Tipo, $item.Nome
        switch ($item.Tipo) {
            'skill' {
                $dir = Join-Path $Tmp ('chk_' + ($item.Repo -replace '/', '_'))
                if (-not (Clonar $item.Repo (Padroes-Sparse $item) $dir)) { $ruins += "$rotulo  -> não baixou ($($item.Repo))"; Erro $rotulo; break }
                $achadas = @(Achar-Skills $item $dir)
                $invalidas = @($achadas | Where-Object { Testar-SkillMd (Join-Path $_.Origem 'SKILL.md') })
                if ($achadas.Count -eq 0) { $ruins += "$rotulo  -> nenhuma SKILL.md em $($item.Inc -join ', ')"; Erro $rotulo }
                elseif ($invalidas.Count) { Aviso "$rotulo  ($($achadas.Count) skills, $($invalidas.Count) com cabeçalho estranho: $(($invalidas | ForEach-Object { $_.Nome }) -join ', '))" }
                else { Ok "$rotulo  ($($achadas.Count) skills)" }
                Remove-Item -LiteralPath $dir -Recurse -Force -ErrorAction SilentlyContinue
            }
            'plugin' {
                $plugin, $mkt = $item.Id -split '@'
                $dir = Join-Path $Tmp ('chk_' + ($item.Repo -replace '/', '_'))
                if (-not (Clonar $item.Repo @('/.claude-plugin/') $dir)) { $ruins += "$rotulo  -> não baixou ($($item.Repo))"; Erro $rotulo; break }
                $arq = Join-Path $dir '.claude-plugin/marketplace.json'
                if (-not (Test-Path -LiteralPath $arq)) { $ruins += "$rotulo  -> $($item.Repo) não tem .claude-plugin/marketplace.json"; Erro $rotulo; break }
                $json = Get-Content -LiteralPath $arq -Raw -Encoding UTF8 | ConvertFrom-Json
                $nomes = @($json.plugins | ForEach-Object { $_.name })
                if ($json.name -ne $mkt) { $ruins += "$rotulo  -> o marketplace se chama '$($json.name)', não '$mkt'"; Erro $rotulo }
                elseif ($nomes -notcontains $plugin) { $ruins += "$rotulo  -> o marketplace não tem o plugin '$plugin' (tem: $($nomes -join ', '))"; Erro $rotulo }
                else { Ok "$rotulo  ($($item.Id))" }
                Remove-Item -LiteralPath $dir -Recurse -Force -ErrorAction SilentlyContinue
            }
            'npx' {
                if (Tem 'npm') {
                    $v = npm view $item.Pacote version 2>$null
                    if ($LASTEXITCODE -eq 0 -and $v) { Ok "$rotulo  ($($item.Pacote) $v)" } else { $ruins += "$rotulo  -> pacote $($item.Pacote) não existe no npm"; Erro $rotulo }
                } else { Aviso "$rotulo  (sem npm aqui para checar)" }
            }
            'winget' {
                if (Tem 'winget') {
                    winget show --id $item.Id -e --source winget --accept-source-agreements 2>&1 | Out-Null
                    if ($LASTEXITCODE -eq 0) { Ok "$rotulo  ($($item.Id))" } else { $ruins += "$rotulo  -> winget não achou $($item.Id)"; Erro $rotulo }
                } elseif ($item.Repo) {
                    git ls-remote --exit-code "https://github.com/$($item.Repo).git" HEAD 2>&1 | Out-Null
                    if ($LASTEXITCODE -eq 0) { Ok "$rotulo  (sem winget aqui; repositório $($item.Repo) existe)" } else { $ruins += "$rotulo  -> repositório $($item.Repo) não existe"; Erro $rotulo }
                }
            }
        }
    }
    Remove-Item -LiteralPath $Tmp -Recurse -Force -ErrorAction SilentlyContinue
    Titulo 'RESULTADO'
    if ($ruins.Count) {
        $ruins | ForEach-Object { Erro $_ }
        return $false
    }
    Ok "Os $($Catalogo.Count) itens do catálogo estão de pé."
    return $true
}

# =====================================================================
# Modo 6: remover
# =====================================================================
function Remover-Tudo {
    Titulo 'Removendo o que este script instalou'
    $m = Ler-Manifesto
    foreach ($s in $m.Skills) {
        $alvo = Join-Path $Destino $s.Nome
        if (Test-Path -LiteralPath $alvo) { Remove-Item -LiteralPath $alvo -Recurse -Force; Cinza "- $($s.Nome)" }
    }
    $plugins = $m.Plugins
    if ($m.Antigo -and $plugins.Count -eq 0) { $plugins = @($Catalogo | Where-Object { $_.Legado } | ForEach-Object { $_.Id }) }
    if ((Tem 'claude') -and $plugins.Count) {
        foreach ($id in $plugins) { Write-Host "-> Desinstalando o plugin $id" -ForegroundColor Yellow; claude plugin uninstall $id }
    }
    $npx = $m.Npx
    if ($m.Antigo -and $npx.Count -eq 0) { $npx = @('get-shit-done-cc') }
    foreach ($pacote in $npx) {
        $item = $Catalogo | Where-Object { $_.Pacote -eq $pacote } | Select-Object -First 1
        if ($item -and $item.Remover -and (Tem 'npx')) {
            Write-Host "-> Desinstalando $($item.Nome)" -ForegroundColor Yellow
            npx -y "$pacote@latest" @($item.Remover)
        }
    }
    foreach ($id in $m.Winget) {
        if ($id -eq 'rtk-ai.rtk' -and (Tem 'rtk')) { Write-Host '-> Desligando o RTK do Claude Code' -ForegroundColor Yellow; rtk init -g --uninstall }
        if (Tem 'winget') { Write-Host "-> Desinstalando $id" -ForegroundColor Yellow; winget uninstall --id $id -e --silent }
    }
    if (Test-Path -LiteralPath $Manifesto) { Remove-Item -LiteralPath $Manifesto -Force }
    Write-Host ''
    Ok "Removidas $($m.Skills.Count) skills, $($plugins.Count) plugins."
    Aviso 'O PAUL não tem desinstalador: se quiser tirar, apague a pasta "paul" em %USERPROFILE%\.claude\commands'
    Cinza 'O seu perfil do voice-dna (%USERPROFILE%\.claude\voice-dna) não foi apagado.'
}

# =====================================================================
# Menu
# =====================================================================
function Escolher-Categorias {
    $chaves = @($Categorias.Keys)
    Write-Host ''
    for ($k = 0; $k -lt $chaves.Count; $k++) {
        $qtd = @($Catalogo | Where-Object { $_.Cat -eq $chaves[$k] }).Count
        Write-Host ("  [{0}] {1}  ({2} itens)" -f ($k + 1), $Categorias[$chaves[$k]], $qtd)
    }
    $resp = $env:BS_CATEGORIAS
    while (-not $resp) { $resp = (Read-Host 'Números separados por vírgula (ex.: 1,5,6)').Trim() }
    $escolhidas = @()
    foreach ($p in ($resp -split '[,; ]+')) {
        $num = 0
        if ([int]::TryParse($p, [ref]$num) -and $num -ge 1 -and $num -le $chaves.Count) { $escolhidas += $chaves[$num - 1] }
    }
    return ($escolhidas | Select-Object -Unique)
}

try { Start-Transcript -Path $LogFile -Force | Out-Null; $transcrevendo = $true } catch { $transcrevendo = $false }

$skillsN  = @($Catalogo | Where-Object { $_.Tipo -eq 'skill' }).Count
$pluginsN = @($Catalogo | Where-Object { $_.Tipo -eq 'plugin' }).Count
Titulo "Claude Skills — $($Catalogo.Count) itens do guia Asimov e dos posts salvos"
Write-Host '  [1] TUDO'
Write-Host '  [2] RECOMENDADO      — tudo menos as de nicho (Trail of Bits, Axiom/iOS, Music, Jeff Allan)'
Write-Host '  [3] ESCOLHER         — só as categorias que você quiser (soma ao que já tem)'
Write-Host '  [4] DIAGNÓSTICO      — confere o que está instalado e o que falta no PC'
Write-Host '  [5] CHECAR CATÁLOGO  — testa se todos os links ainda funcionam, sem instalar'
Write-Host '  [6] REMOVER          — apaga só o que este script instalou'
Write-Host ''
Cinza ("{0} fontes de skills, {1} plugins do Claude Code, GSD, PAUL e RTK." -f $skillsN, $pluginsN)
Cinza 'Com centenas de skills o Claude Code corta descrições: o modo 4 mostra quais pesam mais.'

$modo = $env:BS_MODO
if ($modo -eq 'checar') { $modo = '5' }
while ($modo -notin @('1', '2', '3', '4', '5', '6')) { $modo = (Read-Host 'Digite de 1 a 6').Trim() }

$Falhas = @(); $Avisos = @(); $Pendencias = @()

if ($modo -eq '4') { Diagnosticar; if ($transcrevendo) { Stop-Transcript | Out-Null }; return }
if ($modo -eq '6') { Remover-Tudo; if ($transcrevendo) { Stop-Transcript | Out-Null }; return }
if ($modo -eq '5') {
    if (-not (Tem 'git')) { Erro "Git não encontrado: $($ComoInstalar.git)"; exit 1 }
    $okCatalogo = Checar-Catalogo
    if ($transcrevendo) { Stop-Transcript | Out-Null }
    if ($okCatalogo) { exit 0 } else { exit 1 }
}

# =====================================================================
# Instalar (modos 1, 2 e 3)
# =====================================================================
if (-not (Tem 'git')) {
    Erro "Git não encontrado: $($ComoInstalar.git). Depois rode este arquivo de novo."
    if ($transcrevendo) { Stop-Transcript | Out-Null }
    return
}
Atualizar-Path

switch ($modo) {
    '1' { $selecao = @($Catalogo) }
    '2' { $selecao = @($Catalogo | Where-Object { -not $_.Nicho }) }
    '3' {
        $cats = Escolher-Categorias
        $nicho = $false
        if (@($Catalogo | Where-Object { $_.Nicho -and ($cats -contains $_.Cat) }).Count) {
            $r = if ($env:BS_MODO) { 'n' } else { Read-Host 'Incluir as de nicho dessas categorias? (s/N)' }
            $nicho = ($r -match '^[sS]')
        }
        $selecao = @($Catalogo | Where-Object { ($cats -contains $_.Cat) -and ($nicho -or -not $_.Nicho) })
    }
}
$sincronizar = ($modo -ne '3')   # nos modos 1 e 2, o que saiu do catálogo é apagado

# Pré-requisitos: o que não dá para instalar agora e o que vai precisar de algo depois
$pular = @{}
foreach ($item in $selecao) {
    $faltam = @(Requisitos-Faltando $item)
    if (-not $faltam.Count) { continue }
    $instalador = @($faltam | Where-Object { $_ -in @('claude', 'npx', 'winget') })
    if ($instalador.Count) {
        $pular[$item.Nome] = $true
        $Pendencias += "$($item.Nome): falta $($instalador -join ', ') — $($ComoInstalar[$instalador[0]])"
    } else {
        foreach ($f in $faltam) { $Pendencias += "$($item.Nome): instala, mas precisa de $f para funcionar — $($ComoInstalar[$f])" }
    }
}

New-Item -ItemType Directory -Path $Destino -Force | Out-Null
if (Test-Path -LiteralPath $Tmp) { Remove-Item -LiteralPath $Tmp -Recurse -Force }
New-Item -ItemType Directory -Path $Tmp -Force | Out-Null

$Manif = Ler-Manifesto
$NomesAntigos = @($Manif.Skills | ForEach-Object { $_.Nome })
$InstaladasAgora = @()
$ReposOk = @(); $ReposFalhos = @()
$feitos = @{}

$i = 0
foreach ($cat in $Categorias.Keys) {
    $daCategoria = @($selecao | Where-Object { $_.Cat -eq $cat })
    if (-not $daCategoria.Count) { continue }
    Write-Host ''
    Write-Host ">>> $($Categorias[$cat])" -ForegroundColor Magenta
    foreach ($item in $daCategoria) {
        $i++
        Titulo ("[{0}/{1}] {2}" -f $i, $selecao.Count, $item.Nome)
        if ($item.Fonte) { Cinza "indicação: $($item.Fonte)" }
        if ($pular[$item.Nome]) { Aviso 'pulado: falta programa (veja as pendências no fim)'; continue }
        $ok = switch ($item.Tipo) {
            'skill'  { Instalar-Skill $item }
            'plugin' { Instalar-Plugin $item }
            'npx'    { Instalar-Npx $item }
            'winget' { Instalar-Winget $item }
        }
        $ok = [bool]($ok | Select-Object -Last 1)
        if ($item.Tipo -eq 'skill') { if ($ok) { $ReposOk += $item.Repo } else { $ReposFalhos += $item.Repo } }
        if (-not $ok) { Erro 'falhou, seguindo para o próximo' }
        elseif ($item.Obs) { $Pendencias += "$($item.Nome): $($item.Obs)" }
        $feitos[$item.Cat] = 1 + [int]$feitos[$item.Cat]
    }
}

# Skills de execuções anteriores que não vieram agora
$novas = @($InstaladasAgora)
$novosNomes = @($novas | ForEach-Object { $_.Nome })
$removidas = 0
foreach ($velha in $Manif.Skills) {
    if ($novosNomes -contains $velha.Nome) { continue }
    $alvo = Join-Path $Destino $velha.Nome
    $repoProcessado = $velha.Repo -and ($ReposOk -contains $velha.Repo)
    $apagar = $repoProcessado -or ($sincronizar -and -not ($ReposFalhos -contains $velha.Repo) -and -not ((-not $velha.Repo) -and $ReposFalhos.Count))
    if ($apagar) {
        if (Test-Path -LiteralPath $alvo) { Remove-Item -LiteralPath $alvo -Recurse -Force; $removidas++ }
    } elseif (Test-Path -LiteralPath $alvo) {
        $novas += $velha
    }
}
$Manif.Skills = $novas
Salvar-Manifesto $Manif
Remove-Item -LiteralPath $Tmp -Recurse -Force -ErrorAction SilentlyContinue

# =====================================================================
Titulo 'RESUMO'
Write-Host ("  Skills instaladas agora: {0}  ->  {1}" -f $InstaladasAgora.Count, $Destino) -ForegroundColor Green
foreach ($cat in $Categorias.Keys) { if ($feitos[$cat]) { Cinza ("{0,-40} {1} itens" -f $Categorias[$cat], $feitos[$cat]) } }
if ($removidas) { Cinza "$removidas skills antigas que saíram do catálogo foram apagadas." }
Write-Host ''
Write-Host '  Fora do pacote:' -ForegroundColor DarkGray
$ForaDoPacote | ForEach-Object { Cinza $_ }
if ($Avisos.Count) {
    Write-Host ''
    Write-Host '  Avisos:' -ForegroundColor Yellow
    $Avisos | ForEach-Object { Aviso $_ }
}
if ($Pendencias.Count) {
    Write-Host ''
    Write-Host '  Para tudo funcionar:' -ForegroundColor Yellow
    $Pendencias | Select-Object -Unique | ForEach-Object { Aviso $_ }
}
if ($Falhas.Count) {
    Write-Host ''
    Write-Host '  Falharam:' -ForegroundColor Red
    $Falhas | ForEach-Object { Erro $_ }
}
Write-Host ''
Write-Host 'PRÓXIMOS PASSOS' -ForegroundColor Cyan
Write-Host '  1. Feche e abra o Claude Code (claude) para ele carregar tudo.'
Write-Host '  2. Pergunte: "What skills are available?" para ver a lista.'
Write-Host '  3. Rode este arquivo de novo e escolha 4 para ver se alguma skill está com problema.'
Write-Host "  O log desta execução fica em $LogFile"
if ($transcrevendo) { Stop-Transcript | Out-Null }
