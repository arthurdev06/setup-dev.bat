#!/usr/bin/env bash
# =====================================================================
#  SETUP DE PROGRAMAÇÃO PARA FEDORA (feito para o Fedora 45 KDE Plasma)
#  O irmão do setup-dev.bat: terminal bonito (Kitty), Git, VS Code, Node.js,
#  Python, ferramentas de terminal, Claude Code, Claude Desktop e, no
#  fim, o instalador de skills (baixar-skills.sh).
#
#  Rode como o SEU usuário (não como root). Ele pede a senha do sudo
#  uma vez. Pode rodar de novo: o que já existe é pulado ou atualizado.
#
#    bash setup-fedora.sh
#
#  Sem perguntas (para testes): defina antes as variáveis
#    SF_PERFIL=1|2  SF_GIT_NOME  SF_GIT_EMAIL  SF_ZSH=s|n
#    SF_DESKTOP=s|n  SF_COWORK=s|n  SF_NEOVIM=s|n  SF_SKILLS=0..3  SF_CATEGORIAS=1,5
#    SF_SEM_UPGRADE=1 (pula o dnf upgrade)
# =====================================================================
if ! grep -qi '^ID=fedora' /etc/os-release 2>/dev/null; then
    printf '\033[31mEste script é para o Fedora. No Windows, use o setup-dev.bat.\033[0m\n'
    exit 1
fi
. /etc/os-release
FEDORA_VER="${VERSION_ID:-?}"

set -u
REPO_TMP=""
AQUI="$(cd "$(dirname "${BASH_SOURCE[0]:-$0}")" && pwd)" || exit 1
if [ ! -f "$AQUI/lib/linux.sh" ]; then
    # Arquivo avulso: obtenha também a biblioteca e a configuração do editor.
    REPO_TMP="$(mktemp -d)" || exit 1
    trap 'rm -rf "$REPO_TMP"' EXIT
    curl -fsSL https://codeload.github.com/arthurdev06/setup-dev.bat/tar.gz/main -o "$REPO_TMP/repo.tgz" &&
        tar -xzf "$REPO_TMP/repo.tgz" --strip-components=1 -C "$REPO_TMP" || exit 1
    AQUI="$REPO_TMP"
fi
# shellcheck source=lib/linux.sh
source "$AQUI/lib/linux.sh" || exit 1
# Instala pacotes do Fedora; os que não existirem na versão são pulados
dnf_instalar() {
    local nome="$1"; shift
    if ! sudo dnf install -y --skip-unavailable "$@"; then
        falha "$nome (dnf install $*)"; return 1
    fi
    # --skip-unavailable não reclama de pacote inexistente: confere um por um
    local p faltando=()
    for p in "$@"; do rpm -q --whatprovides "$p" >/dev/null 2>&1 || faltando+=("$p"); done
    if [ "${#faltando[@]}" -eq 0 ]; then
        ok "$nome"
    else aviso "$nome — sem pacote no Fedora $FEDORA_VER: ${faltando[*]}"; fi
}

perguntar_desktop() {
    printf '\nClaude Desktop: a Anthropic só publica o app para Ubuntu/Debian. No Fedora, o\n'
    printf 'claude-desktop-rpm (comunidade) instala esse mesmo app oficial, conferindo assinatura e checksum.\n'
    DESKTOP="$(perguntar SF_DESKTOP 'Instalar o Claude Desktop? s/n' s)"
    COWORK=n
    if sim "$DESKTOP"; then
        COWORK="$(perguntar SF_COWORK 'Preparar também o Cowork (máquina virtual, ~12 GB, precisa de virtualização ligada)? s/n' n)"
    fi
}

instalar_base() {
    # 2. Base do sistema: dnf mais rápido, atualização, RPM Fusion
    # ---------------------------------------------------------------------
    titulo 'Preparando o dnf (downloads em paralelo) e os plugins dele'
    sudo dnf install -y dnf5-plugins >/dev/null 2>&1 || true
    if sudo dnf config-manager setopt max_parallel_downloads=10 >/dev/null 2>&1; then
        ok 'dnf com 10 downloads em paralelo'
    else
        aviso 'Não consegui ajustar os downloads paralelos do dnf (segue normal)'
    fi

    if [ -z "${SF_SEM_UPGRADE:-}" ]; then
        titulo 'Atualizando o sistema (dnf upgrade) — pode demorar na primeira vez'
        if sudo dnf upgrade -y --refresh; then ok 'Sistema atualizado'; else aviso 'O dnf upgrade teve problemas (o resto continua)'; fi
    fi

    titulo 'RPM Fusion (FFmpeg completo e codecs)'
    RF_FALTAM=()
    rpm -q rpmfusion-free-release >/dev/null 2>&1 || RF_FALTAM+=(free)
    rpm -q rpmfusion-nonfree-release >/dev/null 2>&1 || RF_FALTAM+=(nonfree)
    if [ "${#RF_FALTAM[@]}" -eq 0 ]; then
        ok 'RPM Fusion (já ativo)'
    else
        # O Fedora 45 recusa pacote com assinatura desconhecida: o jeito certo é baixar o
        # pacote de release (que traz a chave do RPM Fusion) e instalar pelo dnf como arquivo local
        TMPRF="$(mktemp -d)"
        RF_OK=1
        for r in "${RF_FALTAM[@]}"; do
            curlx -fsSL -o "$TMPRF/$r.rpm" "https://mirrors.rpmfusion.org/$r/fedora/rpmfusion-$r-release-$FEDORA_VER.noarch.rpm" || RF_OK=0
        done
        if [ "$RF_OK" = 1 ] && sudo dnf install -y "$TMPRF"/*.rpm; then
            ok "RPM Fusion ativado (${RF_FALTAM[*]})"
        else
            falha 'RPM Fusion (o FFmpeg fica na versão limitada do Fedora)'
        fi
        rm -rf "$TMPRF"
    fi
    if rpm -q rpmfusion-free-release >/dev/null 2>&1; then
        if rpm -q ffmpeg-free >/dev/null 2>&1; then
            sudo dnf swap -y ffmpeg-free ffmpeg --allowerasing && ok 'FFmpeg completo (RPM Fusion)' || aviso 'Troca do ffmpeg-free pelo ffmpeg completo falhou'
        else
            dnf_instalar 'FFmpeg completo (RPM Fusion)' ffmpeg
        fi
    else
        dnf_instalar 'FFmpeg (versão do Fedora)' ffmpeg-free
    fi

    # ---------------------------------------------------------------------
    # 3. Pacotes base
    # ---------------------------------------------------------------------
    titulo 'Ferramentas de compilação (gcc, make...)'
    if sudo dnf group install -y development-tools; then ok 'Grupo development-tools'; else falha 'Grupo development-tools'; fi
    dnf_instalar 'C/C++ extras (g++, cmake)' gcc-c++ cmake

    titulo 'Base: Git, GitHub CLI, utilitários'
    dnf_instalar 'Git + GitHub CLI + utilitários' \
        git gh curl wget unzip zip tar xz 7zip p7zip gnupg2 binutils \
        fontconfig libicu openssl ca-certificates
    # O Fedora 45 usa o OpenSSL 4; o verificador de assinatura das extensões do VS Code
    # (feito em .NET) ainda procura o OpenSSL 3 e, sem ele, nenhuma extensão instala
    dnf_instalar 'Compatibilidade com OpenSSL 3 (extensões do VS Code)' openssl3-libs

    titulo 'Ferramentas de terminal'
    dnf_instalar 'ripgrep, fd, fzf, zoxide, bat, jq, lazygit, delta, btop, fastfetch' \
        ripgrep fd-find fzf zoxide bat jq lazygit git-delta btop fastfetch tldr
    dnf_instalar 'zsh + sugestões + cores' zsh zsh-autosuggestions zsh-syntax-highlighting

    titulo 'Python (o do Fedora) + uv + yt-dlp'
    dnf_instalar 'Python 3, pip, uv e yt-dlp' python3 python3-pip python3-devel python-unversioned-command uv yt-dlp
    # O uv do Fedora vem com python-downloads = manual: não baixa outra versão do Python
    # sozinho. Algumas ferramentas pedem 3.12/3.13, então libera para o seu usuário.
    export UV_PYTHON_DOWNLOADS=automatic
    UVCONF="$HOME/.config/uv/uv.toml"
    if [ ! -f "$UVCONF" ]; then
        mkdir -p "$(dirname "$UVCONF")"
        printf '# Criado pelo setup-fedora.sh: deixa o uv baixar a versão do Python que cada ferramenta pede\npython-downloads = "automatic"\n' >"$UVCONF"
        ok 'uv pode baixar versões do Python (~/.config/uv/uv.toml)'
    elif ! grep -q '^python-downloads' "$UVCONF"; then
        aviso "Adicione python-downloads = \"automatic\" no topo de $UVCONF (o uv do Fedora não baixa Python sozinho)"
    fi

    dnf_instalar 'Kitty' kitty
}

instalar_code() {
    if ! rpm -q code >/dev/null 2>&1; then
        sudo rpm --import https://packages.microsoft.com/keys/microsoft.asc
        sudo tee /etc/yum.repos.d/vscode.repo >/dev/null <<'EOF'
[code]
name=Visual Studio Code
baseurl=https://packages.microsoft.com/yumrepos/vscode
enabled=1
autorefresh=1
type=rpm-md
gpgcheck=1
gpgkey=https://packages.microsoft.com/keys/microsoft.asc
EOF
    fi
    dnf_instalar 'Visual Studio Code' code
}

instalar_extras() {
    titulo 'Extras: Go, Java 25, .NET 10'
    dnf_instalar 'Go' golang
    dnf_instalar 'Java 25 (OpenJDK)' java-25-openjdk-devel
    dnf_instalar '.NET 10 SDK' dotnet-sdk-10.0

    titulo 'Rust (rustup)'
    if [ -x "$HOME/.cargo/bin/rustup" ]; then
        "$HOME/.cargo/bin/rustup" update stable >/dev/null 2>&1
        ok 'Rust (já instalado, atualizado)'
    else
        dnf_instalar 'rustup' rustup
        if tem rustup-init && rustup-init -y --no-modify-path >/dev/null; then ok 'Rust estável'; else falha 'Rust (rustup-init -y)'; fi
    fi

    titulo 'Docker (repositório oficial; se não tiver para o Fedora '"$FEDORA_VER"', usa o do Fedora)'
    if rpm -q docker-ce >/dev/null 2>&1 || rpm -q moby-engine >/dev/null 2>&1; then
        ok 'Docker (já instalado)'
    elif sudo dnf config-manager addrepo --overwrite --from-repofile=https://download.docker.com/linux/fedora/docker-ce.repo &&
        sudo dnf install -y docker-ce docker-ce-cli containerd.io docker-buildx-plugin docker-compose-plugin; then
        ok 'Docker CE (oficial)'
    else
        sudo rm -f /etc/yum.repos.d/docker-ce.repo
        dnf_instalar 'Docker (moby-engine do Fedora)' moby-engine docker-compose
    fi
    if tem docker; then
        if sudo systemctl enable --now docker >/dev/null 2>&1; then
            ok 'Serviço do Docker ligado (sobe junto com o PC)'
        else aviso 'O serviço do Docker não subiu agora (tente depois de reiniciar: sudo systemctl enable --now docker)'; fi
        sudo usermod -aG docker "$USER" && ok 'Seu usuário pode usar o docker sem sudo (vale depois de reiniciar)'
    fi
}

instalar_chrome() {
    sudo dnf install -y fedora-workstation-repositories >/dev/null 2>&1 || true
    sudo dnf config-manager setopt google-chrome.enabled=1 >/dev/null 2>&1 || true
    dnf_instalar 'Google Chrome' google-chrome-stable
}

dependencias_neovim() {
    dnf_instalar 'Neovim e Tree-sitter' neovim tree-sitter-cli wl-clipboard
    tem npm || dnf_instalar 'Node.js' nodejs npm
}

instalar_desktop() {
    if sim "$DESKTOP"; then
        titulo 'Claude Desktop (app oficial da Anthropic, instalado pelo claude-desktop-rpm)'
        if [ -x "$HOME/.local/bin/claude-desktop-rpm" ]; then
            if "$HOME/.local/bin/claude-desktop-rpm" update; then ok 'Claude Desktop (já instalado, atualizado)'; else aviso 'Claude Desktop: a atualização falhou'; fi
        else
            TMPD="$(mktemp -d)"
            if (cd "$TMPD" &&
                curlx -fsSLO https://github.com/ajithakdev/claude-desktop-rpm/releases/latest/download/claude-desktop-rpm.sh &&
                curlx -fsSLO https://github.com/ajithakdev/claude-desktop-rpm/releases/latest/download/SHA256SUMS &&
                sha256sum -c --ignore-missing SHA256SUMS &&
                chmod +x claude-desktop-rpm.sh && ./claude-desktop-rpm.sh install); then
                ok 'Claude Desktop (abre pelo menu do KDE: Claude)'
            else
                falha 'Claude Desktop (veja https://github.com/ajithakdev/claude-desktop-rpm)'
            fi
            rm -rf "$TMPD"
        fi
        if sim "$COWORK" && [ -x "$HOME/.local/bin/claude-desktop-rpm" ]; then
            if "$HOME/.local/bin/claude-desktop-rpm" cowork; then ok 'Cowork preparado (saia e entre de novo na sessão)'; else aviso 'Cowork: o preparo falhou (rode: claude-desktop-rpm cowork)'; fi
        fi
    fi
}
titulo "Setup de programação — Fedora $FEDORA_VER"
if [ "$FEDORA_VER" != "45" ]; then
    aviso "Feito e testado para o Fedora 45; no $FEDORA_VER deve funcionar, mas pode faltar algum pacote."
fi

setup_linux fedora
