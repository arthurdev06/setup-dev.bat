#!/usr/bin/env bash
# =====================================================================
#  NEOVIM PRONTO — LazyVim + Catppuccin Mocha + árvore de arquivos
#  Feito para o Fedora 45 (o setup-fedora.sh chama este arquivo).
#
#    ./setup-neovim.sh
#
#  - Instala o Neovim e o que ele usa (tree-sitter, ripgrep, fd, lazygit...)
#  - Guarda a sua configuração antiga em ~/.config/nvim.bak-<data>
#  - Copia a configuração da pasta nvim/ deste repositório
#  - Baixa os plugins (na primeira vez demora uns minutos)
#  Pode rodar de novo para atualizar: o lua/plugins/meus.lua nunca é sobrescrito.
# =====================================================================
set -u

REPO="arthurdev06/setup-dev.bat"
AQUI="$(cd "$(dirname "${BASH_SOURCE[0]:-$0}")" 2>/dev/null && pwd || pwd)"
CONF="$HOME/.config/nvim"
LOG="$HOME/setup-neovim-log.txt"
MARCA="$CONF/.setup-dev"
QUANDO="$(date +%Y%m%d-%H%M%S)"
FALHAS=0

titulo() { printf '\n\033[36m==== %s ====\033[0m\n' "$*"; }
ok()     { printf '\033[32m   + %s\033[0m\n' "$*"; }
aviso()  { printf '\033[33m   ! %s\033[0m\n' "$*"; }
falha()  { printf '\033[31m   x %s\033[0m\n' "$*"; FALHAS=$((FALHAS + 1)); }
tem()    { command -v "$1" >/dev/null 2>&1; }
curlx()  { curl --connect-timeout 20 --speed-limit 1000 --speed-time 60 "$@"; }

if [ "$(id -u)" -eq 0 ]; then
    echo 'Rode como o seu usuário, sem sudo: ./setup-neovim.sh'; exit 1
fi

# Programas da pasta do usuário (Node pelo fnm, tree-sitter pelo npm...)
for d in "$HOME/.local/bin" "$HOME/.local/share/fnm" "$HOME/.local/share/fnm/aliases/default/bin" "$HOME/.cargo/bin" "$HOME/go/bin"; do
    case ":$PATH:" in *":$d:"*) ;; *) PATH="$d:$PATH" ;; esac
done
export PATH
tem fnm && eval "$(fnm env --shell bash 2>/dev/null)"

# ---------------------------------------------------------------------
# 1. Neovim e dependências
# ---------------------------------------------------------------------
titulo 'Neovim e o que ele usa'
if tem dnf; then
    PACOTES=(neovim tree-sitter-cli gcc make git curl unzip tar ripgrep fd-find fzf lazygit wl-clipboard python3 python3-pip)
    sudo dnf install -y --skip-unavailable "${PACOTES[@]}" || falha 'dnf install'
    faltando=()
    for p in "${PACOTES[@]}"; do rpm -q --whatprovides "$p" >/dev/null 2>&1 || faltando+=("$p"); done
    if [ "${#faltando[@]}" -eq 0 ]; then ok 'Neovim, tree-sitter, ripgrep, fd, fzf, lazygit, área de transferência'
    else aviso "Sem pacote nesta versão do Fedora: ${faltando[*]}"; fi
    # Servidores de linguagem de JS/TS, Tailwind, Prettier e ESLint precisam do Node
    if ! tem npm; then
        aviso 'Node.js não encontrado (o setup-fedora.sh instala pelo fnm); usando o do Fedora'
        sudo dnf install -y nodejs npm >/dev/null && ok 'Node.js do Fedora'
    fi
else
    aviso 'Sem dnf: instale você mesmo o neovim (0.11.2+), tree-sitter-cli, gcc, ripgrep, fd, fzf, lazygit e o Node.js'
fi

# O nvim-treesitter compila as linguagens com o tree-sitter-cli
if ! tem tree-sitter && tem npm; then
    if npm install -g tree-sitter-cli >/dev/null 2>&1; then ok 'tree-sitter-cli (pelo npm)'; else falha 'tree-sitter-cli (rode: npm install -g tree-sitter-cli)'; fi
fi

if ! tem nvim; then
    falha 'Neovim não instalou. Sem ele não dá para seguir.'; exit 1
fi
VER="$(nvim --version | head -n1 | sed 's/^NVIM v//; s/-.*//')"
if [ "$(printf '%s\n0.11.2\n' "$VER" | sort -V | head -n1)" != "0.11.2" ]; then
    falha "Neovim $VER é antigo: o LazyVim pede 0.11.2 ou mais novo."; exit 1
fi
ok "Neovim $VER"

# Ícones da árvore de arquivos e da barra de status
if ! fc-list 2>/dev/null | grep -qi 'JetBrainsMono Nerd'; then
    FONTDIR="$HOME/.local/share/fonts/JetBrainsMonoNerd"
    mkdir -p "$FONTDIR"
    if curlx -fsSL https://github.com/ryanoasis/nerd-fonts/releases/latest/download/JetBrainsMono.tar.xz | tar -xJ -C "$FONTDIR"; then
        fc-cache -f >/dev/null 2>&1; ok 'JetBrainsMono Nerd Font (para os ícones)'
    else
        aviso 'Fonte Nerd Font não baixou: os ícones podem aparecer como quadradinhos'
    fi
fi

# ---------------------------------------------------------------------
# 2. A configuração (pasta nvim/ do repositório)
# ---------------------------------------------------------------------
titulo 'Configuração (LazyVim + Catppuccin Mocha + Neo-tree)'
ORIGEM="$AQUI/nvim"
TMP="$(mktemp -d)"
trap 'rm -rf "$TMP"' EXIT
if [ ! -f "$ORIGEM/init.lua" ]; then
    # Rodando sem o repositório ao lado: pega a versão mais nova do GitHub
    if curlx -fsSL "https://codeload.github.com/$REPO/tar.gz/main" | tar -xz -C "$TMP"; then
        ORIGEM="$(find "$TMP" -maxdepth 2 -type d -name nvim | head -n1)"
    fi
    if [ -z "$ORIGEM" ] || [ ! -f "$ORIGEM/init.lua" ]; then
        falha "Não achei a configuração (pasta nvim/ do $REPO)"; exit 1
    fi
fi

if [ -d "$CONF" ] && [ -f "$MARCA" ]; then
    # Já é a deste setup: guarda uma cópia e atualiza por cima
    cp -a "$CONF" "$CONF.bak-$QUANDO"
    ok "Cópia da configuração atual em ~/.config/nvim.bak-$QUANDO"
elif [ -e "$CONF" ]; then
    # Configuração de outro lugar: tira do caminho junto com os plugins dela
    mv "$CONF" "$CONF.bak-$QUANDO"
    for d in "$HOME/.local/share/nvim" "$HOME/.local/state/nvim" "$HOME/.cache/nvim"; do
        [ -e "$d" ] && mv "$d" "$d.bak-$QUANDO"
    done
    ok "Sua configuração antiga foi para ~/.config/nvim.bak-$QUANDO (plugins e cache também, com o mesmo final)"
fi

mkdir -p "$CONF"
MEUS="$CONF/lua/plugins/meus.lua"
[ -f "$MEUS" ] && cp -a "$MEUS" "$TMP/meus.lua"
cp -a "$ORIGEM/." "$CONF/"
[ -f "$TMP/meus.lua" ] && cp -a "$TMP/meus.lua" "$MEUS"
printf 'Configuração instalada pelo setup-neovim.sh (%s) em %s.\nO lua/plugins/meus.lua é seu: o script nunca sobrescreve.\n' "$REPO" "$QUANDO" > "$MARCA"
ok 'Configuração copiada para ~/.config/nvim'

# ---------------------------------------------------------------------
# 3. Plugins
# ---------------------------------------------------------------------
titulo 'Baixando os plugins (na primeira vez demora uns minutos)'
echo "   O andamento completo fica em $LOG"
: > "$LOG"
if timeout 1200 nvim --headless "+Lazy! sync" +qa >>"$LOG" 2>&1; then
    LAZY="$HOME/.local/share/nvim/lazy"
    for p in LazyVim catppuccin neo-tree.nvim claudecode.nvim; do
        [ -d "$LAZY/$p" ] || falha "plugin $p não baixou"
    done
    TEMA="$(nvim --headless "+lua io.write('TEMA=' .. (vim.g.colors_name or 'nenhum'))" +qa 2>&1 | grep -o 'TEMA=[A-Za-z_-]*' | tail -n1)"
    case "$TEMA" in
        TEMA=catppuccin*) ok "Plugins instalados; tema: Catppuccin Mocha" ;;
        *) falha "O tema não carregou (${TEMA:-sem resposta}). Abra o nvim e rode :Lazy para ver o erro." ;;
    esac
else
    falha "Os plugins não baixaram (veja $LOG). Abra o nvim: ele tenta de novo sozinho."
fi

# Formatadores e linters (Prettier, markdownlint...) que o Mason baixa: espera terminar
ESPERA="$TMP/esperar-mason.lua"
cat > "$ESPERA" <<'LUA'
local ok, reg = pcall(require, "mason-registry")
if not ok then return end
vim.wait(8000)
vim.wait(900000, function()
  local okp, pacotes = pcall(reg.get_all_packages)
  if not okp then return true end
  for _, p in ipairs(pacotes) do
    if p:is_installing() then return false end
  end
  return true
end, 2000)
LUA
echo '   Instalando formatadores e linters pelo Mason...'
if timeout 1000 nvim --headless "+Lazy! load mason.nvim" "+luafile $ESPERA" +qa >>"$LOG" 2>&1; then
    ok 'Mason pronto (os servidores de cada linguagem chegam quando você abrir o arquivo)'
else
    aviso 'O Mason não terminou agora; ele continua sozinho quando você abrir o nvim'
fi

# ---------------------------------------------------------------------
titulo 'ATALHOS (Espaço é a tecla líder: aperte e espere para ver o menu)'
cat <<'EOF'
   Ctrl+n  ou  Espaço e    árvore de arquivos na lateral (abre/fecha)
   Ctrl+p  ou  Espaço Espaço   achar arquivo pelo nome
   Espaço /                procurar texto no projeto
   Espaço a c              Claude Code ao lado (Espaço a s manda a seleção)
   Espaço g g              lazygit (Git visual)
   Ctrl+s                  salvar
   Shift+h / Shift+l       aba anterior / próxima
   g d / K                 ir para a definição / ver documentação
   Espaço c a              ações de código (corrigir, importar...)
   :q                      sair

   Na árvore: a cria arquivo (termine com / para pasta), d apaga, r renomeia,
   Enter abre, H mostra/esconde ocultos, ? mostra todos os atalhos.
   Na primeira vez que abrir um tipo de arquivo, o Mason instala o servidor dele.
EOF
if [ "$FALHAS" -gt 0 ]; then printf '\n\033[31m%d problema(s) acima.\033[0m\n' "$FALHAS"; exit 1; fi
printf '\n\033[32mPronto: rode nvim\033[0m\n'
