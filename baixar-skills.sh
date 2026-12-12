#!/usr/bin/env bash
# =====================================================================
#  BAIXAR CLAUDE SKILLS — versão Linux (Fedora, Ubuntu e outros)
#
#  Instala no Claude Code (~/.claude/skills) as skills do guia "As 50
#  melhores Claude Skills" (Asimov) e as dos posts salvos do Instagram,
#  direto dos repositórios originais no GitHub. Shell puro: roda do zsh
#  ou do bash, sem PowerShell. Rodar de novo ATUALIZA tudo.
#
#  O catálogo é o mesmo do baixar-skills.bat (Windows). O GitHub Actions
#  confere se os dois continuam iguais.
#
#  Uso:        ./baixar-skills.sh        (ou: bash baixar-skills.sh)
#  Sem menu:   BS_MODO=2 ./baixar-skills.sh
#    1 tudo | 2 recomendado | 3 categorias (BS_CATEGORIAS=1,4) |
#    4 diagnóstico | 5 checar catálogo | 6 remover
# =====================================================================
set -u
shopt -s nullglob

CLAUDE_DIR="$HOME/.claude"
DESTINO="$CLAUDE_DIR/skills"
MANIFESTO="$CLAUDE_DIR/skills-baixadas-pelo-script.txt"
LOG="$HOME/baixar-skills-log.txt"
ESTE_REPO="arthurdev06/setup-dev.bat"
TMP="$(mktemp -d "${TMPDIR:-/tmp}/baixar-skills.XXXXXX")"
trap 'rm -rf "$TMP"' EXIT
export GIT_TERMINAL_PROMPT=0      # repositório que sumiu não pode travar pedindo senha

# Programas instalados na pasta do usuário (o setup-fedora.sh põe tudo ali). Entram no PATH
# mesmo que ainda não existam: o uv e o RTK criam o ~/.local/bin no meio da instalação.
for d in "$HOME/.local/bin" "$HOME/.bun/bin" "$HOME/.deno/bin" "$HOME/.cargo/bin" "$HOME/go/bin" "$HOME/.local/share/fnm"; do
    case ":$PATH:" in *":$d:"*) ;; *) PATH="$d:$PATH" ;; esac
done
export PATH
command -v fnm >/dev/null 2>&1 && eval "$(fnm env --shell bash 2>/dev/null)"
# O uv do Fedora não baixa versões do Python sozinho; o SkillSpector pede a 3.12
export UV_PYTHON_DOWNLOADS="${UV_PYTHON_DOWNLOADS:-automatic}"

CAT_IDS=(base plan code design conteudo video memoria)
declare -A CAT_NOME=(
    [base]='Base e produtividade'
    [plan]='Planejamento e specs'
    [code]='Código, testes e segurança'
    [design]='Design e front-end'
    [conteudo]='Escrita, conteúdo e marketing'
    [video]='Vídeo, áudio e animação'
    [memoria]='Memória, notas e economia de tokens'
)

# ---------------------------------------------------------------------
# CATÁLOGO (o mesmo do baixar-skills.bat; um item por linha, campos com |)
#   tipo|categoria|nicho|nome|repositório|alvo|pasta|args|remover|requer|depois|obs|fonte
#   tipo   skill  = copia pastas com SKILL.md (alvo: caminhos separados por vírgula;
#                   * pega todas; . = raiz do repositório, e "pasta" dá o nome)
#          plugin = claude plugin marketplace add + install (alvo = plugin@marketplace)
#          npx    = instalador oficial via npx (alvo = pacote)
#          uvtool = programa em Python (uv tool install; pasta = nome da ferramenta)
#          script = programa com instalador oficial (alvo = URL; pasta = comando)
#   nicho  = 1 fica de fora no modo Recomendado
#   requer = programas que a skill usa (só avisa se faltar)
#   depois = passo extra: chrome, videouse, claudevideo, agentreach, rtk
# ---------------------------------------------------------------------
read -r -d '' CATALOGO <<'EOF'
skill|base|0|Find Skills|vercel-labs/skills|skills/find-skills|||||||Asimov #01
skill|base|0|Skills oficiais da Anthropic (Skill Creator, DOCX, PDF, PPTX, XLSX, Frontend Design...)|anthropics/skills|skills/*|||||||Asimov #02,18,24-27,30,31,34-40,45,49,50; @gestordeaudiencia; @artem.novitckii
skill|base|0|Superpowers|obra/superpowers|skills/*|||||||Asimov #03
skill|base|0|Caveman|JuliusBrussee/caveman|skills/*|||||||Asimov #06
skill|base|0|Last30Days|mvanhorn/last30days-skill|skills/last30days|||||||Asimov #07
skill|base|0|Karpathy Guidelines|multica-ai/andrej-karpathy-skills|skills/karpathy-guidelines|||||||Asimov #33
skill|base|0|I Have ADHD (resposta primeiro, sem enrolação)|ayghri/i-have-adhd|skills/i-have-adhd|||||||@artem.novitckii
skill|base|0|Prompt Master (prompts para qualquer ferramenta de IA)|nidhinjs/prompt-master|.|prompt-master||||||@artem.novitckii
skill|plan|0|Planning With Files|OthmanAdi/planning-with-files|skills/planning-with-files|||||||Asimov #09; @artem.novitckii
skill|plan|0|OpenSpec|Fission-AI/OpenSpec|skills/*|||||||Asimov #10
skill|plan|0|Spec-Driven Development|FredAntB/Spec-Driven-Development|.|spec-driven-development||||||Asimov #11
skill|plan|0|Allium|juxt/allium|skills/*|||||||Asimov #12
skill|plan|0|BMAD Skills|aj-geddes/claude-code-bmad-skills|bmad-planning-orchestrator/skills/*|||||||Asimov #14
npx|plan|0|GSD / Get Shit Done (comandos /gsd)||get-shit-done-cc||--claude --global|--claude --global --uninstall||||Asimov #08
npx|plan|0|PAUL (comandos /paul)||paul-framework||--global|||||Asimov #13
skill|code|0|Matt Pocock: Skills for Real Engineers (Grill Me, TDD, Code Review, Git Guardrails...)|mattpocock/skills|skills/engineering/*,skills/productivity/*,skills/misc/git-guardrails-claude-code,skills/misc/setup-pre-commit|||||||Asimov #04,05,17; @maxcarrau.ia
skill|code|0|Security Audit da Cloudflare (caça falhas de segurança no seu código)|cloudflare/security-audit-skill|skills/security-audit||||node|||@maxcarrau.ia
uvtool|code|0|SkillSpector da NVIDIA (programa que procura falhas de segurança em skills)|NVIDIA/SkillSpector|skillspector||--python 3.12|||||@99hud
skill|code|0|Skill Inspector (o Claude usa o SkillSpector para revisar uma skill antes de instalar)|NVIDIA/SkillSpector|skills/skill-inspector|||||||@99hud
plugin|code|0|Ponytail (modo "dev sênior preguiçoso": a solução mais simples que funciona)|DietrichGebert/ponytail|ponytail@ponytail||||||fica ligado em todo código; /ponytail-help mostra os níveis|@maxcarrau.ia
skill|code|0|Caldo: Untangle Codebase (organiza o código para o Claude) e Prune Tests|caldoai/skills|skills/untangle-codebase,skills/prune-tests|||||||pedido do Arthur
skill|code|0|Claude Code Kit|blencorp/claude-code-kit|cli/core/skills/*,cli/kits/*/skills/*|||||||Asimov #15
skill|code|0|Playwright Skill|lackeyjb/playwright-skill|skills/playwright-skill|||||||Asimov #28
skill|code|0|Firecrawl|firecrawl/cli|skills/firecrawl-agent||||||precisa de conta/API key do Firecrawl|Asimov #41
skill|code|0|Printing Press|mvanhorn/cli-printing-press|skills/printing-press|||||||Asimov #42
plugin|code|0|oh-my-claudecode (vários agentes trabalhando juntos)|Yeachan-Heo/oh-my-claudecode|oh-my-claudecode@omc||||||na primeira vez, digite /omc-setup dentro do claude|
plugin|code|0|Chrome DevTools MCP (Claude controla e inspeciona o Chrome)|ChromeDevTools/chrome-devtools-mcp|chrome-devtools-mcp@chrome-devtools-plugins|||||chrome||
plugin|code|0|Understand Anything (mapa interativo de qualquer código)|Egonex-AI/Understand-Anything|understand-anything@understand-anything|||||||@artem.novitckii
skill|code|1|Jeff Allan Claude Skills|jeffallan/claude-skills|plugin/skills/*|||||||Asimov #16
skill|code|1|Trail of Bits Security|trailofbits/skills|plugins/*/skills/*|||||||Asimov #29
skill|code|1|Axiom (iOS/macOS)|CharlesWiltgen/Axiom|.claude-plugin/plugins/axiom/skills/*||||||só funciona em Mac com Xcode|Asimov #32
skill|design|0|Vercel: Web Design, React Best Practices, Composition|vercel-labs/agent-skills|skills/web-design-guidelines,skills/react-best-practices,skills/composition-patterns|||||||Asimov #19-21
skill|design|0|UI UX Pro Max|nextlevelbuilder/ui-ux-pro-max-skill|.claude/skills/*|||||||Asimov #22
skill|design|0|Impeccable|pbakaus/impeccable|.claude/skills/impeccable|||||||Asimov #23; @maxcarrau.ia
skill|design|0|Hallmark (design sem cara de IA, com checagens)|Nutlope/hallmark|skills/hallmark|||||||@maxcarrau.ia
skill|design|0|Taste Skill (sites com cara de estúdio)|Leonxlnx/taste-skill|skills/taste-skill|||||||@spotdesignn
skill|design|0|Unslop (tira a cara de "feito por IA" do app)|heydamir/unslop|skills/unslop|||||||@artem.novitckii
skill|conteudo|0|Content Skills: Dumbify, Storytelling, Viral Hooks, Anti-AI Writing|artemnovitckii/content-skills|dumbify,storytelling,viral-hooks,anti-ai-writing|||||||@fabianocarvalhojr
skill|conteudo|0|Voice-DNA (escreve com a sua voz; perfil fica em .claude/voice-dna)|arthurdev06/setup-dev.bat|skills/*||||||na primeira vez, peça "monta o meu voice-dna" e cole 10 a 20 textos seus|@fabianocarvalhojr
skill|conteudo|0|Deckset Presentation Expert|doudou1337/deckset-claude-skill|skills/deckset-presentation-expert|||||||Asimov #48
plugin|conteudo|0|Marketing Skills (Corey Haines: copywriting, SEO, anúncios...)|coreyhaines31/marketingskills|marketing-skills@marketingskills|||||||@artem.novitckii
plugin|conteudo|0|Instagram Agent|Jakeschincariol/instagram-agent-skill|instagram-agent@instagram-agent-skill||||||precisa da conta do Instagram|
skill|video|0|Remotion (todas as skills oficiais)|remotion-dev/skills|skills/*||||||precisa de um projeto: npx create-video@latest|Asimov #44
plugin|video|0|Remocn (vídeos com Remotion: /remocn:video)|Remocn/remocn|remocn@remocn|||||||
plugin|video|0|HyperFrames + media-use (vídeo em HTML, trilha, efeitos, narração)|heygen-com/hyperframes|hyperframes@hyperframes||||node,ffmpeg|||@gestordeaudiencia; @spotdesignn
skill|video|0|video-use (edita vídeo conversando)|browser-use/video-use|.|video-use|||uv,ffmpeg|videouse|coloque sua ELEVENLABS_API_KEY no arquivo .env da pasta da skill|@gestordeaudiencia
plugin|video|0|rea-video (desmonta vídeo viral cena por cena)|JuneYaooo/rea-video|rea-video@rea-video||||ffmpeg|||@gestordeaudiencia
skill|video|0|Reanimate (copia animações quadro a quadro)|NiazMorshed2007/reanimate|skills/reanimate||||bun|||@gestordeaudiencia
skill|video|0|ElevenLabs (narração, efeitos sonoros, música, transcrição)|elevenlabs/skills|text-to-speech,speech-to-text,sound-effects,music,dubbing,voice-changer,voice-isolator,setup-api-key||||||precisa de API key da ElevenLabs (ELEVENLABS_API_KEY)|@gestordeaudiencia
plugin|video|0|Claude Video (/watch: o Claude assiste vídeos do YouTube e outros)|bradautomates/claude-video|watch@claude-video||||python,ffmpeg|claudevideo|use no Claude Code: /watch <link do vídeo> e a pergunta|pedido do Arthur
plugin|video|0|Brag (vídeo de lançamento do que você construiu)|latent-spaces/brag|brag@brag|||||||@artem.novitckii
skill|video|1|Music Creation|bitwize-music-studio/claude-ai-music-skills|skills/*|||||||Asimov #46
uvtool|memoria|0|Agent Reach (o Claude lê e pesquisa YouTube, Reddit, X, GitHub... sem API paga)|Panniantong/Agent-Reach|https://github.com/Panniantong/Agent-Reach/releases/latest/download/agent-reach.zip|agent-reach||||agentreach|para ligar mais sites, peça ao Claude: adiciona o canal X no Agent Reach|@99hud
skill|memoria|0|Obsidian Skills oficiais (Markdown, Bases, Canvas, CLI)|obsidianmd/obsidian-skills|plugins/obsidian/skills/*|||||||@artem.novitckii
plugin|memoria|0|Claude-Mem (lembra das sessões anteriores, /mem-search)|thedotmack/claude-mem|claude-mem@thedotmack|||||||@spotdesignn; @artem.novitckii
plugin|memoria|0|Context Mode (arquivos pesados processados fora do chat)|mksglu/context-mode|context-mode@context-mode|||||||@spotdesignn
script|memoria|0|RTK (enxuga a saída dos comandos e corta tokens)|rtk-ai/rtk|https://raw.githubusercontent.com/rtk-ai/rtk/refs/heads/master/install.sh|rtk||||rtk||@spotdesignn
EOF

# Fica de fora (avisado no resumo e no README)
FORA_DO_PACOTE=(
    '#47 Claude Art Skill: o repositório não está mais público no GitHub.'
    'get-brolls (@gestordeaudiencia): software fechado; o acesso é pela Comunidade dos Engenheiros de Vídeo.'
    'FreeLLMAPI (@99hud): não é skill; troca o modelo do Claude Code por modelos grátis de outras empresas.'
    'Claude no Chrome (@spotdesignn): é a extensão oficial do navegador, não uma skill. Instale pela Chrome Web Store.'
)

I_TIPO=(); I_CAT=(); I_NICHO=(); I_NOME=(); I_REPO=(); I_ALVO=(); I_PASTA=()
I_ARGS=(); I_REMOVER=(); I_REQUER=(); I_DEPOIS=(); I_OBS=(); I_FONTE=()
while IFS='|' read -r tipo cat nicho nome repo alvo pasta args remover requer depois obs fonte; do
    [ -z "$tipo" ] && continue
    I_TIPO+=("$tipo"); I_CAT+=("$cat"); I_NICHO+=("$nicho"); I_NOME+=("$nome"); I_REPO+=("$repo")
    I_ALVO+=("$alvo"); I_PASTA+=("$pasta"); I_ARGS+=("$args"); I_REMOVER+=("$remover")
    I_REQUER+=("$requer"); I_DEPOIS+=("$depois"); I_OBS+=("$obs"); I_FONTE+=("$fonte")
done <<< "$CATALOGO"
TOTAL=${#I_TIPO[@]}

# =====================================================================
# Utilitários
# =====================================================================
titulo() {
    printf '\n\033[36m%s\033[0m\n\033[96m  %s\033[0m\n\033[36m%s\033[0m\n' \
        '==================================================================' "$*" \
        '=================================================================='
}
ok()    { printf '\033[32m   + %s\033[0m\n' "$*"; }
aviso() { printf '\033[33m   ! %s\033[0m\n' "$*"; }
erro()  { printf '\033[31m   x %s\033[0m\n' "$*"; }
cinza() { printf '\033[90m     %s\033[0m\n' "$*"; }
tem()   { command -v "$1" >/dev/null 2>&1; }
tem_tty() { { : </dev/tty; } 2>/dev/null; }
minusculas() { printf '%s' "$1" | tr '[:upper:]' '[:lower:]'; }
contem() { local x="$1"; shift; local y; for y in "$@"; do [ "$y" = "$x" ] && return 0; done; return 1; }
ler() {   # ler "pergunta" -> resposta (vazio se não houver teclado)
    local r=""
    if tem_tty; then read -r -p "$1" r </dev/tty; fi
    printf '%s' "$r"
}

tem_programa() {
    case "$1" in
        python) tem python || tem python3 ;;
        google-chrome) tem google-chrome || tem google-chrome-stable ;;
        *) tem "$1" ;;
    esac
}

declare -A COMO=(
    [git]='rode o setup-fedora.sh (ou: sudo dnf install git)'
    [curl]='sudo dnf install curl'
    [node]='rode o setup-fedora.sh (instala o Node.js LTS pelo fnm)'
    [npx]='rode o setup-fedora.sh (vem com o Node.js)'
    [claude]='rode o setup-fedora.sh (ou: curl -fsSL https://claude.ai/install.sh | bash)'
    [uv]='rode o setup-fedora.sh (ou: sudo dnf install uv)'
    [ffmpeg]='rode o setup-fedora.sh (FFmpeg completo do RPM Fusion)'
    [bun]='rode o setup-fedora.sh (ou: curl -fsSL https://bun.sh/install | bash)'
    [python]='sudo dnf install python3 python-unversioned-command'
    [yt-dlp]='sudo dnf install yt-dlp'
    [deno]='rode o setup-fedora.sh (ou: curl -fsSL https://deno.land/install.sh | sh)'
    [skillspector]='escolha a categoria Código no modo 3 (instala pelo uv)'
    [agent-reach]='escolha a categoria Memória no modo 3 (instala pelo uv)'
    [rtk]='escolha a categoria Memória no modo 3 (instalador oficial do RTK)'
    [google-chrome]='rode o setup-fedora.sh (instala o google-chrome-stable)'
)

FALHAS=(); AVISOS=(); PENDENCIAS=()

# ---------------------------------------------------------------------
# Manifesto: o que este script instalou (mesmo formato do .bat)
#   skill:<pasta>|<repo>   plugin:<id>   npx:<pacote>   uvtool:<nome>   script:<comando>
# ---------------------------------------------------------------------
M_SKILLS=(); M_PLUGINS=(); M_NPX=(); M_UVTOOL=(); M_SCRIPT=(); M_OUTROS=()
ler_manifesto() {
    M_SKILLS=(); M_PLUGINS=(); M_NPX=(); M_UVTOOL=(); M_SCRIPT=(); M_OUTROS=()
    [ -f "$MANIFESTO" ] || return 0
    local l
    while IFS= read -r l || [ -n "$l" ]; do
        l="${l%$'\r'}"; l="${l#"${l%%[![:space:]]*}"}"
        [ -z "$l" ] && continue
        case "$l" in
            '#'*) ;;
            skill:*)  l="${l#skill:}"; case "$l" in *'|'*) M_SKILLS+=("$l") ;; *) M_SKILLS+=("$l|") ;; esac ;;
            plugin:*) M_PLUGINS+=("${l#plugin:}") ;;
            npx:*)    M_NPX+=("${l#npx:}") ;;
            uvtool:*) M_UVTOOL+=("${l#uvtool:}") ;;
            script:*) M_SCRIPT+=("${l#script:}") ;;
            winget:*) M_OUTROS+=("$l") ;;          # do Windows; fica anotado como estava
            *)        M_SKILLS+=("$l|") ;;          # versão antiga: só o nome da pasta
        esac
    done < "$MANIFESTO"
}
salvar_manifesto() {
    mkdir -p "$CLAUDE_DIR"
    {
        printf '# Instalado pelo baixar-skills em %s. Rode o baixar-skills (.bat no Windows, .sh no Linux) e escolha 6 para remover.\n' "$(date '+%Y-%m-%d %H:%M')"
        local x
        for x in "${M_SKILLS[@]}";  do printf 'skill:%s\n' "$x"; done | sort -u
        for x in "${M_PLUGINS[@]}"; do printf 'plugin:%s\n' "$x"; done | sort -u
        for x in "${M_NPX[@]}";     do printf 'npx:%s\n' "$x"; done | sort -u
        for x in "${M_UVTOOL[@]}";  do printf 'uvtool:%s\n' "$x"; done | sort -u
        for x in "${M_SCRIPT[@]}";  do printf 'script:%s\n' "$x"; done | sort -u
        for x in "${M_OUTROS[@]}";  do printf '%s\n' "$x"; done | sort -u
    } > "$MANIFESTO.tmp" && mv "$MANIFESTO.tmp" "$MANIFESTO"
}

# Durante a instalação: as que entraram agora + as antigas que não foram trocadas
AGORA_LISTA=(); ANTIGAS=()
declare -A AGORA=()
salvar_progresso() {
    local x novas=("${AGORA_LISTA[@]}")
    for x in "${ANTIGAS[@]}"; do
        [ -n "${AGORA[${x%%|*}]+x}" ] || novas+=("$x")
    done
    M_SKILLS=("${novas[@]}")
    salvar_manifesto
}

# ---------------------------------------------------------------------
# SKILL.md: cabeçalho entre --- com name: e description:
# ---------------------------------------------------------------------
cabecalho() {   # imprime as linhas do cabeçalho; falha se não houver
    awk '{ sub(/\r$/, "") }
         NR == 1 { if ($0 !~ /^---[[:space:]]*$/) exit 1; next }
         /^---[[:space:]]*$/ { achou = 1; exit }
         NR > 80 { exit 1 }
         { print }
         END { if (!achou) exit 1 }' "$1" 2>/dev/null
}
nome_cab() {
    cabecalho "$1" | awk '/^name:/ { sub(/^name:[[:space:]]*/, ""); gsub(/^["'\'' ]+|["'\'' ]+$/, ""); print; exit }'
}
tam_desc() {
    cabecalho "$1" | awk '
        function limpa(s) { gsub(/^[[:space:]]+|[[:space:]]+$/, "", s); return s }
        /^description:/ { dentro = 1; s = $0; sub(/^description:/, "", s); total += length(limpa(s)); next }
        dentro && /^[^[:space:]][^:]*:/ { exit }
        dentro { total += length(limpa($0)) }
        END { print total + 0 }'
}
testar_skillmd() {   # imprime o problema, ou nada se estiver tudo certo
    local f="$1" cab
    [ -f "$f" ] || { echo 'sem SKILL.md'; return; }
    cab="$(cabecalho "$f")" || { echo 'SKILL.md sem cabeçalho entre ---'; return; }
    grep -q '^name:[[:space:]]*[^[:space:]]' <<< "$cab" || { echo 'cabeçalho sem name:'; return; }
    grep -q '^description:' <<< "$cab" || { echo 'cabeçalho sem description:'; return; }
    [ "$(tam_desc "$f")" -gt 0 ] || echo 'description: vazia'
}
# Quando a pasta ganha o prefixo do autor, o name: muda junto (o Claude não aceita dois iguais)
renomear_skill() {
    local f="$1" novo="$2"
    [ -f "$f" ] || return 0
    awk -v novo="$novo" '
        NR == 1 { print; cab = ($0 ~ /^---/); next }
        cab && /^---/ { cab = 0; print; next }
        cab && !feito && /^name:/ { print "name: " novo; feito = 1; next }
        { print }' "$f" > "$f.tmp" && mv "$f.tmp" "$f"
}

# ---------------------------------------------------------------------
# Git: só as pastas necessárias (sparse checkout), com 1 nova tentativa
# ---------------------------------------------------------------------
padroes_sparse() {   # um padrão por linha; nada = repositório inteiro
    local alvo="$1" inc p; local -a incs
    IFS=',' read -r -a incs <<< "$alvo"
    for inc in "${incs[@]}"; do [ "$inc" = "." ] && return 0; done
    for inc in "${incs[@]}"; do
        p="${inc%\*}"; p="${p%/}"
        if [ -z "$p" ]; then echo '/*/'; else echo "/$p/"; fi
    done
}
clonar() {   # clonar <repo> <pasta> [padrões...]
    local repo="$1" dir="$2"; shift 2
    if [ "$repo" = "$ESTE_REPO" ] && [ -n "${BS_LOCAL:-}" ] && [ -d "$BS_LOCAL" ]; then
        rm -rf "$dir"; cp -a "$BS_LOCAL" "$dir"; return 0
    fi
    local url="https://github.com/$repo.git" t
    for t in 1 2; do
        rm -rf "$dir"
        if [ "$#" -eq 0 ]; then
            git -c http.lowSpeedLimit=1000 -c http.lowSpeedTime=60 clone --quiet --depth 1 "$url" "$dir" >/dev/null 2>&1 && return 0
        else
            if git -c http.lowSpeedLimit=1000 -c http.lowSpeedTime=60 clone --quiet --depth 1 --filter=blob:none --sparse "$url" "$dir" >/dev/null 2>&1; then
                git -C "$dir" sparse-checkout set --no-cone '/LICENSE' >/dev/null 2>&1
                printf '%s\n' "$@" > "$dir/.git/info/sparse-checkout"
                git -C "$dir" sparse-checkout reapply >/dev/null 2>&1 && return 0
            fi
        fi
        [ "$t" = 1 ] && { cinza 'falhou, tentando de novo em 3 s...'; sleep 3; }
    done
    return 1
}
achar_skills() {   # achar_skills <alvo> <pasta-raiz> <clone> -> linhas "origem|nome"
    local alvo="$1" pasta="$2" dir="$3" inc p; local -a incs
    IFS=',' read -r -a incs <<< "$alvo"
    for inc in "${incs[@]}"; do
        if [ "$inc" = "." ]; then
            [ -f "$dir/SKILL.md" ] && echo "$dir|$pasta"
            continue
        fi
        for p in $dir/$inc; do
            [ -d "$p" ] && [ -f "$p/SKILL.md" ] || continue
            [ "$(basename "$p")" = template ] && continue
            echo "$p|$(basename "$p")"
        done
    done
}
includes_faltando() {   # caminhos do catálogo que não trouxeram nenhuma SKILL.md
    local alvo="$1" dir="$2" inc p achou; local -a incs
    IFS=',' read -r -a incs <<< "$alvo"
    for inc in "${incs[@]}"; do
        if [ "$inc" = "." ]; then
            [ -f "$dir/SKILL.md" ] || echo '(raiz do repositório)'
            continue
        fi
        achou=0
        for p in $dir/$inc; do [ -d "$p" ] && [ -f "$p/SKILL.md" ] && achou=1; done
        [ "$achou" = 1 ] || echo "$inc"
    done
}

plugins_instalados() {   # ids plugin@marketplace do "claude plugin list"
    tem claude || return 0
    claude plugin list 2>/dev/null | sed -n 's/^[[:space:]]*>[[:space:]]*\([^[:space:]]*@[^[:space:]]*\).*/\1/p'
}

# =====================================================================
# Passos extras de alguns itens
# =====================================================================
depois_chrome() {
    tem_programa google-chrome || PENDENCIAS+=("Chrome DevTools MCP: falta o Google Chrome (ele não funciona com o Brave) — ${COMO[google-chrome]}")
}
depois_videouse() {
    local alvo="$1"
    [ ! -f "$alvo/.env" ] && [ -f "$alvo/.env.example" ] && cp "$alvo/.env.example" "$alvo/.env"
    if tem uv; then
        cinza 'Instalando as dependências Python do video-use (uv sync)...'
        ( cd "$alvo" && uv sync --quiet >/dev/null 2>&1 ) || PENDENCIAS+=("video-use: o 'uv sync' falhou; rode-o dentro de $alvo")
    fi
}
depois_claudevideo() {   # o /watch baixa com yt-dlp, que precisa do Deno para o YouTube
    local c
    for c in yt-dlp deno; do
        tem "$c" || PENDENCIAS+=("Claude Video: falta $c — ${COMO[$c]}")
    done
}
depois_agentreach() {
    if ! tem agent-reach; then PENDENCIAS+=('Agent Reach: num terminal novo, rode "agent-reach setup"'); return; fi
    cinza 'Ligando os canais padrão e instalando a skill do Agent Reach (agent-reach setup)...'
    agent-reach setup >/dev/null 2>&1 || PENDENCIAS+=('Agent Reach: o "agent-reach setup" falhou; rode-o num terminal para ver o motivo')
}
depois_rtk() {
    if ! tem rtk; then PENDENCIAS+=('RTK: abra um terminal novo e rode "rtk init -g" para ligar no Claude Code'); return; fi
    cinza 'Ligando o RTK no Claude Code (rtk init -g)...'
    local rc
    if tem_tty; then rtk init -g </dev/tty; rc=$?; else rtk init -g </dev/null; rc=$?; fi
    [ "$rc" -eq 0 ] || PENDENCIAS+=('RTK: rode "rtk init -g" num terminal novo para ligar no Claude Code')
}
rodar_depois() { [ -n "$1" ] && "depois_$1" "${2:-}"; return 0; }

# =====================================================================
# Instaladores por tipo (devolvem 0 = ok)
# =====================================================================
declare -A DONOS=() USUARIO=()
nome_livre() {   # o nome está livre para esta fonte? (nunca toma skill sua ou de outra fonte)
    local nome="$1" repo="$2"
    [ -n "${AGORA[$nome]+x}" ] && return 1
    [ -n "${USUARIO[$nome]+x}" ] && return 1
    if [ -e "$DESTINO/$nome" ]; then
        [ -n "${DONOS[$nome]+x}" ] && { [ "${DONOS[$nome]}" = "$repo" ] || [ -z "${DONOS[$nome]}" ]; }
        return
    fi
    return 0
}

instalar_skill() {
    local i="$1" repo="${I_REPO[$1]}" alvo="${I_ALVO[$1]}"
    local dir="$TMP/${repo//\//_}" padroes achadas faltando a origem base nome nomecab prefixo n destino novo velha problema
    mapfile -t padroes < <(padroes_sparse "$alvo")
    if ! clonar "$repo" "$dir" "${padroes[@]}"; then
        FALHAS+=("${I_NOME[$i]} ($repo): não consegui baixar"); return 1
    fi
    mapfile -t achadas < <(achar_skills "$alvo" "${I_PASTA[$i]}" "$dir")
    mapfile -t faltando < <(includes_faltando "$alvo" "$dir")
    local tudo_certo=0
    if [ "${#faltando[@]}" -gt 0 ]; then
        # As skills antigas desta fonte ficam como estão (a fonte conta como falha)
        FALHAS+=("${I_NOME[$i]} ($repo): sem SKILL.md em ${faltando[*]}. O repositório mudou de estrutura?")
        tudo_certo=1
    fi
    prefixo="$(minusculas "${repo%%/*}")"
    for a in "${achadas[@]}"; do
        origem="${a%%|*}"; base="${a#*|}"
        nomecab="$(nome_cab "$origem/SKILL.md")"
        nome="$base"
        if ! nome_livre "$nome" "$repo" || { [ -n "$nomecab" ] && [ -n "${USUARIO[$nomecab]+x}" ] && [ "${DONOS[$nome]:-}" != "$repo" ]; }; then
            nome="$(minusculas "$prefixo-$base")"; n=2
            while ! nome_livre "$nome" "$repo"; do nome="$(minusculas "$prefixo-$base")-$n"; n=$((n + 1)); done
        fi
        destino="$DESTINO/$nome"; novo="$DESTINO/.$nome.novo"; velha="$DESTINO/.$nome.velha"

        # Copia para uma pasta temporária e só troca a antiga se tudo copiou
        rm -rf "$novo"
        if ! { mkdir -p "$novo" && cp -a "$origem/." "$novo/" && rm -rf "$novo/.git"; }; then
            rm -rf "$novo"; FALHAS+=("$nome ($repo): erro ao copiar"); erro "$nome  (erro ao copiar)"; tudo_certo=1; continue
        fi
        # Mantém o .env da versão anterior (chaves de API que você já colocou)
        [ -f "$destino/.env" ] && cp -a "$destino/.env" "$novo/.env"
        rm -rf "$velha"
        [ -e "$destino" ] && mv "$destino" "$velha"
        if ! mv "$novo" "$destino"; then
            [ -e "$velha" ] && mv "$velha" "$destino"
            rm -rf "$novo"; FALHAS+=("$nome ($repo): erro ao trocar a pasta"); erro "$nome"; tudo_certo=1; continue
        fi
        rm -rf "$velha"

        [ "$nome" != "$base" ] && renomear_skill "$destino/SKILL.md" "$nome"
        problema="$(testar_skillmd "$destino/SKILL.md")"
        if [ -n "$problema" ]; then AVISOS+=("$nome : $problema (o Claude pode não reconhecer)"); aviso "$nome  ($problema)"
        else ok "$nome"; fi
        AGORA["$nome"]=1; AGORA_LISTA+=("$nome|$repo")
        salvar_progresso   # cada pasta copiada já entra no manifesto
        rodar_depois "${I_DEPOIS[$i]}" "$destino"
    done
    [ "$tudo_certo" = 0 ] && [ "${#achadas[@]}" -gt 0 ]
}

instalar_plugin() {
    local i="$1" id="${I_ALVO[$1]}" repo="${I_REPO[$1]}"
    claude plugin marketplace add "$repo" 2>&1
    claude plugin marketplace update "${id#*@}" >/dev/null 2>&1
    if ! claude plugin install "$id" 2>&1; then
        FALHAS+=("Plugin ${I_NOME[$i]} (no claude: /plugin marketplace add $repo  e  /plugin install $id)"); return 1
    fi
    ok "plugin $id"
    # Só anota como "instalado por este script" se não estava no PC antes
    contem "$id" "${PLUGINS_ANTES[@]}" || M_PLUGINS+=("$id")
    salvar_progresso
    rodar_depois "${I_DEPOIS[$i]}"
}

instalar_npx() {
    local i="$1" pacote="${I_ALVO[$1]}" args
    read -r -a args <<< "${I_ARGS[$1]}"
    if ! npx -y "$pacote@latest" "${args[@]}"; then
        FALHAS+=("${I_NOME[$i]} (rode: npx $pacote@latest ${I_ARGS[$i]})"); return 1
    fi
    M_NPX+=("$pacote"); salvar_progresso
}

instalar_uvtool() {
    local i="$1" pacote="${I_ALVO[$1]}" ferramenta="${I_PASTA[$1]:-${I_ALVO[$1]}}" args ja=0
    read -r -a args <<< "${I_ARGS[$1]}"
    tem "$ferramenta" && ja=1
    # --force reinstala na versão mais nova quando já existe
    if ! uv tool install --force "${args[@]}" "$pacote"; then
        FALHAS+=("${I_NOME[$i]} (rode: uv tool install $pacote)"); return 1
    fi
    if ! tem "$ferramenta"; then
        uv tool update-shell >/dev/null 2>&1
        PENDENCIAS+=("${I_NOME[$i]}: abra um terminal novo para o comando $ferramenta aparecer")
    fi
    ok "$ferramenta"
    [ "$ja" = 1 ] || M_UVTOOL+=("$ferramenta")
    salvar_progresso
    rodar_depois "${I_DEPOIS[$i]}"
}

instalar_script() {
    local i="$1" url="${I_ALVO[$1]}" comando="${I_PASTA[$1]}" ja=0 f="$TMP/instalador.sh"
    tem "$comando" && ja=1
    [ "$ja" = 1 ] && cinza "$comando já está instalado; atualizando pelo instalador oficial..."
    if ! { curl -fsSL --connect-timeout 20 "$url" -o "$f" && sh "$f"; }; then
        if ! tem "$comando"; then FALHAS+=("${I_NOME[$i]} (rode: curl -fsSL $url | sh)"); return 1; fi
    fi
    hash -r
    if ! tem "$comando"; then FALHAS+=("${I_NOME[$i]}: o instalador terminou, mas o comando $comando não apareceu"); return 1; fi
    ok "$comando"
    [ "$ja" = 1 ] || M_SCRIPT+=("$comando")
    salvar_progresso
    rodar_depois "${I_DEPOIS[$i]}"
}

requisitos_faltando() {   # imprime um programa por linha
    local i="$1" r; local -a reqs
    case "${I_TIPO[$i]}" in
        plugin) tem claude || echo claude ;;
        npx)    tem npx || echo npx ;;
        uvtool) tem uv || echo uv ;;
        script) tem curl || echo curl ;;
    esac
    IFS=',' read -r -a reqs <<< "${I_REQUER[$i]}"
    for r in "${reqs[@]}"; do [ -n "$r" ] && ! tem_programa "$r" && echo "$r"; done
}

# =====================================================================
# Modo 4: diagnóstico do que está no PC
# =====================================================================
diagnosticar() {
    titulo 'Programas que as skills usam'
    local c
    for c in git node npx claude uv python ffmpeg yt-dlp deno bun google-chrome rtk agent-reach skillspector; do
        if tem_programa "$c"; then ok "$c"
        elif [ -n "${COMO[$c]+x}" ]; then aviso "$c  — falta: ${COMO[$c]}"
        else aviso "$c  — não encontrado"; fi
    done

    titulo "Skills em $DESTINO"
    if [ ! -d "$DESTINO" ]; then aviso 'A pasta de skills ainda não existe.'; return; fi
    ler_manifesto
    local nossas=() x p arq problema nc soma=0 n=0 nossas_n=0 ruins=() lista=()
    declare -A nomes=()
    for x in "${M_SKILLS[@]}"; do nossas+=("${x%%|*}"); done
    for p in "$DESTINO"/*/; do
        p="${p%/}"; arq="$p/SKILL.md"
        problema="$(testar_skillmd "$arq")"
        if [ -n "$problema" ]; then ruins+=("$(basename "$p"): $problema"); continue; fi
        nc="$(nome_cab "$arq")"
        if [ -n "${nomes[$nc]+x}" ]; then ruins+=("$(basename "$p"): o name '$nc' repete o de ${nomes[$nc]}"); else nomes[$nc]="$(basename "$p")"; fi
        local t; t="$(tam_desc "$arq")"
        soma=$((soma + t)); n=$((n + 1))
        contem "$(basename "$p")" "${nossas[@]}" && nossas_n=$((nossas_n + 1))
        lista+=("$t $(basename "$p")")
    done
    ok "$n skills válidas ($nossas_n instaladas por este script, $((n - nossas_n)) de outras origens)"
    cinza "As descrições somam $soma caracteres. O Claude Code lê todas a cada conversa e corta as"
    cinza 'que não cabem; se ele estiver "esquecendo" skills, remova as que você não usa.'
    printf '\n\033[36m  Descrições mais longas:\033[0m\n'
    printf '%s\n' "${lista[@]}" | sort -rn | head -n 8 | while read -r t nome; do cinza "$(printf '%5s  %s' "$t" "$nome")"; done
    if [ "${#ruins[@]}" -gt 0 ]; then
        printf '\n\033[33m  Com problema (o Claude não carrega ou confunde):\033[0m\n'
        for x in "${ruins[@]}"; do aviso "$x"; done
    fi

    if tem claude; then titulo 'Plugins do Claude Code'; claude plugin list 2>&1; fi

    if tem skillspector; then
        local r="${BS_SKILLSPECTOR:-}"
        [ -z "${BS_MODO:-}" ] && r="$(ler 'Procurar falhas de segurança em todas as skills com o SkillSpector? Leva alguns minutos (s/N) ')"
        case "$r" in [sS]*)
            titulo 'SkillSpector (análise estática, sem gastar API)'
            local rel="$HOME/skillspector-relatorio.json"
            cinza 'Analisando... (o relatório completo vai para ~/skillspector-relatorio.json)'
            skillspector scan "$DESTINO" --recursive --max-skills 1000 --no-llm --format json --output "$rel" >/dev/null 2>&1
            if ! python3 - "$rel" <<'PY'
import json, sys
try:
    rel = json.load(open(sys.argv[1], encoding='utf-8'))
except Exception:
    sys.exit(1)
skills = rel.get('skills') or []
if not skills:
    sys.exit(1)
for nivel in ('CRITICAL', 'HIGH', 'MEDIUM', 'LOW'):
    n = sum(1 for s in skills if s.get('risk_severity') == nivel)
    if n:
        print(f"     {nivel:<9} {n} skills")
if rel.get('skills_omitted'):
    print(f"   ! {rel['skills_omitted']} skills ficaram fora da análise (limite do SkillSpector).")
risco = sorted((s for s in skills if s.get('risk_severity') in ('CRITICAL', 'HIGH')), key=lambda s: -s.get('risk_score', 0))
if risco:
    print('\n  Para revisar (risco alto ou crítico):')
    for s in risco:
        print(f"   ! {s.get('risk_score', 0):>3}/100  {s.get('name')}  ({s.get('finding_count', 0)} achados)")
    print('     Risco alto não quer dizer malicioso: skills que rodam comandos ou leem arquivos também pontuam.')
    print('     Para uma skill, peça ao Claude: "usa o skill-inspector na skill <nome>".')
else:
    print('   + Nenhuma skill com risco alto ou crítico.')
PY
            then
                aviso 'O SkillSpector não gerou o relatório. Rode no terminal para ver o erro:'
                cinza "skillspector scan \"$DESTINO\" --recursive --no-llm"
            fi ;;
        esac
    else
        cinza 'Dica: com o SkillSpector instalado (categoria Código), este modo também procura falhas de segurança nas skills.'
    fi
}

# =====================================================================
# Modo 5: checa o catálogo inteiro sem instalar nada (usado também no CI)
# =====================================================================
checar_catalogo() {
    local ruins=() i rotulo dir padroes achadas faltando invalidas a
    for ((i = 0; i < TOTAL; i++)); do
        rotulo="$(printf '[%2d/%d] %-6s %s' $((i + 1)) "$TOTAL" "${I_TIPO[$i]}" "${I_NOME[$i]}")"
        dir="$TMP/chk_${I_REPO[$i]//\//_}"
        case "${I_TIPO[$i]}" in
            skill)
                mapfile -t padroes < <(padroes_sparse "${I_ALVO[$i]}")
                if ! clonar "${I_REPO[$i]}" "$dir" "${padroes[@]}"; then ruins+=("$rotulo  -> não baixou (${I_REPO[$i]})"); erro "$rotulo"; continue; fi
                mapfile -t achadas < <(achar_skills "${I_ALVO[$i]}" "${I_PASTA[$i]}" "$dir")
                mapfile -t faltando < <(includes_faltando "${I_ALVO[$i]}" "$dir")
                invalidas=()
                for a in "${achadas[@]}"; do [ -n "$(testar_skillmd "${a%%|*}/SKILL.md")" ] && invalidas+=("${a#*|}"); done
                if [ "${#faltando[@]}" -gt 0 ]; then ruins+=("$rotulo  -> nenhuma SKILL.md em ${faltando[*]}"); erro "$rotulo"
                elif [ "${#invalidas[@]}" -gt 0 ]; then aviso "$rotulo  (${#achadas[@]} skills, ${#invalidas[@]} com cabeçalho estranho: ${invalidas[*]})"
                else ok "$rotulo  (${#achadas[@]} skills)"; fi ;;
            plugin)
                if ! clonar "${I_REPO[$i]}" "$dir" '/.claude-plugin/'; then ruins+=("$rotulo  -> não baixou (${I_REPO[$i]})"); erro "$rotulo"; continue; fi
                local res
                res="$(python3 - "$dir/.claude-plugin/marketplace.json" "${I_ALVO[$i]}" <<'PY'
import json, sys
arq, ident = sys.argv[1], sys.argv[2]
plugin, mkt = ident.split('@', 1)
try:
    j = json.load(open(arq, encoding='utf-8'))
except FileNotFoundError:
    print('não tem .claude-plugin/marketplace.json'); sys.exit(1)
nomes = [p.get('name') for p in j.get('plugins', [])]
if j.get('name') != mkt:
    print(f"o marketplace se chama '{j.get('name')}', não '{mkt}'"); sys.exit(1)
if plugin not in nomes:
    print(f"o marketplace não tem o plugin '{plugin}' (tem: {', '.join(map(str, nomes))})"); sys.exit(1)
PY
)"
                if [ $? -eq 0 ]; then ok "$rotulo  (${I_ALVO[$i]})"; else ruins+=("$rotulo  -> $res"); erro "$rotulo"; fi ;;
            npx)
                if tem npm; then
                    local v; v="$(npm view "${I_ALVO[$i]}" version 2>/dev/null)"
                    if [ -n "$v" ]; then ok "$rotulo  (${I_ALVO[$i]} $v)"; else ruins+=("$rotulo  -> pacote ${I_ALVO[$i]} não existe no npm"); erro "$rotulo"; fi
                else aviso "$rotulo  (sem npm aqui para checar)"; fi ;;
            uvtool|script)
                if git ls-remote --exit-code "https://github.com/${I_REPO[$i]}.git" HEAD >/dev/null 2>&1; then ok "$rotulo  (repositório ${I_REPO[$i]} existe)"
                else ruins+=("$rotulo  -> repositório ${I_REPO[$i]} não existe"); erro "$rotulo"; fi ;;
        esac
        rm -rf "$dir"
    done
    titulo 'RESULTADO'
    if [ "${#ruins[@]}" -gt 0 ]; then
        for a in "${ruins[@]}"; do erro "$a"; done
        return 1
    fi
    ok "Os $TOTAL itens do catálogo estão de pé."
}

# =====================================================================
# Modo 6: remover
# =====================================================================
remover_tudo() {
    titulo 'Removendo o que este script instalou'
    ler_manifesto
    local resta_s=() resta_p=() resta_n=() resta_u=() resta_x=() n_s=0 n_p=0 x nome instalados=() i
    for x in "${M_SKILLS[@]}"; do
        nome="${x%%|*}"
        rm -rf "${DESTINO:?}/$nome"
        if [ -e "$DESTINO/$nome" ]; then resta_s+=("$x"); erro "não consegui apagar $nome"; else cinza "- $nome"; n_s=$((n_s + 1)); fi
    done
    mapfile -t instalados < <(plugins_instalados)
    for x in "${M_PLUGINS[@]}"; do
        if ! tem claude; then resta_p+=("$x"); continue; fi
        contem "$x" "${instalados[@]}" || continue   # já não está no Claude Code
        printf '\033[33m-> Desinstalando o plugin %s\033[0m\n' "$x"
        if claude plugin uninstall "$x" 2>&1; then n_p=$((n_p + 1)); else resta_p+=("$x"); fi
    done
    for x in "${M_NPX[@]}"; do
        local rem=""
        for ((i = 0; i < TOTAL; i++)); do [ "${I_TIPO[$i]}" = npx ] && [ "${I_ALVO[$i]}" = "$x" ] && rem="${I_REMOVER[$i]}"; done
        [ -z "$rem" ] && continue                      # sem desinstalador (PAUL): avisado abaixo
        if ! tem npx; then resta_n+=("$x"); continue; fi
        printf '\033[33m-> Desinstalando %s\033[0m\n' "$x"
        local args; read -r -a args <<< "$rem"
        npx -y "$x@latest" "${args[@]}" || resta_n+=("$x")
    done
    for x in "${M_UVTOOL[@]}"; do
        if ! tem uv; then resta_u+=("$x"); continue; fi
        printf '\033[33m-> Desinstalando %s\033[0m\n' "$x"
        uv tool uninstall "$x" || resta_u+=("$x")
    done
    for x in "${M_SCRIPT[@]}"; do
        if [ "$x" = rtk ] && tem rtk; then printf '\033[33m-> Desligando o RTK do Claude Code\033[0m\n'; rtk init -g --uninstall </dev/null; fi
        printf '\033[33m-> Apagando %s\033[0m\n' "$HOME/.local/bin/$x"
        rm -f "$HOME/.local/bin/$x"
        [ -e "$HOME/.local/bin/$x" ] && resta_x+=("$x")
    done
    local tinha_paul=0; contem paul-framework "${M_NPX[@]}" && tinha_paul=1
    M_SKILLS=("${resta_s[@]}"); M_PLUGINS=("${resta_p[@]}"); M_NPX=("${resta_n[@]}"); M_UVTOOL=("${resta_u[@]}"); M_SCRIPT=("${resta_x[@]}")
    local sobrou=$(( ${#resta_s[@]} + ${#resta_p[@]} + ${#resta_n[@]} + ${#resta_u[@]} + ${#resta_x[@]} + ${#M_OUTROS[@]} ))
    if [ "$sobrou" -gt 0 ]; then salvar_manifesto; else rm -f "$MANIFESTO"; fi
    printf '\n'; ok "Removidas $n_s skills e $n_p plugins."
    local sobrou_aqui=$(( sobrou - ${#M_OUTROS[@]} ))
    [ "$sobrou_aqui" -gt 0 ] && aviso "$sobrou_aqui itens não saíram (falta programa ou deu erro). Eles continuam anotados: rode o modo 6 de novo depois."
    [ "${#M_OUTROS[@]}" -gt 0 ] && cinza "O manifesto também tinha itens do Windows (winget); ficaram anotados como estavam."
    [ "$tinha_paul" = 1 ] && aviso 'O PAUL não tem desinstalador: se quiser tirar, apague a pasta "paul" em ~/.claude/commands'
    cinza 'O seu perfil do voice-dna (~/.claude/voice-dna) não foi apagado.'
    [ "$sobrou_aqui" -eq 0 ]
}

# =====================================================================
# Menu
# =====================================================================
exec > >(tee "$LOG") 2>&1

n_skills=0; n_plugins=0
for ((i = 0; i < TOTAL; i++)); do
    [ "${I_TIPO[$i]}" = skill ] && n_skills=$((n_skills + 1))
    [ "${I_TIPO[$i]}" = plugin ] && n_plugins=$((n_plugins + 1))
done
titulo "Claude Skills — $TOTAL itens do guia Asimov e dos posts salvos"
printf '  [1] TUDO\n'
printf '  [2] RECOMENDADO      — tudo menos as de nicho (Trail of Bits, Axiom/iOS, Music, Jeff Allan)\n'
printf '  [3] ESCOLHER         — só as categorias que você quiser (soma ao que já tem)\n'
printf '  [4] DIAGNÓSTICO      — confere o que está instalado e o que falta no PC\n'
printf '  [5] CHECAR CATÁLOGO  — testa se todos os links ainda funcionam, sem instalar\n'
printf '  [6] REMOVER          — apaga só o que este script instalou\n\n'
cinza "$n_skills fontes de skills, $n_plugins plugins do Claude Code, GSD, PAUL e RTK."
cinza 'Com centenas de skills o Claude Code corta descrições: o modo 4 mostra quais pesam mais.'

MODO="${BS_MODO:-}"
[ "$MODO" = checar ] && MODO=5
if [ -z "$MODO" ] && ! tem_tty; then
    erro 'Sem teclado para o menu: rode num terminal ou defina BS_MODO (1 a 6).'; exit 1
fi
while ! contem "$MODO" 1 2 3 4 5 6; do
    tem_tty || { erro "BS_MODO=$MODO não existe: use de 1 a 6."; exit 1; }
    MODO="$(ler 'Digite de 1 a 6: ')"; MODO="${MODO// /}"
done

if [ "$MODO" = 4 ]; then diagnosticar; exit 0; fi
if [ "$MODO" = 6 ]; then remover_tudo; exit $?; fi
if ! tem git; then erro "Git não encontrado: ${COMO[git]}"; exit 1; fi
if [ "$MODO" = 5 ]; then checar_catalogo; exit $?; fi

# =====================================================================
# Instalar (modos 1, 2 e 3)
# =====================================================================
SELECAO=()
case "$MODO" in
    1) for ((i = 0; i < TOTAL; i++)); do SELECAO+=("$i"); done ;;
    2) for ((i = 0; i < TOTAL; i++)); do [ "${I_NICHO[$i]}" = 1 ] || SELECAO+=("$i"); done ;;
    3)
        printf '\n'
        for k in "${!CAT_IDS[@]}"; do
            q=0; for ((i = 0; i < TOTAL; i++)); do [ "${I_CAT[$i]}" = "${CAT_IDS[$k]}" ] && q=$((q + 1)); done
            printf '  [%d] %s  (%d itens)\n' $((k + 1)) "${CAT_NOME[${CAT_IDS[$k]}]}" "$q"
        done
        RESP="${BS_CATEGORIAS:-}"
        while [ -z "$RESP" ]; do RESP="$(ler 'Números separados por vírgula (ex.: 1,5,6): ')"; tem_tty || break; done
        CATS=()
        for p in ${RESP//[,;]/ }; do
            case "$p" in *[!0-9]*|'') continue ;; esac
            [ "$p" -ge 1 ] && [ "$p" -le "${#CAT_IDS[@]}" ] && CATS+=("${CAT_IDS[$((p - 1))]}")
        done
        NICHO=n
        tem_nicho=0
        for ((i = 0; i < TOTAL; i++)); do [ "${I_NICHO[$i]}" = 1 ] && contem "${I_CAT[$i]}" "${CATS[@]}" && tem_nicho=1; done
        if [ "$tem_nicho" = 1 ] && [ -z "${BS_MODO:-}" ]; then NICHO="$(ler 'Incluir as de nicho dessas categorias? (s/N) ')"; fi
        for ((i = 0; i < TOTAL; i++)); do
            contem "${I_CAT[$i]}" "${CATS[@]}" || continue
            case "$NICHO" in [sS]*) ;; *) [ "${I_NICHO[$i]}" = 1 ] && continue ;; esac
            SELECAO+=("$i")
        done ;;
esac
SINCRONIZAR=1; [ "$MODO" = 3 ] && SINCRONIZAR=0   # nos modos 1 e 2, o que saiu do catálogo é apagado

# Pré-requisitos: o que não dá para instalar agora e o que vai precisar de algo depois
declare -A PULAR=()
for i in "${SELECAO[@]}"; do
    mapfile -t faltam < <(requisitos_faltando "$i")
    [ "${#faltam[@]}" -eq 0 ] && continue
    instalador=""
    for f in "${faltam[@]}"; do
        case "${I_TIPO[$i]}:$f" in plugin:claude|npx:npx|uvtool:uv|script:curl) instalador="$f"; break ;; esac
    done
    if [ -n "$instalador" ]; then
        PULAR[$i]=1
        PENDENCIAS+=("${I_NOME[$i]}: falta $instalador — ${COMO[$instalador]}")
    else
        for f in "${faltam[@]}"; do PENDENCIAS+=("${I_NOME[$i]}: instala, mas precisa de $f para funcionar — ${COMO[$f]:-instale o $f}"); done
    fi
done

mkdir -p "$DESTINO"
ler_manifesto
ANTIGAS=("${M_SKILLS[@]}")
for x in "${ANTIGAS[@]}"; do DONOS["${x%%|*}"]="${x#*|}"; done   # pasta -> repositório de onde veio
for p in "$DESTINO"/*/; do                                      # skills que não vieram deste script
    p="${p%/}"; b="$(basename "$p")"
    [ -n "${DONOS[$b]+x}" ] && continue
    case "$b" in .*) continue ;; esac
    USUARIO["$b"]=1
    if [ -f "$p/SKILL.md" ]; then nc="$(nome_cab "$p/SKILL.md")"; [ -n "$nc" ] && USUARIO["$nc"]=1; fi
done
PLUGINS_ANTES=()                                                # plugins que já estavam no PC
while IFS= read -r x; do
    [ -n "$x" ] && ! contem "$x" "${M_PLUGINS[@]}" && PLUGINS_ANTES+=("$x")
done < <(plugins_instalados)

REPOS_FALHOS=()
declare -A FEITOS=()
n=0
for cat in "${CAT_IDS[@]}"; do
    da_cat=()
    for i in "${SELECAO[@]}"; do [ "${I_CAT[$i]}" = "$cat" ] && da_cat+=("$i"); done
    [ "${#da_cat[@]}" -eq 0 ] && continue
    printf '\n\033[35m>>> %s\033[0m\n' "${CAT_NOME[$cat]}"
    for i in "${da_cat[@]}"; do
        n=$((n + 1))
        titulo "[$n/${#SELECAO[@]}] ${I_NOME[$i]}"
        [ -n "${I_FONTE[$i]}" ] && cinza "indicação: ${I_FONTE[$i]}"
        if [ -n "${PULAR[$i]+x}" ]; then aviso 'pulado: falta programa (veja as pendências no fim)'; continue; fi
        case "${I_TIPO[$i]}" in
            skill)  instalar_skill "$i" ;;
            plugin) instalar_plugin "$i" ;;
            npx)    instalar_npx "$i" ;;
            uvtool) instalar_uvtool "$i" ;;
            script) instalar_script "$i" ;;
        esac
        rc=$?
        if [ "${I_TIPO[$i]}" = skill ] && [ "$rc" -ne 0 ]; then REPOS_FALHOS+=("${I_REPO[$i]}"); fi
        if [ "$rc" -ne 0 ]; then erro 'falhou, seguindo para o próximo'
        elif [ -n "${I_OBS[$i]}" ]; then PENDENCIAS+=("${I_NOME[$i]}: ${I_OBS[$i]}"); fi
        FEITOS[$cat]=$(( ${FEITOS[$cat]:-0} + 1 ))
        salvar_progresso   # se a janela fechar no meio, o que já entrou fica anotado
    done
done

# Skills de execuções anteriores que não vieram agora.
# Só os modos 1 e 2 apagam, e nunca as de uma fonte que falhou.
novas=("${AGORA_LISTA[@]}"); removidas=0
for x in "${ANTIGAS[@]}"; do
    nome="${x%%|*}"; repo="${x#*|}"
    [ -n "${AGORA[$nome]+x}" ] && continue
    apagar=0
    if [ "$SINCRONIZAR" = 1 ] && ! contem "$repo" "${REPOS_FALHOS[@]}"; then
        { [ -n "$repo" ] || [ "${#REPOS_FALHOS[@]}" -eq 0 ]; } && apagar=1
    fi
    if [ "$apagar" = 1 ]; then
        [ -e "$DESTINO/$nome" ] && { rm -rf "${DESTINO:?}/$nome"; removidas=$((removidas + 1)); }
    elif [ -e "$DESTINO/$nome" ]; then
        novas+=("$x")
    fi
done
M_SKILLS=("${novas[@]}")
salvar_manifesto

# =====================================================================
titulo 'RESUMO'
printf '\033[32m  Skills instaladas agora: %d  ->  %s\033[0m\n' "${#AGORA_LISTA[@]}" "$DESTINO"
for cat in "${CAT_IDS[@]}"; do [ -n "${FEITOS[$cat]+x}" ] && cinza "$(printf '%-40s %d itens' "${CAT_NOME[$cat]}" "${FEITOS[$cat]}")"; done
[ "$removidas" -gt 0 ] && cinza "$removidas skills antigas que saíram do catálogo foram apagadas."
printf '\n\033[90m  Fora do pacote:\033[0m\n'
for x in "${FORA_DO_PACOTE[@]}"; do cinza "$x"; done
if [ "${#AVISOS[@]}" -gt 0 ]; then printf '\n\033[33m  Avisos:\033[0m\n'; for x in "${AVISOS[@]}"; do aviso "$x"; done; fi
if [ "${#PENDENCIAS[@]}" -gt 0 ]; then
    printf '\n\033[33m  Para tudo funcionar:\033[0m\n'
    printf '%s\n' "${PENDENCIAS[@]}" | awk '!visto[$0]++' | while IFS= read -r x; do aviso "$x"; done
fi
if [ "${#FALHAS[@]}" -gt 0 ]; then printf '\n\033[31m  Falharam:\033[0m\n'; for x in "${FALHAS[@]}"; do erro "$x"; done; fi
printf '\n\033[96mPRÓXIMOS PASSOS\033[0m\n'
printf '  1. Feche e abra o Claude Code (claude) para ele carregar tudo.\n'
printf '  2. Pergunte: "What skills are available?" para ver a lista.\n'
printf '  3. Rode ./baixar-skills.sh de novo e escolha 4 para ver se alguma skill está com problema.\n'
printf '  O log desta execução fica em %s\n' "$LOG"
[ "${#FALHAS[@]}" -eq 0 ]
