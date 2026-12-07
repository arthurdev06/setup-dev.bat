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

---

# limpar-cache.bat

Limpeza completa de temporários e caches no Windows 10/11, só com ferramentas do próprio Windows.

## Como usar

1. Dê **duplo clique** e clique **Sim** no pedido de administrador. Este precisa de admin, ao contrário do `setup-dev.bat`.
2. Responda às perguntas do começo (Enter usa o padrão) e deixe rodar.
3. Reinicie o PC no final.

O log fica salvo em `%USERPROFILE%\limpeza-log.txt`.

## O que limpa

| Etapa | O quê |
| --- | --- |
| Temporários | Temp do usuário e do Windows, dumps de apps, caches de shaders (DirectX, NVIDIA, AMD), relatórios de erro |
| Windows Update | Instaladores já usados (`SoftwareDistribution\Download`) e cache da Otimização de Entrega |
| Navegadores *(pergunta)* | Só o cache de Chrome, Edge, Brave e Firefox. Senhas, cookies, histórico e favoritos ficam |
| Limpeza de Disco | `cleanmgr` em modo automático: miniaturas, logs, dumps, arquivos de setup |
| Componentes | `DISM /StartComponentCleanup`: versões antigas de atualizações (mantém a opção de desinstalar) |
| Extras | Cache de DNS; Lixeira *(pergunta, padrão Não)*; caches de npm/pnpm/uv/pip *(pergunta, padrão Não)*; `Windows.old` *(pergunta, padrão Não)* |
| Disco *(pergunta)* | `defrag /O`: TRIM no SSD, desfragmentação no HD |
| Inicialização | Lista os programas que abrem junto com o Windows, para você desativar os que não usa |

## O que ele NÃO faz (de propósito)

- Não apaga a pasta Downloads nem os arquivos de "Restaurar o PC".
- Não limpa o Prefetch: o Windows usa para abrir programas mais rápido, e apagar deixa tudo mais lento por um tempo.
- Não mexe no registro, não usa "otimizadores" e não desativa serviços do Windows.

---

# baixar-skills.bat

Baixa e instala no **Claude Code do PC** as skills do guia *As 50 melhores Claude Skills* (Asimov Academy), direto dos repositórios originais no GitHub.

## Como usar

1. Rode o `setup-dev.bat` antes, porque este precisa de Git e Node.js.
2. Dê **duplo clique** no `baixar-skills.bat`, sem administrador.
3. Escolha:
   - **[1] Todas**: ~404 skills, mais GSD, PAUL e os plugins.
   - **[2] Sem as de nicho**: ~145 skills, mais GSD, PAUL e os plugins. Ficam de fora Trail of Bits, Axiom (iOS), Music e Jeff Allan.
   - **[3] Remover**: apaga só o que o script instalou.
4. Feche e abra o `claude`.

As skills vão para `%USERPROFILE%\.claude\skills\`. Rodar de novo **atualiza** tudo. A lista do que foi instalado fica em `%USERPROFILE%\.claude\skills-baixadas-pelo-script.txt`.

## Detalhes

- Baixa só as pastas das skills (sparse checkout), não o repositório inteiro.
- Se você já tiver uma skill com o mesmo nome, a sua não é sobrescrita: a nova entra com o prefixo do autor.
- GSD (#08) e PAUL (#13) usam o instalador oficial de cada um (`npx`).
- Remotion: todas as 14 skills oficiais (`remotion-dev/skills`).
- Instalados como **plugins do Claude Code** (`claude plugin install`), nos dois modos:
  - **Marketing Skills**: `marketing-skills@marketingskills` (coreyhaines31/marketingskills)
  - **Instagram Agent**: `instagram-agent@instagram-agent-skill` (Jakeschincariol/instagram-agent-skill)
  - **Remocn**: `remocn@remocn` (Remocn/remocn). Faz vídeos com Remotion pelo `/remocn:video`.
  - **oh-my-claudecode**: `oh-my-claudecode@omc` (Yeachan-Heo/oh-my-claudecode). Vários agentes trabalhando juntos, com `/autopilot`. Na primeira vez, rode `/omc-setup` dentro do `claude`.
  - **Chrome DevTools MCP**: `chrome-devtools-mcp@chrome-devtools-plugins` (ChromeDevTools/chrome-devtools-mcp). O Claude abre o Chrome, navega, lê o console e a rede e mede a performance. Usa o Google Chrome (não o Brave), e o script instala o Chrome se ele não estiver no PC.
- A #47 (Claude Art Skill) ficou de fora porque o repositório não está mais público.
- Com centenas de skills, o Claude Code corta parte das descrições para caberem no contexto. Use `/skill-doctor` para ver quais pesam e quais você não usa.

