#!/usr/bin/env bash
INICIO=$(date +%s)
ARCH="$(uname -m)"

OK=()
FALHAS=()
AVISOS=()

# ---------------------------------------------------------------------
# Utilitários
# ---------------------------------------------------------------------
titulo() {
    printf '\n\033[36m%s\033[0m\n' "================================================================"
    printf '\033[96m  %s\033[0m\n' "$*"
    printf '\033[36m%s\033[0m\n' "================================================================"
}
ok() {
    printf '\033[32m   + %s\033[0m\n' "$*"
    OK+=("$*")
}
aviso() {
    printf '\033[33m   ! %s\033[0m\n' "$*"
    AVISOS+=("$*")
}
falha() {
    printf '\033[31m   x %s\033[0m\n' "$*"
    FALHAS+=("$*")
}
info() { printf '     %s\n' "$*"; }
tem() { command -v "$1" >/dev/null 2>&1; }
# curl que desiste de conexão parada (mais de 60 s abaixo de 1 KB/s), sem limitar downloads lentos
curlx() { curl --connect-timeout 20 --speed-limit 1000 --speed-time 60 "$@"; }
tem_tty() { { : </dev/tty; } 2>/dev/null; }

# perguntar <variável-de-ambiente> <texto> <padrão>  -> imprime a resposta
perguntar() {
    local var="$1" texto="$2" padrao="$3" resp=""
    if [ -n "${!var:-}" ]; then
        printf '%s' "${!var}"; return
    fi
    if tem_tty; then
        read -r -p "$texto [$padrao]: " resp </dev/tty
    fi
    printf '%s' "${resp:-$padrao}"
}
sim() { case "$1" in [sSyY]*) return 0 ;; *) return 1 ;; esac; }

# Baixa um script de instalação oficial e roda (sem "curl | bash" cego: falha se o download falhar)
rodar_instalador() {
    local url="$1"; shift
    local tmp
    tmp="$(mktemp)"
    if curlx -fsSL "$url" -o "$tmp"; then
        bash "$tmp" "$@"
        local rc=$?
        rm -f "$tmp"; return $rc
    fi
    rm -f "$tmp"; return 1
}

# Escreve (ou troca) um bloco entre marcadores num arquivo de configuração
bloco_em() {
    local arquivo="$1" conteudo="$2"
    local ini="# >>> $SETUP >>>" fim="# <<< $SETUP <<<"
    touch "$arquivo"
    # Monta o arquivo novo inteiro num temporário e só então troca (nunca fica pela metade):
    # tira o bloco antigo e as linhas em branco do fim, e põe o bloco novo
    awk -v ini="$ini" -v fim="$fim" '
        $0 == ini { pular = 1; next }
        $0 == fim { pular = 0; next }
        pular { next }
        $0 == "" { vazias = vazias "\n"; next }
        { printf "%s", vazias; vazias = ""; print }' "$arquivo" >"$arquivo.tmp" &&
        printf '\n%s\n%s\n%s\n' "$ini" "$conteudo" "$fim" >>"$arquivo.tmp" &&
        mv "$arquivo.tmp" "$arquivo"
}

caminhos_do_usuario() {
    for d in "$HOME/.local/bin" "$HOME/.bun/bin" "$HOME/.deno/bin" "$HOME/.cargo/bin" "$HOME/.dotnet" "$HOME/go/bin" "$HOME/.local/share/fnm"; do
        case ":$PATH:" in *":$d:"*) ;; *) PATH="$d:$PATH" ;; esac
    done
    export PATH
    if tem fnm; then eval "$(fnm env --shell bash 2>/dev/null)" || true; fi
}

perguntas() {
    # ---------------------------------------------------------------------
    # 1. Perguntas (todas agora, depois pode sair de perto do PC)
    # ---------------------------------------------------------------------
    printf '\nEscolha o pacote:\n'
    printf '  [1] ESSENCIAL — terminal bonito, Git, VS Code, Node.js, Python, ferramentas de terminal, Claude Code\n'
    printf '  [2] COMPLETO  — tudo do 1 + Go, Java, .NET, Rust e Docker (pede reiniciar no final)\n'
    PERFIL="$(perguntar SF_PERFIL 'Digite 1 ou 2' 1)"
    [ "$PERFIL" = "2" ] || PERFIL=1

    printf '\nConfiguração do Git (autor dos seus commits). Pode deixar em branco para pular.\n'
    GIT_NOME="$(perguntar SF_GIT_NOME 'Seu nome (ex.: Arthur Rocha)' '')"
    GIT_EMAIL="$(perguntar SF_GIT_EMAIL 'Seu e-mail (de preferência o do GitHub)' '')"

    printf '\n'
    USAR_ZSH="$(perguntar SF_ZSH 'Usar o zsh como shell padrão (autocompletar e sugestões)? s/n' s)"

    DESKTOP=n
    perguntar_desktop
    printf '\n'
    NEOVIM="$(perguntar SF_NEOVIM 'Instalar o Neovim pronto (LazyVim + Catppuccin + árvore de arquivos)? s/n' s)"

    printf '\nSkills do Claude Code (o mesmo catálogo do baixar-skills.bat):\n'
    printf '  [1] TUDO   [2] RECOMENDADO (sem as de nicho)   [3] ESCOLHER CATEGORIAS   [0] AGORA NÃO\n'
    SKILLS="$(perguntar SF_SKILLS 'Digite de 0 a 3' 2)"
    case "$SKILLS" in 1 | 2 | 3) ;; *) SKILLS=0 ;; esac
    CATEGORIAS=""
    if [ "$SKILLS" = "3" ]; then
        printf '  1 Base e produtividade | 2 Planejamento e specs | 3 Código, testes e segurança\n'
        printf '  4 Design e front-end | 5 Escrita, conteúdo e marketing | 6 Vídeo, áudio e animação\n'
        printf '  7 Memória, notas e economia de tokens\n'
        CATEGORIAS="$(perguntar SF_CATEGORIAS 'Números separados por vírgula' '1,3,4,6')"
    fi
}

terminal() {
    # eza (ls com ícones) não tem pacote no Fedora: vem do GitHub oficial
    titulo 'eza (ls com ícones)'
    if tem eza; then
        ok 'eza (já instalado)'
    else
        case "$ARCH" in x86_64) EZA_ARQ=x86_64 ;; aarch64) EZA_ARQ=aarch64 ;; *) EZA_ARQ="" ;; esac
        TMPE="$(mktemp -d)"
        if [ -n "$EZA_ARQ" ] &&
            curlx -fsSL -o "$TMPE/eza.tgz" "https://github.com/eza-community/eza/releases/latest/download/eza_${EZA_ARQ}-unknown-linux-gnu.tar.gz" &&
            tar -xzf "$TMPE/eza.tgz" -C "$TMPE" && install -m 755 "$TMPE/eza" "$HOME/.local/bin/eza"; then
            ok 'eza'
        else
            falha 'eza (o ll usa o ls normal)'
        fi
        rm -rf "$TMPE"
    fi

    # ---------------------------------------------------------------------
    # 4. Terminal: Kitty + fonte Nerd Font + tema Catppuccin
    # ---------------------------------------------------------------------
    titulo 'Fonte JetBrainsMono Nerd Font'
    FONTDIR="$HOME/.local/share/fonts/JetBrainsMonoNerd"
    if fc-list 2>/dev/null | grep -qi 'JetBrainsMono Nerd'; then
        ok 'JetBrainsMono Nerd Font (já instalada)'
    else
        mkdir -p "$FONTDIR"
        TMPF="$(mktemp -d)"
        if curlx -fsSL -o "$TMPF/font.tar.xz" https://github.com/ryanoasis/nerd-fonts/releases/latest/download/JetBrainsMono.tar.xz &&
            tar -xJf "$TMPF/font.tar.xz" -C "$FONTDIR"; then
            fc-cache -f >/dev/null 2>&1
            ok 'JetBrainsMono Nerd Font'
        else
            falha 'JetBrainsMono Nerd Font'
        fi
        rm -rf "$TMPF"
    fi

    titulo 'Terminal Kitty'
    SHELL_PREF="/bin/bash"
    sim "$USAR_ZSH" && tem zsh && SHELL_PREF="$(command -v zsh)"
    if tem kitty; then
        KCONF="$HOME/.config/kitty"
        mkdir -p "$KCONF"
        if [ ! -f "$KCONF/kitty.conf" ]; then
            # Tema oficial da Catppuccin (Mocha), o mesmo do Konsole, do VS Code e do Windows
            cat >"$KCONF/current-theme.conf" <<'EOF'
## name:     Catppuccin Kitty Mocha
## author:   Catppuccin Org
## license:  MIT
## upstream: https://github.com/catppuccin/kitty/blob/main/themes/mocha.conf
## blurb:    Soothing pastel theme for the high-spirited!
# The basic colors
foreground              #cdd6f4
background              #1e1e2e
selection_foreground    #1e1e2e
selection_background    #f5e0dc
# Cursor colors
cursor                  #f5e0dc
cursor_text_color       #1e1e2e
# Scrollbar colors
scrollbar_handle_color  #9399b2
scrollbar_track_color   #45475a
# URL color when hovering with mouse
url_color               #f5e0dc
# Kitty window border colors
active_border_color     #b4befe
inactive_border_color   #6c7086
bell_border_color       #f9e2af
# OS Window titlebar colors
wayland_titlebar_color system
macos_titlebar_color system
# Tab bar colors
active_tab_foreground   #11111b
active_tab_background   #cba6f7
inactive_tab_foreground #cdd6f4
inactive_tab_background #181825
tab_bar_background      #11111b
# Colors for marks (marked text in the terminal)
mark1_foreground #1e1e2e
mark1_background #b4befe
mark2_foreground #1e1e2e
mark2_background #cba6f7
mark3_foreground #1e1e2e
mark3_background #74c7ec
# The 16 terminal colors
# black
color0 #45475a
color8 #585b70
# red
color1 #f38ba8
color9 #f37799
# green
color2  #a6e3a1
color10 #89d88b
# yellow
color3  #f9e2af
color11 #ebd391
# blue
color4  #89b4fa
color12 #74a8fc
# magenta
color5  #f5c2e7
color13 #f2aede
# cyan
color6  #94e2d5
color14 #6bd7ca
# white
color7  #a6adc8
color15 #bac2de
EOF
            cat >"$KCONF/kitty.conf" <<'EOF'
# Criado pelo setup de desenvolvimento — mude à vontade (Ctrl+Shift+F5 recarrega)
include current-theme.conf

font_family          JetBrainsMono Nerd Font
font_size            12.0
window_padding_width 8
background_opacity   0.96
cursor_shape         beam
cursor_trail         3
copy_on_select       clipboard
strip_trailing_spaces smart
enable_audio_bell    no
confirm_os_window_close 0
tab_bar_edge         top
tab_bar_style        powerline
tab_powerline_style  slanted
shell_integration    enabled
EOF
            ok 'Kitty configurado (tema Catppuccin Mocha + Nerd Font)'
        else
            aviso 'O Kitty já tinha configuração; não mexi. Tema: kitty +kitten themes "Catppuccin-Mocha"'
        fi
        # Kitty como terminal padrão do KDE (atalho Ctrl+Alt+T e "Abrir terminal aqui")
        if tem kwriteconfig6; then
            kwriteconfig6 --file kdeglobals --group General --key TerminalApplication kitty
            kwriteconfig6 --file kdeglobals --group General --key TerminalService kitty.desktop
            ok 'Kitty é o terminal padrão do KDE'
        fi
    fi

    if tem konsole || [ "$SETUP" = setup-fedora ]; then
        # Konsole (o terminal que já vem no KDE) com o mesmo tema
        KDIR="$HOME/.local/share/konsole"
        mkdir -p "$KDIR"
        cat >"$KDIR/Catppuccin-Mocha.colorscheme" <<'EOF'
[Background]
Color=30,30,46
[BackgroundFaint]
Color=30,30,46
[BackgroundIntense]
Color=30,30,46
[Color0]
Color=69,71,90
[Color0Faint]
Color=69,71,90
[Color0Intense]
Color=88,91,112
[Color1]
Color=243,139,168
[Color1Faint]
Color=243,139,168
[Color1Intense]
Color=243,139,168
[Color2]
Color=166,227,161
[Color2Faint]
Color=166,227,161
[Color2Intense]
Color=166,227,161
[Color3]
Color=249,226,175
[Color3Faint]
Color=249,226,175
[Color3Intense]
Color=249,226,175
[Color4]
Color=137,180,250
[Color4Faint]
Color=137,180,250
[Color4Intense]
Color=137,180,250
[Color5]
Color=245,194,231
[Color5Faint]
Color=245,194,231
[Color5Intense]
Color=245,194,231
[Color6]
Color=148,226,213
[Color6Faint]
Color=148,226,213
[Color6Intense]
Color=148,226,213
[Color7]
Color=186,194,222
[Color7Faint]
Color=186,194,222
[Color7Intense]
Color=166,173,200
[Foreground]
Color=205,214,244
[ForegroundFaint]
Color=205,214,244
[ForegroundIntense]
Color=205,214,244
[General]
Blur=false
ColorRandomization=false
Description=Catppuccin Mocha
Opacity=1
EOF
        cat >"$KDIR/Setup.profile" <<EOF
[Appearance]
ColorScheme=Catppuccin-Mocha
Font=JetBrainsMono Nerd Font,12,-1,5,400,0,0,0,0,0,0,0,0,0,0,1

[General]
Command=$SHELL_PREF
Name=Setup
Parent=FALLBACK/
EOF
        if tem kwriteconfig6; then
            kwriteconfig6 --file konsolerc --group 'Desktop Entry' --key DefaultProfile Setup.profile
        fi
        ok 'Konsole com tema Catppuccin Mocha e Nerd Font'
    fi
    # ---------------------------------------------------------------------
    # 5. Prompt bonito: Oh My Posh (o mesmo tema do Windows)
    # ---------------------------------------------------------------------
    titulo 'Oh My Posh (prompt) com o tema Catppuccin Mocha'
    if tem oh-my-posh || rodar_instalador https://ohmyposh.dev/install.sh -d "$HOME/.local/bin"; then
        mkdir -p "$HOME/.config/ohmyposh"
        if curlx -fsSL -o "$HOME/.config/ohmyposh/catppuccin_mocha.omp.json" \
            https://raw.githubusercontent.com/JanDeDobbeleer/oh-my-posh/main/themes/catppuccin_mocha.omp.json; then
            ok 'Oh My Posh + tema Catppuccin Mocha'
        else
            aviso 'Oh My Posh instalado, mas o tema não baixou (usa o padrão)'
        fi
    else
        falha 'Oh My Posh'
    fi
}

linguagens() {
    # ---------------------------------------------------------------------
    # 6. Linguagens: Node.js (fnm), pnpm, Bun, Deno
    # ---------------------------------------------------------------------
    titulo 'Node.js LTS pelo fnm (troca de versão fácil, sem sudo)'
    if [ ! -x "$HOME/.local/share/fnm/fnm" ] && ! tem fnm; then
        rodar_instalador https://fnm.vercel.app/install --install-dir "$HOME/.local/share/fnm" --skip-shell || falha 'fnm'
    fi
    caminhos_do_usuario
    if tem fnm; then
        NODE_LTS="$(fnm ls-remote --lts 2>/dev/null | tail -n1 | awk '{print $1}')"
        if [ -n "$NODE_LTS" ] && fnm install "$NODE_LTS" && fnm default "$NODE_LTS"; then
            caminhos_do_usuario
            ok "Node.js $NODE_LTS (LTS) + npm"
        else
            falha 'Node.js LTS pelo fnm'
        fi
    fi

    if tem npm; then
        if npm install -g pnpm >/dev/null 2>&1; then ok 'pnpm'; else falha 'pnpm (npm install -g pnpm)'; fi
    fi

    if tem bun; then
        ok 'Bun (já instalado)'
    elif rodar_instalador https://bun.sh/install; then
        ok 'Bun'
    else falha 'Bun'; fi

    if tem deno; then
        ok 'Deno (já instalado)'
    elif rodar_instalador https://deno.land/install.sh -y --no-modify-path; then
        ok 'Deno (o yt-dlp usa para o YouTube)'
    else aviso 'Deno não instalou (o /watch do Claude Video precisa dele para o YouTube)'; fi
    caminhos_do_usuario

    # ---------------------------------------------------------------------
    # 7. Claude Code + MarkItDown
    # ---------------------------------------------------------------------
    titulo 'Claude Code (instalador oficial, atualiza sozinho)'
    if [ -x "$HOME/.local/bin/claude" ] || tem claude; then
        ok 'Claude Code (já instalado)'
    elif rodar_instalador https://claude.ai/install.sh; then
        ok 'Claude Code'
    else
        falha 'Claude Code (rode: curl -fsSL https://claude.ai/install.sh | bash)'
    fi
    caminhos_do_usuario

    titulo 'MarkItDown (PDF/Word/Excel/PowerPoint -> Markdown)'
    if tem uv; then
        # Python 3.13 gerenciado pelo uv: algumas dependências ainda não têm versão para o 3.15 do Fedora
        if uv tool install --force --python 3.13 'markitdown[all]' >/dev/null 2>&1; then
            ok 'MarkItDown'
        else aviso 'MarkItDown não instalou (rode depois: uv tool install --python 3.13 "markitdown[all]")'; fi
    fi
}

editor() {
    # ---------------------------------------------------------------------
    # 8. VS Code (repositório oficial da Microsoft) + extensões
    # ---------------------------------------------------------------------
    titulo 'Visual Studio Code'
    instalar_code

    if tem code; then
        EXTENSOES=(
            Catppuccin.catppuccin-vsc Catppuccin.catppuccin-vsc-icons anthropic.claude-code
            esbenp.prettier-vscode dbaeumer.vscode-eslint bradlc.vscode-tailwindcss
            ms-python.python charliermarsh.ruff usernamehw.errorlens eamodio.gitlens
            yzhang.markdown-all-in-one christian-kohler.path-intellisense
        )
        if [ "$PERFIL" = "2" ]; then
            EXTENSOES+=(golang.go rust-lang.rust-analyzer vscjava.vscode-java-pack ms-dotnettools.csdevkit ms-azuretools.vscode-containers)
        fi
        n=0
        ERRO_EXT=""
        for e in "${EXTENSOES[@]}"; do
            if SAIDA="$(code --install-extension "$e" --force 2>&1)"; then n=$((n + 1)); else ERRO_EXT="$e: $SAIDA"; fi
        done
        if [ "$n" -eq "${#EXTENSOES[@]}" ]; then
            ok "Extensões do VS Code ($n)"
        else
            aviso "Extensões do VS Code: $n de ${#EXTENSOES[@]} instaladas. Último erro:"
            printf '%s\n' "$ERRO_EXT" | tail -n 5
        fi

        VSSET="$HOME/.config/Code/User/settings.json"
        if [ ! -f "$VSSET" ]; then
            mkdir -p "$(dirname "$VSSET")"
            TERM_PERFIL="bash"
            sim "$USAR_ZSH" && TERM_PERFIL="zsh"
            cat >"$VSSET" <<EOF
{
  "workbench.colorTheme": "Catppuccin Mocha",
  "workbench.iconTheme": "catppuccin-mocha",
  "editor.fontFamily": "'JetBrainsMono Nerd Font', monospace",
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
  "terminal.integrated.defaultProfile.linux": "$TERM_PERFIL",
  "window.titleBarStyle": "custom",
  "git.autofetch": true,
  "git.confirmSync": false
}
EOF
            ok 'Configurações do VS Code criadas'
        else
            aviso 'O VS Code já tinha configurações; não mexi. Tema: Ctrl+K Ctrl+T > Catppuccin Mocha.'
        fi
    fi
}

configurar_shell() {
    # ---------------------------------------------------------------------
    # 11. Git e shell
    # ---------------------------------------------------------------------
    titulo 'Configurando o Git'
    [ -n "$GIT_NOME" ] && git config --global user.name "$GIT_NOME"
    [ -n "$GIT_EMAIL" ] && git config --global user.email "$GIT_EMAIL"
    git config --global init.defaultBranch main
    git config --global pull.rebase false
    if tem delta; then
        git config --global core.pager delta
        git config --global interactive.diffFilter 'delta --color-only'
        git config --global delta.navigate true
    fi
    ok 'Git (branch padrão: main, diffs coloridos com delta)'

    titulo 'Shell: PATH, prompt, atalhos'
    COMUM='# Programas instalados na pasta do usuário
for d in "$HOME/.local/bin" "$HOME/.bun/bin" "$HOME/.deno/bin" "$HOME/.cargo/bin" "$HOME/.dotnet" "$HOME/go/bin" "$HOME/.local/share/fnm"; do
    case ":$PATH:" in *":$d:"*) ;; *) [ -d "$d" ] && PATH="$d:$PATH" ;; esac
done
export PATH
export BUN_INSTALL="$HOME/.bun"
export EDITOR="code --wait"

# Atalhos
if command -v eza >/dev/null 2>&1; then
    alias ls="eza --icons --group-directories-first"
    alias ll="eza -la --icons --git --group-directories-first"
    alias lt="eza --tree --level=2 --icons"
else
    alias ll="ls -lah"
fi
command -v bat >/dev/null 2>&1 && alias cat="bat --paging=never"
command -v lazygit >/dev/null 2>&1 && alias lg="lazygit"
command -v nvim >/dev/null 2>&1 && alias vim="nvim"'

    bloco_em "$HOME/.bashrc" "$COMUM
command -v fnm >/dev/null 2>&1 && eval \"\$(fnm env --use-on-cd --shell bash)\"
command -v zoxide >/dev/null 2>&1 && eval \"\$(zoxide init bash)\"
command -v fzf >/dev/null 2>&1 && fzf --help | grep -q -- --bash && eval \"\$(fzf --bash)\"
command -v oh-my-posh >/dev/null 2>&1 && eval \"\$(oh-my-posh init bash --config \$HOME/.config/ohmyposh/catppuccin_mocha.omp.json)\""

    bloco_em "$HOME/.zshrc" "$COMUM
# Histórico e autocompletar
HISTFILE=\$HOME/.zsh_history; HISTSIZE=50000; SAVEHIST=50000
setopt SHARE_HISTORY HIST_IGNORE_DUPS AUTO_CD
autoload -Uz compinit && compinit
zstyle ':completion:*' menu select
zstyle ':completion:*' matcher-list 'm:{a-z}={A-Z}'
bindkey -e
command -v fnm >/dev/null 2>&1 && eval \"\$(fnm env --use-on-cd --shell zsh)\"
command -v zoxide >/dev/null 2>&1 && eval \"\$(zoxide init zsh)\"
command -v fzf >/dev/null 2>&1 && fzf --help | grep -q -- --zsh && source <(fzf --zsh)
command -v oh-my-posh >/dev/null 2>&1 && eval \"\$(oh-my-posh init zsh --config \$HOME/.config/ohmyposh/catppuccin_mocha.omp.json)\"
[ -f /usr/share/zsh-autosuggestions/zsh-autosuggestions.zsh ] && source /usr/share/zsh-autosuggestions/zsh-autosuggestions.zsh
[ -f /usr/share/zsh-syntax-highlighting/zsh-syntax-highlighting.zsh ] && source /usr/share/zsh-syntax-highlighting/zsh-syntax-highlighting.zsh"
    ok 'bash e zsh configurados (~/.bashrc e ~/.zshrc)'

    if sim "$USAR_ZSH" && tem zsh; then
        ZSH_PATH="$(command -v zsh)"
        if [ "$(getent passwd "$USER" | cut -d: -f7)" = "$ZSH_PATH" ]; then
            ok 'zsh já é o shell padrão'
        elif sudo usermod -s "$ZSH_PATH" "$USER"; then
            ok 'zsh é o shell padrão (vale ao abrir um terminal novo)'
        else
            falha 'Trocar o shell para zsh (rode: sudo usermod -s $(which zsh) $USER)'
        fi
    fi
}

instalar_skills() {
    [ "$SKILLS" != 0 ] || return 0
    titulo 'Instalando as skills do Claude Code'
    if BS_MODO="$SKILLS" BS_CATEGORIAS="$CATEGORIAS" bash "$AQUI/baixar-skills.sh"; then
        ok 'Skills instaladas'
    else
        falha 'Skills: confira ~/baixar-skills-log.txt'
    fi
}

resumo() {
    # 14. Resumo
    # ---------------------------------------------------------------------
    MIN=$((($(date +%s) - INICIO) / 60))
    titulo "RESUMO ($MIN min)"
    printf '\033[32mDeu certo (%d):\033[0m\n' "${#OK[@]}"
    for x in "${OK[@]}"; do printf '\033[32m  + %s\033[0m\n' "$x"; done
    if [ "${#AVISOS[@]}" -gt 0 ]; then
        printf '\n\033[33mAvisos:\033[0m\n'
        for x in "${AVISOS[@]}"; do printf '\033[33m  ! %s\033[0m\n' "$x"; done
    fi
    if [ "${#FALHAS[@]}" -gt 0 ]; then
        printf '\n\033[31mFalharam (rode o script de novo; se repetir, me mande o log):\033[0m\n'
        for x in "${FALHAS[@]}"; do printf '\033[31m  x %s\033[0m\n' "$x"; done
    fi
    printf '\n\033[96mPRÓXIMOS PASSOS\033[0m\n'
    printf '  1. REINICIE o PC (shell novo, fonte, grupo do docker e atualizações do sistema).\n'
    printf '  2. Abra o Kitty (ou o Konsole) e teste:  node -v   pnpm -v   python --version   claude --version\n'
    printf '  3. Conecte o GitHub:  gh auth login\n'
    printf '  4. Entre no Claude Code:  claude\n'
    sim "$NEOVIM" && printf '  -  Neovim: nvim (Espaço mostra os atalhos; Ctrl+n abre a árvore de arquivos)\n'
    sim "$DESKTOP" && printf '  5. Claude Desktop: menu do KDE > Claude (as skills de ~/.claude/skills valem na aba Code)\n'
    printf '\nLog completo: %s\n' "$LOG"

    [ "${#FALHAS[@]}" -eq 0 ]
}

nvim_compativel() {
    tem nvim && nvim --clean --headless "+lua if vim.fn.has('nvim-0.11.2') == 0 then vim.cmd('cquit') end" +qa
}

copiar_neovim() (
    local conf="${XDG_CONFIG_HOME:-$HOME/.config}/nvim" novo backup dir
    local meus=lua/plugins/meus.lua
    [ -f "$AQUI/nvim/init.lua" ] || exit 1
    mkdir -p "$(dirname "$conf")" || exit 1
    novo="$(mktemp -d "$conf.tmp-XXXXXX")" || exit 1
    trap 'rm -rf "$novo"' EXIT
    cp -a "$AQUI/nvim/." "$novo/" || exit 1
    touch "$novo/.setup-dev" || exit 1
    if [ -e "$conf" ] || [ -L "$conf" ]; then
        backup=".bak-$(date +%Y%m%d-%H%M%S)-$BASHPID"
        if [ -f "$conf/.setup-dev" ]; then
            if [ -f "$conf/$meus" ]; then cp -L "$conf/$meus" "$novo/$meus" || exit 1; fi
        else
            for dir in "${XDG_DATA_HOME:-$HOME/.local/share}/nvim" "${XDG_STATE_HOME:-$HOME/.local/state}/nvim" "${XDG_CACHE_HOME:-$HOME/.cache}/nvim"; do
                if [ -e "$dir" ]; then mv -T "$dir" "$dir$backup" || exit 1; fi
            done
        fi
        mv -T "$conf" "$conf$backup" || exit 1
        info "Backup: $conf$backup"
    fi
    if ! mv -T "$novo" "$conf"; then
        if [ -n "${backup:-}" ]; then mv -T "$conf$backup" "$conf" || exit 1; fi
        exit 1
    fi
)

configurar_neovim() {
    local log="$HOME/setup-neovim-log.txt"
    titulo 'Neovim + LazyVim'
    nvim_compativel || {
        aviso 'É necessário Neovim 0.11.2 ou superior'; return 1
    }
    tem tree-sitter || npm install -g tree-sitter-cli || return 1
    copiar_neovim || return 1
    info "Sincronizando plugins. Log: $log"
    timeout 2200 nvim --headless '+Lazy! sync' '+Lazy! load mason.nvim' '+lua dofile(vim.fn.stdpath("config") .. "/verificar.lua")' +qa >"$log" 2>&1
}

setup_linux() {
    SETUP="setup-$1"
    LOG="$HOME/$SETUP-log.txt"
    if [ "$(id -u)" -eq 0 ]; then
        echo "Rode sem sudo: bash $SETUP.sh"; exit 1
    fi
    perguntas
    exec > >(tee -a "$LOG") 2>&1
    printf '\n===== setup-%s.sh em %s =====\n' "$1" "$(date '+%Y-%m-%d %H:%M')"

    titulo 'Senha do sudo (pedida uma vez só)'
    if ! sudo -v; then
        echo 'Sem sudo não dá para instalar os pacotes.'; exit 1
    fi
    (while true; do
        sudo -n true
        sleep 50
        kill -0 "$$" 2>/dev/null || exit
    done) 2>/dev/null &
    SUDO_PID=$!
    trap 'kill "$SUDO_PID" 2>/dev/null; if [ -n "${REPO_TMP:-}" ]; then rm -rf "$REPO_TMP"; fi' EXIT

    mkdir -p "$HOME/.local/bin"
    caminhos_do_usuario

    instalar_base
    terminal
    linguagens
    editor
    if [ "$PERFIL" = 2 ]; then instalar_extras; fi
    if [ "$SKILLS" != 0 ] && ! tem google-chrome && ! tem google-chrome-stable; then instalar_chrome; fi
    configurar_shell
    if sim "$NEOVIM"; then
        dependencias_neovim || falha "Dependências do Neovim"
        if configurar_neovim; then
            ok 'Neovim com LazyVim e Catppuccin'
        else falha 'Neovim (veja ~/setup-neovim-log.txt)'; fi
    fi
    instalar_desktop
    instalar_skills
    resumo
}
