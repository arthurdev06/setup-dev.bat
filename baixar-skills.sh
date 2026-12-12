#!/usr/bin/env bash
# =====================================================================
#  BAIXAR CLAUDE SKILLS — versão Linux (Fedora, Ubuntu e outros)
#
#  Usa o MESMO catálogo do baixar-skills.bat: este arquivo só prepara o
#  PowerShell 7 (pwsh) e roda o bloco PowerShell que está dentro do .bat.
#  Assim, toda skill nova que entrar no .bat já vale no Linux também.
#
#  Uso:  bash baixar-skills.sh
#  Sem menu:  BS_MODO=2 bash baixar-skills.sh
#    1 tudo | 2 recomendado | 3 categorias (BS_CATEGORIAS=1,4) |
#    4 diagnóstico | 5 checar catálogo | 6 remover
# =====================================================================
set -u

REPO_RAW="https://raw.githubusercontent.com/arthurdev06/setup-dev.bat/main"
AQUI="$(cd "$(dirname "${BASH_SOURCE[0]:-$0}")" 2>/dev/null && pwd || pwd)"

ciano() { printf '\033[36m%s\033[0m\n' "$*"; }
erro()  { printf '\033[31m   x %s\033[0m\n' "$*" >&2; }
# curl que desiste de conexão parada (mais de 60 s abaixo de 1 KB/s), sem limitar downloads lentos
curlx() { curl --connect-timeout 20 --speed-limit 1000 --speed-time 60 "$@"; }

# ---------------------------------------------------------------------
# PATH: programas que o setup-fedora.sh instala na pasta do usuário
# ---------------------------------------------------------------------
for d in "$HOME/.local/bin" "$HOME/.bun/bin" "$HOME/.deno/bin" "$HOME/.cargo/bin" "$HOME/go/bin"; do
    case ":$PATH:" in *":$d:"*) ;; *) [ -d "$d" ] && PATH="$d:$PATH" ;; esac
done
# Node.js pelo fnm (é assim que o setup-fedora.sh instala)
if [ -x "$HOME/.local/share/fnm/fnm" ]; then
    PATH="$HOME/.local/share/fnm:$PATH"
fi
if command -v fnm >/dev/null 2>&1; then
    eval "$(fnm env --shell bash 2>/dev/null)" || true
fi
export PATH
# O uv do Fedora não baixa versões do Python sozinho; algumas ferramentas do catálogo pedem a 3.12
export UV_PYTHON_DOWNLOADS="${UV_PYTHON_DOWNLOADS:-automatic}"

# ---------------------------------------------------------------------
# PowerShell 7: se não tiver, instala a versão portátil na pasta do usuário
# (sem sudo e sem mexer no sistema: ~/.local/share/powershell)
# ---------------------------------------------------------------------
instalar_pwsh() {
    local arq ver url destino tmp
    case "$(uname -m)" in
        x86_64)  arq=x64 ;;
        aarch64|arm64) arq=arm64 ;;
        *) erro "Arquitetura $(uname -m) sem PowerShell portátil."; return 1 ;;
    esac
    ciano "Instalando o PowerShell 7 (portátil, só para o seu usuário)..."
    # A página "latest" redireciona para .../tag/vX.Y.Z: dali sai a versão
    ver="$(curlx -fsSLI -o /dev/null -w '%{url_effective}' https://github.com/PowerShell/PowerShell/releases/latest | sed 's#.*/tag/v##')"
    if [ -z "$ver" ] || ! printf '%s' "$ver" | grep -Eq '^[0-9]+\.[0-9]+\.[0-9]+$'; then
        erro "Não consegui descobrir a versão mais nova do PowerShell."; return 1
    fi
    url="https://github.com/PowerShell/PowerShell/releases/download/v$ver/powershell-$ver-linux-$arq.tar.gz"
    destino="$HOME/.local/share/powershell/$ver"
    tmp="$(mktemp -d)"
    if ! curlx -fsSL "$url" -o "$tmp/pwsh.tar.gz"; then
        erro "Falhou o download de $url"; rm -rf "$tmp"; return 1
    fi
    mkdir -p "$destino" "$HOME/.local/bin"
    tar -xzf "$tmp/pwsh.tar.gz" -C "$destino" && chmod +x "$destino/pwsh"
    ln -sf "$destino/pwsh" "$HOME/.local/bin/pwsh"
    rm -rf "$tmp"
    # ~/.local/bin pode não existir quando o PATH foi montado lá em cima
    case ":$PATH:" in *":$HOME/.local/bin:"*) ;; *) PATH="$HOME/.local/bin:$PATH"; export PATH ;; esac
    command -v pwsh >/dev/null 2>&1
}

if ! command -v pwsh >/dev/null 2>&1; then
    if ! command -v curl >/dev/null 2>&1; then erro "Falta o curl (sudo dnf install curl)."; exit 1; fi
    instalar_pwsh || { erro "Sem PowerShell 7 não dá para rodar o catálogo. No Fedora: rode o setup-fedora.sh."; exit 1; }
fi

# ---------------------------------------------------------------------
# O catálogo: o baixar-skills.bat ao lado deste arquivo ou, se não tiver,
# a versão mais nova do GitHub
# ---------------------------------------------------------------------
BAT="$AQUI/baixar-skills.bat"
APAGAR_BAT=""
if [ ! -f "$BAT" ]; then
    BAT="$(mktemp --suffix=.bat)"
    APAGAR_BAT="$BAT"
    if ! curlx -fsSL "$REPO_RAW/baixar-skills.bat" -o "$BAT"; then
        erro "Não consegui baixar o catálogo de $REPO_RAW/baixar-skills.bat"
        rm -f "$BAT"; exit 1
    fi
fi
if ! grep -q '##PS-INICIO' "$BAT"; then
    erro "$BAT não tem o bloco PowerShell (##PS-INICIO)."; exit 1
fi

export BS_ARQUIVO="$BAT"
# O menu lê do teclado mesmo quando este arquivo veio por "curl ... | bash"
if [ -z "${BS_MODO:-}" ] && { : </dev/tty; } 2>/dev/null; then
    exec </dev/tty
fi

pwsh -NoProfile -NoLogo -Command '$t=[IO.File]::ReadAllText($env:BS_ARQUIVO,[Text.Encoding]::UTF8); $m="#"+"#PS-INICIO"; $i=$t.LastIndexOf($m); Invoke-Expression $t.Substring($i)'
rc=$?

[ -n "$APAGAR_BAT" ] && rm -f "$APAGAR_BAT"
exit "$rc"
