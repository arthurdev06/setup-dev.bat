@echo off
setlocal
chcp 65001 >nul
title Baixar Claude Skills (guia Asimov - 50 skills)
set "SELF=%~f0"
powershell -NoProfile -ExecutionPolicy Bypass -Command "$t=[IO.File]::ReadAllText($env:SELF,[Text.Encoding]::UTF8); $m='#'+'#PS-INICIO'; $i=$t.LastIndexOf($m); Invoke-Expression $t.Substring($i)"
echo.
pause
exit /b

##PS-INICIO
# =====================================================================
#  BAIXAR CLAUDE SKILLS  -  as 50 do guia "As 50 melhores Claude Skills"
#  Instala no Claude Code do PC:  %USERPROFILE%\.claude\skills\
#  Precisa de Git e Node.js (o setup-dev.bat instala os dois).
#  Pode rodar de novo para ATUALIZAR: baixa tudo de novo e substitui.
# =====================================================================

[Console]::OutputEncoding = [Text.Encoding]::UTF8
$ErrorActionPreference = 'Continue'
$ProgressPreference = 'SilentlyContinue'

$Claude    = Join-Path $env:USERPROFILE '.claude'
$Destino   = Join-Path $Claude 'skills'
$Manifesto = Join-Path $Claude 'skills-baixadas-pelo-script.txt'
$Tmp       = Join-Path $env:TEMP 'baixar-skills'

# Repo -> pastas de skill (caminhos com * pegam todas). Nicho = fica de fora no modo 2.
$Fontes = @(
    @{ N='01';       Nome='Find Skills';                     Repo='vercel-labs/skills';                      Inc=@('skills/find-skills') }
    @{ N='02,18,24-27,30,31,34-40,45,49,50'; Nome='Skills oficiais da Anthropic (Skill Creator, Frontend Design, DOCX, PDF, PPTX, XLSX...)'; Repo='anthropics/skills'; Inc=@('skills/*') }
    @{ N='03';       Nome='Superpowers';                     Repo='obra/superpowers';                        Inc=@('skills/*') }
    @{ N='04,05,17'; Nome='Grill Me, Git Guardrails, Improve Codebase Architecture'; Repo='mattpocock/skills'; Inc=@('skills/productivity/grill-me', 'skills/misc/git-guardrails-claude-code', 'skills/engineering/improve-codebase-architecture') }
    @{ N='06';       Nome='Caveman';                         Repo='JuliusBrussee/caveman';                   Inc=@('skills/*') }
    @{ N='07';       Nome='Last30Days';                      Repo='mvanhorn/last30days-skill';               Inc=@('skills/last30days') }
    @{ N='09';       Nome='Planning With Files';             Repo='OthmanAdi/planning-with-files';           Inc=@('skills/planning-with-files') }
    @{ N='10';       Nome='OpenSpec';                        Repo='Fission-AI/OpenSpec';                     Inc=@('skills/*') }
    @{ N='11';       Nome='Spec-Driven Development';         Repo='FredAntB/Spec-Driven-Development';       Inc=@('') ; Pasta='spec-driven-development' }
    @{ N='12';       Nome='Allium';                          Repo='juxt/allium';                             Inc=@('skills/*') }
    @{ N='14';       Nome='BMAD Skills';                     Repo='aj-geddes/claude-code-bmad-skills';       Inc=@('bmad-planning-orchestrator/skills/*') }
    @{ N='15';       Nome='Claude Code Kit';                 Repo='blencorp/claude-code-kit';                Inc=@('cli/core/skills/*', 'cli/kits/*/skills/*') }
    @{ N='16';       Nome='Jeff Allan Claude Skills';        Repo='jeffallan/claude-skills';                 Inc=@('plugin/skills/*'); Nicho=$true }
    @{ N='19-21';    Nome='Vercel: Web Design, React Best Practices, Composition'; Repo='vercel-labs/agent-skills'; Inc=@('skills/web-design-guidelines', 'skills/react-best-practices', 'skills/composition-patterns') }
    @{ N='22';       Nome='UI UX Pro Max';                   Repo='nextlevelbuilder/ui-ux-pro-max-skill';    Inc=@('.claude/skills/*') }
    @{ N='23';       Nome='Impeccable';                      Repo='pbakaus/impeccable';                      Inc=@('.claude/skills/impeccable') }
    @{ N='28';       Nome='Playwright Skill';                Repo='lackeyjb/playwright-skill';               Inc=@('skills/playwright-skill') }
    @{ N='29';       Nome='Trail of Bits Security';          Repo='trailofbits/skills';                      Inc=@('plugins/*/skills/*'); Nicho=$true }
    @{ N='32';       Nome='Axiom (iOS/macOS)';               Repo='CharlesWiltgen/Axiom';                    Inc=@('.claude-plugin/plugins/axiom/skills/*'); Nicho=$true }
    @{ N='33';       Nome='Karpathy Guidelines';             Repo='multica-ai/andrej-karpathy-skills';       Inc=@('skills/karpathy-guidelines') }
    @{ N='41';       Nome='Firecrawl';                       Repo='firecrawl/cli';                           Inc=@('skills/firecrawl-agent') }
    @{ N='42';       Nome='Printing Press';                  Repo='mvanhorn/cli-printing-press';             Inc=@('skills/printing-press') }
    @{ N='44';       Nome='Remotion (todas as skills oficiais)'; Repo='remotion-dev/skills';                 Inc=@('skills/*') }
    @{ N='46';       Nome='Music Creation';                  Repo='bitwize-music-studio/claude-ai-music-skills'; Inc=@('skills/*'); Nicho=$true }
    @{ N='48';       Nome='Deckset Presentation Expert';     Repo='doudou1337/deckset-claude-skill';         Inc=@('skills/deckset-presentation-expert') }
)

# Plugins do Claude Code (instalados pelo proprio Claude Code: marketplace + plugin)
$Plugins = @(
    @{ Nome='Marketing Skills (Corey Haines)'; Repo='coreyhaines31/marketingskills';       Id='marketing-skills@marketingskills' }
    @{ Nome='Instagram Agent';                 Repo='Jakeschincariol/instagram-agent-skill'; Id='instagram-agent@instagram-agent-skill' }
    @{ Nome='Remocn (vídeos com Remotion)';    Repo='Remocn/remocn';                         Id='remocn@remocn' }
    @{ Nome='oh-my-claudecode (vários agentes trabalhando juntos)'; Repo='Yeachan-Heo/oh-my-claudecode'; Id='oh-my-claudecode@omc' }
    @{ Nome='Chrome DevTools MCP (Claude controla e inspeciona o Chrome)'; Repo='ChromeDevTools/chrome-devtools-mcp'; Id='chrome-devtools-mcp@chrome-devtools-plugins' }
)

function Titulo([string]$t) {
    Write-Host ''
    Write-Host ('=' * 64) -ForegroundColor DarkCyan
    Write-Host "  $t" -ForegroundColor Cyan
    Write-Host ('=' * 64) -ForegroundColor DarkCyan
}
function Tem([string]$c) { [bool](Get-Command $c -ErrorAction SilentlyContinue) }

function Ler-Manifesto {
    if (Test-Path $Manifesto) { return @(Get-Content $Manifesto | Where-Object { $_ -and -not $_.StartsWith('#') }) }
    return @()
}

# ---------------------------------------------------------------------
Titulo 'Claude Skills — guia Asimov (50 skills)'
Write-Host '  [1] TODAS          — ~404 skills + GSD (66) + PAUL + plugins (Marketing, Instagram, Remocn, oh-my-claudecode, Chrome DevTools)'
Write-Host '  [2] SEM AS DE NICHO — ~145 skills + GSD + PAUL + plugins (Marketing, Instagram, Remocn, oh-my-claudecode, Chrome DevTools)'
Write-Host '                       (tira Trail of Bits, Axiom/iOS, Music e Jeff Allan)' -ForegroundColor DarkGray
Write-Host '  [3] REMOVER        — apaga só o que este script instalou'
Write-Host ''
Write-Host '  Obs.: com centenas de skills, o Claude Code corta parte das descrições para caber' -ForegroundColor DarkGray
Write-Host '  no contexto, e as que você menos usa podem deixar de ser lembradas sozinhas.' -ForegroundColor DarkGray
do { $modo = (Read-Host 'Digite 1, 2 ou 3').Trim() } until ($modo -in @('1', '2', '3'))

# ---------------------------------------------------------------------
# Remover
# ---------------------------------------------------------------------
if ($modo -eq '3') {
    Titulo 'Removendo'
    $lista = Ler-Manifesto
    foreach ($p in $lista) {
        $alvo = Join-Path $Destino $p
        if (Test-Path -LiteralPath $alvo) { Remove-Item -LiteralPath $alvo -Recurse -Force; Write-Host "  - $p" }
    }
    if (Test-Path $Manifesto) { Remove-Item $Manifesto -Force }
    if (Tem 'claude') {
        foreach ($pl in $Plugins) {
            Write-Host "-> Desinstalando o plugin $($pl.Nome)" -ForegroundColor Yellow
            claude plugin uninstall $pl.Id
        }
    }
    if (Tem 'npx') {
        Write-Host ''
        Write-Host '-> Desinstalando o GSD' -ForegroundColor Yellow
        npx -y get-shit-done-cc@latest --claude --global --uninstall
    }
    Write-Host ''
    Write-Host "Removidas: $($lista.Count) skills." -ForegroundColor Green
    Write-Host 'O PAUL não tem desinstalador: se quiser tirar, apague a pasta "paul" dentro de %USERPROFILE%\.claude\commands' -ForegroundColor Yellow
    return
}

# ---------------------------------------------------------------------
# Instalar
# ---------------------------------------------------------------------
if (-not (Tem 'git')) {
    Write-Host 'Git não encontrado. Rode o setup-dev.bat primeiro (ou: winget install Git.Git) e tente de novo.' -ForegroundColor Red
    return
}

New-Item -ItemType Directory -Path $Destino -Force | Out-Null
if (Test-Path $Tmp) { Remove-Item $Tmp -Recurse -Force }
New-Item -ItemType Directory -Path $Tmp -Force | Out-Null

$antigas   = Ler-Manifesto
$instaladas = New-Object System.Collections.ArrayList
$falhas    = New-Object System.Collections.ArrayList
$pluginsOk = New-Object System.Collections.ArrayList
$i = 0
$fontesSel = $Fontes | Where-Object { $modo -eq '1' -or -not $_.Nicho }

foreach ($f in $fontesSel) {
    $i++
    Titulo ("[{0}/{1}] #{2}  {3}" -f $i, $fontesSel.Count, $f.N, $f.Nome)
    $dir = Join-Path $Tmp ($f.Repo -replace '/', '_')

    # Baixa so as pastas necessarias (sparse checkout), ou o repo todo quando Inc = ''
    $inteiro = ($f.Inc -contains '')
    if ($inteiro) {
        git -c core.longpaths=true clone --quiet --depth 1 "https://github.com/$($f.Repo).git" $dir
    } else {
        git -c core.longpaths=true clone --quiet --depth 1 --filter=blob:none --sparse "https://github.com/$($f.Repo).git" $dir
        if ($LASTEXITCODE -eq 0) {
            $padroes = $f.Inc | ForEach-Object { '/' + ($_ -replace '/\*$', '') + '/' }
            git -C $dir -c core.longpaths=true sparse-checkout set --no-cone @padroes 2>$null
        }
    }
    if ($LASTEXITCODE -ne 0 -or -not (Test-Path $dir)) {
        [void]$falhas.Add("$($f.Nome) ($($f.Repo)): não consegui baixar")
        Write-Host '   !! falhou, seguindo para a próxima' -ForegroundColor Red
        continue
    }

    $owner = ($f.Repo -split '/')[0]
    foreach ($inc in $f.Inc) {
        if ($inc -eq '') { $pastas = @(Get-Item -LiteralPath $dir -Force) }
        else { $pastas = @(Get-Item -Path (Join-Path $dir ($inc -replace '/', '\')) -Force | Where-Object { $_.PSIsContainer }) }

        foreach ($p in $pastas) {
            if (-not (Test-Path -LiteralPath (Join-Path $p.FullName 'SKILL.md'))) { continue }
            $nome = if ($inc -eq '' -and $f.Pasta) { $f.Pasta } else { $p.Name }
            if ($nome -eq 'template') { continue }

            # Nao sobrescreve skill sua que tenha o mesmo nome
            $alvo = Join-Path $Destino $nome
            if ((Test-Path -LiteralPath $alvo) -and ($antigas -notcontains $nome) -and ($instaladas -notcontains $nome)) {
                $nome = "$owner-$nome"
                $alvo = Join-Path $Destino $nome
            }
            if ($instaladas -contains $nome) { $nome = "$owner-$nome"; $alvo = Join-Path $Destino $nome }

            if (Test-Path -LiteralPath $alvo) { Remove-Item -LiteralPath $alvo -Recurse -Force }
            New-Item -ItemType Directory -Path $alvo -Force | Out-Null
            Get-ChildItem -LiteralPath $p.FullName -Force | Where-Object { $_.Name -ne '.git' } |
                Copy-Item -Destination $alvo -Recurse -Force
            [void]$instaladas.Add($nome)
            Write-Host "   + $nome" -ForegroundColor Green
        }
    }
}

# Skills de uma execucao anterior que nao vieram agora (saíram da origem ou do modo escolhido).
# Se algum download falhou, mantem tudo para nao apagar o que nao foi substituido.
$manter = @()
foreach ($velha in $antigas) {
    if ($instaladas -contains $velha) { continue }
    $alvo = Join-Path $Destino $velha
    if ($falhas.Count -eq 0) {
        if (Test-Path -LiteralPath $alvo) { Remove-Item -LiteralPath $alvo -Recurse -Force }
    } elseif (Test-Path -LiteralPath $alvo) {
        $manter += $velha
    }
}

$cab = "# Skills instaladas pelo baixar-skills.bat em $(Get-Date -Format 'yyyy-MM-dd HH:mm'). Rode o .bat e escolha 3 para remover."
Set-Content -Path $Manifesto -Value (@($cab) + $instaladas + $manter) -Encoding UTF8

# ---------------------------------------------------------------------
# GSD e PAUL tem instalador proprio (comandos /gsd e /paul)
# ---------------------------------------------------------------------
if (Tem 'npx') {
    Titulo '#08  GSD / Get Shit Done (instalador oficial)'
    npx -y get-shit-done-cc@latest --claude --global
    if ($LASTEXITCODE -ne 0) { [void]$falhas.Add('GSD (rode: npx get-shit-done-cc@latest --claude --global)') }

    Titulo '#13  PAUL (instalador oficial)'
    npx -y paul-framework@latest --global
    if ($LASTEXITCODE -ne 0) { [void]$falhas.Add('PAUL (rode: npx paul-framework@latest --global)') }
} else {
    [void]$falhas.Add('GSD e PAUL: Node.js não encontrado (rode o setup-dev.bat primeiro)')
}

# ---------------------------------------------------------------------
# Plugins do Claude Code (Marketing, Instagram, Remocn, oh-my-claudecode, Chrome DevTools)
# ---------------------------------------------------------------------
$env:Path = [Environment]::GetEnvironmentVariable('Path', 'Machine') + ';' + [Environment]::GetEnvironmentVariable('Path', 'User') + ';' + (Join-Path $env:USERPROFILE '.local\bin')
# O Chrome DevTools MCP abre o Google Chrome (nao o Brave): instala o Chrome se faltar
$chromeExe = @("$env:ProgramFiles\Google\Chrome\Application\chrome.exe", "${env:ProgramFiles(x86)}\Google\Chrome\Application\chrome.exe", "$env:LOCALAPPDATA\Google\Chrome\Application\chrome.exe") | Where-Object { Test-Path $_ }
if (-not $chromeExe -and (Tem 'winget')) {
    Titulo 'Instalando o Google Chrome (o Chrome DevTools MCP precisa dele)'
    winget install --id Google.Chrome -e --source winget --accept-package-agreements --accept-source-agreements --silent
}
if (Tem 'claude') {
    foreach ($pl in $Plugins) {
        Titulo "Plugin: $($pl.Nome)"
        claude plugin marketplace add $pl.Repo
        claude plugin marketplace update ($pl.Id -split '@')[1] 2>$null | Out-Null
        claude plugin install $pl.Id
        if ($LASTEXITCODE -eq 0) { [void]$pluginsOk.Add($pl.Nome) }
        else { [void]$falhas.Add("Plugin $($pl.Nome) (no claude: /plugin marketplace add $($pl.Repo)  e  /plugin install $($pl.Id))") }
    }
} else {
    [void]$falhas.Add('Plugins (Marketing, Instagram, Remocn): Claude Code não encontrado. Instale pelo setup-dev.bat e rode de novo.')
}

Remove-Item $Tmp -Recurse -Force

# ---------------------------------------------------------------------
Titulo 'RESUMO'
Write-Host "  Skills instaladas: $($instaladas.Count)  ->  $Destino" -ForegroundColor Green
Write-Host '  + GSD (/gsd:...) e PAUL (/paul:...) como comandos' -ForegroundColor Green
$pluginsOk | ForEach-Object { Write-Host "  + Plugin: $_" -ForegroundColor Green }
Write-Host ''
Write-Host '  Fora do pacote:' -ForegroundColor Yellow
Write-Host '   #47 Claude Art Skill — o repositório não está mais público no GitHub.' -ForegroundColor Yellow
if ($falhas.Count) {
    Write-Host ''
    Write-Host '  Falharam:' -ForegroundColor Red
    $falhas | ForEach-Object { Write-Host "   x $_" -ForegroundColor Red }
}
Write-Host ''
Write-Host 'PRÓXIMOS PASSOS' -ForegroundColor Cyan
Write-Host '  1. Feche e abra o Claude Code (claude) para ele carregar as skills.'
Write-Host '  2. Pergunte: "What skills are available?" para ver a lista.'
Write-Host '  3. /skill-doctor mostra quais pesam mais e quais você nunca usa.'
Write-Host '  4. oh-my-claudecode: na primeira vez, digite /omc-setup dentro do claude.'
Write-Host '  5. Chrome DevTools: peça "abre o meu site no Chrome e vê se tem erro no console".'
Write-Host '  Algumas precisam de coisa extra: Firecrawl (conta/API key), Remotion e Remocn (projeto: npx create-video@latest),'
Write-Host '  Instagram Agent (conta do Instagram), Axiom (Mac/Xcode). Vídeo com Remocn: /remocn:video'
