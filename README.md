# setup-dev.bat

Um único arquivo `.bat` que monta um ambiente de programação completo num Windows zerado (versões de dezembro de 2026, instaladas pelo winget).

## Como usar

1. Baixe o `setup-dev.bat`.
2. Dê **duplo clique** nele. **Não** use "Executar como administrador".
3. Responda às 3 perguntas do começo: o pacote, seu nome e seu e-mail para o Git.
4. Clique **Sim** quando o Windows pedir permissão.
5. No fim, abra o **Terminal** pelo menu Iniciar.

Pode rodar de novo quando quiser: o que já estiver instalado é pulado ou atualizado.
O log fica salvo em `%USERPROFILE%\setup-dev-log.txt`.

## O que instala

**[1] Essencial**

| Área | Ferramentas |
| --- | --- |
| Terminal | Windows Terminal, PowerShell 7, Oh My Posh, JetBrainsMono Nerd Font (tema Catppuccin Mocha) |
| Base | Git, GitHub CLI, VS Code (+13 extensões), 7-Zip |
| JavaScript/TS | Node.js LTS, pnpm, Bun |
| Python | uv, que instala o Python mais recente; MarkItDown |
| Terminal turbinado | ripgrep, fd, fzf, zoxide, bat, eza, jq, lazygit |
| Mídia | FFmpeg, yt-dlp |
| IA | Claude Code (instalador oficial) |

**[2] Completo**: tudo do Essencial e mais Go, Java 25 (Temurin), .NET 10, Rust (com as Build Tools do C++), WSL, Docker Desktop e PowerToys. Pede reiniciar o PC no final.

## O que ele configura

- Política de execução do PowerShell em `RemoteSigned` (só para o seu usuário), para o `npm`/`pnpm` funcionarem.
- Perfil do PowerShell 7: prompt do Oh My Posh, zoxide, autocompletar com lista e os atalhos `ll`/`lt` (eza).
- Windows Terminal: PowerShell 7 como perfil padrão, com a fonte e o tema aplicados (faz backup do `settings.json`).
- VS Code: tema, ícones, fonte e formatar ao salvar (só se ainda não houver configurações).
- Git: nome, e-mail, branch padrão `main`.
- Adiciona `%USERPROFILE%\.local\bin` ao PATH (Claude Code e ferramentas do uv).
