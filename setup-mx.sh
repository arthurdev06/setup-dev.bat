#!/usr/bin/env bash
# MX Linux (Debian). Mesmas opções SF_* do Fedora, exceto Desktop e Cowork.
. /etc/os-release
case "${ID:-}" in
mx | mxlinux) ;;
*) [ -f /etc/mx-version ] || {
    echo 'Este script é para MX Linux.'; exit 1
} ;;
esac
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

perguntar_desktop() { :; }
instalar_desktop() { :; }

apt_instalar() {
    local nome="$1"
    shift
    if sudo env DEBIAN_FRONTEND=noninteractive apt-get install -y "$@"; then
        ok "$nome"
    else
        falha "$nome (apt-get install $*)"
        return 1
    fi
}

instalar_base() {
    sudo apt-get update || {
        falha 'Índice do APT'; exit 1
    }
    if [ "${SF_SEM_UPGRADE:-0}" != 1 ]; then
        sudo env DEBIAN_FRONTEND=noninteractive apt-get upgrade -y || aviso 'Atualização incompleta'
    fi
    apt_instalar 'Base de desenvolvimento' build-essential cmake git gh curl wget unzip zip tar xz-utils ca-certificates gnupg fontconfig ffmpeg python3 python3-dev python3-pip python3-venv python-is-python3
    apt_instalar 'Terminal' kitty zsh zsh-autosuggestions zsh-syntax-highlighting ripgrep fd-find fzf zoxide bat jq btop yt-dlp
    local cmd
    for cmd in fd bat; do
        tem "$cmd" && continue
        case "$cmd" in
        fd) ln -s /usr/bin/fdfind "$HOME/.local/bin/fd" ;;
        bat) ln -s /usr/bin/batcat "$HOME/.local/bin/bat" ;;
        esac
    done
    if ! tem uv; then rodar_instalador https://astral.sh/uv/install.sh || falha 'uv'; fi
    for cmd in lazygit git-delta fastfetch; do
        if apt-cache show "$cmd" >/dev/null 2>&1; then
            apt_instalar "$cmd" "$cmd"
        else aviso "$cmd indisponível neste repositório APT"; fi
    done
}

instalar_deb() (
    local tmp
    tmp="$(mktemp -d)" || exit 1
    trap 'rm -rf "$tmp"' EXIT
    curlx -fsSL "$1" -o "$tmp/pacote.deb" &&
        sudo env DEBIAN_FRONTEND=noninteractive apt-get install -y "$tmp/pacote.deb"
)

instalar_code() {
    local arch
    arch="$(dpkg --print-architecture)"
    if tem code || instalar_deb "https://update.code.visualstudio.com/latest/linux-deb-$arch/stable"; then
        ok 'VS Code'
    else falha 'VS Code'; fi
}

instalar_chrome() {
    if [ "$ARCH" != x86_64 ]; then
        aviso 'Chrome requer amd64'; return
    fi
    if instalar_deb https://dl.google.com/linux/direct/google-chrome-stable_current_amd64.deb; then
        ok 'Google Chrome'
    else falha 'Google Chrome'; fi
}

instalar_extras() {
    apt_instalar 'Go e Java' golang-go default-jdk
    tem rustup || rodar_instalador https://sh.rustup.rs -y --no-modify-path || falha 'Rust'
    rodar_instalador https://dot.net/v1/dotnet-install.sh --channel 10.0 --install-dir "$HOME/.dotnet" || falha '.NET'
    if ! tem docker; then apt_instalar Docker docker.io docker-compose; fi
    if tem docker; then
        if [ -d /run/systemd/system ]; then
            sudo systemctl enable --now docker || aviso 'Docker parado'
        else sudo service docker start || aviso 'Docker parado'; fi
        sudo usermod -aG docker "$USER" || aviso 'Grupo docker'
    fi
}

dependencias_neovim() (
    apt_instalar 'Área de transferência' xclip wl-clipboard || exit 1
    nvim_compativel && exit 0
    local arch tmp
    case "$ARCH" in
    x86_64) arch=x86_64 ;;
    aarch64) arch=arm64 ;;
    *)
        apt_instalar Neovim neovim; exit $?
        ;;
    esac
    tmp="$(mktemp -d)" || exit 1
    trap 'rm -rf "$tmp"' EXIT
    curlx -fsSL "https://github.com/neovim/neovim/releases/latest/download/nvim-linux-$arch.tar.gz" -o "$tmp/nvim.tgz" &&
        tar -xzf "$tmp/nvim.tgz" -C "$tmp" &&
        "$tmp/nvim-linux-$arch/bin/nvim" --version &&
        mkdir -p "$HOME/.local/opt" &&
        cp -a "$tmp/nvim-linux-$arch" "$HOME/.local/opt/" &&
        ln -sfn "$HOME/.local/opt/nvim-linux-$arch/bin/nvim" "$HOME/.local/bin/nvim"
)

titulo "Setup de programação — MX Linux ${VERSION_ID:-}"
setup_linux mx
