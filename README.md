# setup-dev.bat

Um único arquivo `.bat` que monta um ambiente de programação completo num Windows zerado (versões de dezembro de 2026, instaladas pelo winget).

## Como usar

1. Baixe o `setup-dev.bat`.
2. Dê **duplo clique** nele. **Não** use "Executar como administrador".
3. Escolha o pacote, informe nome e e-mail para o Git e decida se quer o Neovim.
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

Baixa e instala no **Claude Code do PC** as skills do guia *As 50 melhores Claude Skills* (Asimov Academy) e as dos posts do Instagram salvos, direto dos repositórios originais no GitHub.

## Como usar

1. Rode o `setup-dev.bat` antes: ele instala Git, Node.js, Claude Code, uv, FFmpeg e Bun, que este script e algumas skills usam.
2. Dê **duplo clique** no `baixar-skills.bat`, sem administrador.
3. Escolha:
   - **[1] Tudo**.
   - **[2] Recomendado**: tudo menos as de nicho (Trail of Bits, Axiom/iOS, Music e Jeff Allan).
   - **[3] Escolher**: só as categorias que você quiser. Soma ao que já está instalado, sem apagar nada.
   - **[4] Diagnóstico**: mostra os programas que faltam, as skills com cabeçalho quebrado ou nome repetido, o peso das descrições e os plugins instalados. Com o SkillSpector instalado, também procura falhas de segurança em todas as skills e lista as de risco alto.
   - **[5] Checar catálogo**: testa se todos os repositórios, pastas e plugins ainda existem, sem instalar nada.
   - **[6] Remover**: apaga só o que o script instalou (skills, plugins, GSD e RTK).
4. Feche e abra o `claude`.

As skills vão para `%USERPROFILE%\.claude\skills\`. Rodar de novo **atualiza** tudo. A lista do que foi instalado fica em `%USERPROFILE%\.claude\skills-baixadas-pelo-script.txt` e o log em `%USERPROFILE%\baixar-skills-log.txt`.

## O que instala

**Base e produtividade**

| Item | Origem | Indicação |
| --- | --- | --- |
| Find Skills | vercel-labs/skills | Asimov #01 |
| Skills oficiais da Anthropic (Skill Creator, Frontend Design, DOCX, PDF, PPTX, XLSX...) | anthropics/skills | Asimov; @gestordeaudiencia; @artem.novitckii |
| Superpowers | obra/superpowers | Asimov #03 |
| Caveman | JuliusBrussee/caveman | Asimov #06 |
| Last30Days | mvanhorn/last30days-skill | Asimov #07 |
| Karpathy Guidelines | multica-ai/andrej-karpathy-skills | Asimov #33 |
| I Have ADHD: a resposta vem primeiro, em passos numerados | ayghri/i-have-adhd | @artem.novitckii |
| Prompt Master: prompts para qualquer ferramenta de IA | nidhinjs/prompt-master | @artem.novitckii |

**Planejamento e specs**

| Item | Origem | Indicação |
| --- | --- | --- |
| Planning With Files | OthmanAdi/planning-with-files | Asimov #09; @artem.novitckii |
| OpenSpec | Fission-AI/OpenSpec | Asimov #10 |
| Spec-Driven Development | FredAntB/Spec-Driven-Development | Asimov #11 |
| Allium | juxt/allium | Asimov #12 |
| BMAD Skills | aj-geddes/claude-code-bmad-skills | Asimov #14 |
| GSD (`/gsd`) | instalador oficial, `npx get-shit-done-cc` | Asimov #08 |
| PAUL (`/paul`) | instalador oficial, `npx paul-framework` | Asimov #13 |

**Código, testes e segurança**

| Item | Origem | Indicação |
| --- | --- | --- |
| Matt Pocock, *Skills for Real Engineers*: Grill Me, TDD, Code Review, Diagnosing Bugs, To Spec, Git Guardrails... (sem as que ele marca como "in-progress") | mattpocock/skills | Asimov #04, 05, 17; @maxcarrau.ia |
| Security Audit: procura falhas de segurança no seu código | cloudflare/security-audit-skill | @maxcarrau.ia |
| SkillSpector da NVIDIA: programa que procura falhas de segurança em skills (instalado pelo uv; o modo 4 usa) | NVIDIA/SkillSpector | @99hud |
| Skill Inspector: o Claude revisa uma skill com o SkillSpector antes de você instalar | NVIDIA/SkillSpector | @99hud |
| Ponytail, plugin: modo "dev sênior preguiçoso", sempre ligado (`/ponytail-help`) | DietrichGebert/ponytail | @maxcarrau.ia |
| Caldo: Untangle Codebase (organiza o código inteiro numa passada, para o Claude ler menos e quebrar menos) e Prune Tests (tira testes que não protegem nada) | caldoai/skills | pedido do Arthur |
| Claude Code Kit | blencorp/claude-code-kit | Asimov #15 |
| Playwright Skill | lackeyjb/playwright-skill | Asimov #28 |
| Firecrawl (precisa de API key) | firecrawl/cli | Asimov #41 |
| Printing Press | mvanhorn/cli-printing-press | Asimov #42 |
| oh-my-claudecode, plugin (`/omc-setup` na primeira vez) | Yeachan-Heo/oh-my-claudecode | |
| Chrome DevTools MCP, plugin (instala o Google Chrome se faltar) | ChromeDevTools/chrome-devtools-mcp | |
| Understand Anything, plugin: mapa interativo de qualquer código | Egonex-AI/Understand-Anything | @artem.novitckii |
| *Nicho:* Jeff Allan, Trail of Bits, Axiom (Mac/Xcode) | | Asimov #16, 29, 32 |

**Design e front-end**

| Item | Origem | Indicação |
| --- | --- | --- |
| Web Design Guidelines, React Best Practices, Composition | vercel-labs/agent-skills | Asimov #19-21 |
| UI UX Pro Max | nextlevelbuilder/ui-ux-pro-max-skill | Asimov #22 |
| Impeccable | pbakaus/impeccable | Asimov #23; @maxcarrau.ia |
| Hallmark: design sem cara de IA, com checagens | Nutlope/hallmark | @maxcarrau.ia |
| Taste Skill: sites com cara de estúdio | Leonxlnx/taste-skill | @spotdesignn |
| Unslop: tira a cara de "feito por IA" do app | heydamir/unslop | @artem.novitckii |

**Escrita, conteúdo e marketing**

| Item | Origem | Indicação |
| --- | --- | --- |
| Dumbify, Storytelling, Viral Hooks, Anti-AI Writing | artemnovitckii/content-skills | @fabianocarvalhojr |
| Voice-DNA: escreve com a sua voz | este repositório, `skills/voice-dna` | @fabianocarvalhojr |
| Deckset Presentation Expert | doudou1337/deckset-claude-skill | Asimov #48 |
| Marketing Skills, plugin (inclui copywriting) | coreyhaines31/marketingskills | @artem.novitckii |
| Instagram Agent, plugin (precisa da conta) | Jakeschincariol/instagram-agent-skill | |

**Vídeo, áudio e animação**

| Item | Origem | Indicação |
| --- | --- | --- |
| Remotion (as 14 skills oficiais) | remotion-dev/skills | Asimov #44 |
| Remocn, plugin (`/remocn:video`) | Remocn/remocn | |
| HyperFrames + media-use, plugin: vídeo em HTML, trilha, efeitos, narração | heygen-com/hyperframes | @gestordeaudiencia; @spotdesignn |
| video-use: edita vídeo conversando (precisa de uv, FFmpeg e API key da ElevenLabs) | browser-use/video-use | @gestordeaudiencia |
| rea-video, plugin: desmonta vídeo viral cena por cena | JuneYaooo/rea-video | @gestordeaudiencia |
| Reanimate: copia animações quadro a quadro (precisa de Bun; o autor não testou no Windows) | NiazMorshed2007/reanimate | @gestordeaudiencia |
| ElevenLabs: narração, transcrição, efeitos sonoros, música, dublagem (precisa de API key) | elevenlabs/skills | @gestordeaudiencia |
| Claude Video, plugin (`/watch`): o Claude assiste vídeos do YouTube e outros sites, com quadros e transcrição. Instala yt-dlp e Deno se faltarem | bradautomates/claude-video | pedido do Arthur |
| Brag, plugin: vídeo de lançamento do que você construiu | latent-spaces/brag | @artem.novitckii |
| *Nicho:* Music Creation | bitwize-music-studio/claude-ai-music-skills | Asimov #46 |

**Memória, notas e economia de tokens**

| Item | Origem | Indicação |
| --- | --- | --- |
| Obsidian Skills oficiais (Markdown, Bases, Canvas, CLI) | obsidianmd/obsidian-skills | @artem.novitckii |
| Agent Reach: o Claude lê e pesquisa YouTube, Reddit, X, GitHub e outros sem API paga (instalado pelo uv + `agent-reach setup`) | Panniantong/Agent-Reach | @99hud |
| Claude-Mem, plugin: lembra das sessões anteriores (`/mem-search`) | thedotmack/claude-mem | @spotdesignn; @artem.novitckii |
| Context Mode, plugin: processa arquivos pesados fora do chat | mksglu/context-mode | @spotdesignn |
| RTK: enxuga a saída dos comandos antes de chegar no Claude (winget + `rtk init -g`) | rtk-ai/rtk | @spotdesignn |

### Voice-DNA

É a única skill que você monta, não baixa: depois de instalar, peça ao Claude "monta o meu voice-dna" e cole de 10 a 20 textos ou transcrições de vídeos seus. Ele salva o perfil em `%USERPROFILE%\.claude\voice-dna\perfil.md`, fora da pasta de skills, então atualizar ou remover as skills não apaga o perfil. Quando as outras skills de escrita (Dumbify, Storytelling, Viral Hooks, Anti-AI Writing) também entram num texto, o Voice-DNA é aplicado por último, para a voz final ser a sua.

### Ficou de fora

- **#47 Claude Art Skill**: o repositório não está mais público.
- **get-brolls** (@gestordeaudiencia): é software fechado; o acesso é pela Comunidade dos Engenheiros de Vídeo.
- **FreeLLMAPI** (@99hud): não é skill. É um servidor que troca o modelo do Claude Code por modelos grátis de outras empresas, com chave de cada uma.
- **Claude no Chrome** (@spotdesignn): é a extensão oficial do navegador, não uma skill. Instale pela Chrome Web Store.

## Detalhes

- Baixa só as pastas das skills (sparse checkout), não o repositório inteiro, e tenta de novo uma vez se o download falhar.
- Confere o cabeçalho (`name:` e `description:`) de cada `SKILL.md` instalada e avisa se alguma vier quebrada.
- Se você já tiver uma skill com o mesmo nome, a sua não é sobrescrita: a nova entra com o prefixo do autor, na pasta e no `name:`.
- Ao atualizar, o `.env` de cada skill é mantido (por exemplo a `ELEVENLABS_API_KEY` do video-use).
- Plugins e programas que já estavam no PC antes não são removidos pelo modo 6. A skill que o `agent-reach setup` cria fica; apague a pasta `agent-reach` se quiser.
- Tudo vem da versão atual de cada repositório, sem versão travada: instale só fontes em que você confia.
- Se o download de uma fonte falhar, as skills antigas dela ficam como estavam. Nos modos 1 e 2, o que saiu do catálogo é apagado; no modo 3, nada é apagado.
- Itens que dependem de um programa ausente (Claude Code, npx, winget) são pulados e aparecem em "Para tudo funcionar" no fim, com o comando para resolver.
- Com centenas de skills, o Claude Code corta parte das descrições para caberem no contexto. O modo 4 mostra quais pesam mais.

### Sem menu (automação)

Defina `BS_MODO` (1 a 6) antes de rodar. No modo 3, `BS_CATEGORIAS` recebe os números das categorias, por exemplo `set BS_CATEGORIAS=5,6`. O GitHub Actions deste repositório roda o modo 5 a cada push e toda segunda-feira, para avisar quando algum repositório do catálogo muda de lugar.

---

# setup-mx.sh

No MX Linux, abra o terminal como usuário comum e rode na pasta do repositório:

```bash
bash setup-mx.sh
```

O perfil **Essencial** usa APT, instala Kitty, Git, VS Code, Node pelo fnm, Python, uv e Claude Code. O **Completo** acrescenta Go, o JDK padrão do MX, .NET 10, Rust e Docker. O script usa SysVinit ou systemd para iniciar o Docker e adiciona seu usuário ao grupo docker, que dá privilégios equivalentes aos de root.

Você pode escolher zsh, Neovim e as categorias de skills. Claude Desktop e Cowork ficam exclusivos do setup Fedora entre os dois Linux. LazyGit, delta e fastfetch dependem dos pacotes disponíveis. Se o Neovim faltar ou for antigo, o instalador usa o binário oficial para x86_64 ou ARM64 em `~/.local/opt`.

Para pular a atualização geral e a instalação de skills, use `SF_SEM_UPGRADE=1 SF_SKILLS=0 bash setup-mx.sh`. O log fica em `~/setup-mx-log.txt`.

# setup-fedora.sh

O irmão do `setup-dev.bat` para o **Fedora 45 KDE Plasma**: monta o mesmo ambiente de programação, com o mesmo tema, e no fim roda o instalador de skills.

## Como usar

```bash
git clone https://github.com/arthurdev06/setup-dev.bat.git
cd setup-dev.bat
./setup-fedora.sh
```

Baixou os arquivos pelo navegador em vez do `git clone`? Dê permissão antes: `chmod +x setup-fedora.sh baixar-skills.sh` (ou rode com `bash setup-fedora.sh`).

1. Rode como o **seu usuário**, sem `sudo` na frente. O script pede a senha do sudo uma vez só.
2. Responda às perguntas do começo: o pacote (Essencial ou Completo), nome e e-mail do Git, se quer o zsh, se quer o Claude Desktop e quais skills instalar.
3. Deixe rodando. No fim, **reinicie** o PC.

Pode rodar de novo quando quiser: o que já estiver instalado é pulado ou atualizado. O log fica em `~/setup-fedora-log.txt`.

## O que instala

**[1] Essencial**

| Área | Ferramentas |
| --- | --- |
| Sistema | `dnf upgrade`, dnf com 10 downloads em paralelo, RPM Fusion (FFmpeg completo), ferramentas de compilação |
| Terminal | Kitty (vira o terminal padrão do KDE), Konsole com o mesmo tema, zsh com sugestões e cores, Oh My Posh, JetBrainsMono Nerd Font, tudo em Catppuccin Mocha |
| Base | Git (com diffs coloridos pelo delta), GitHub CLI, VS Code (repositório oficial + 12 extensões), 7-Zip |
| JavaScript/TS | Node.js LTS pelo fnm, pnpm, Bun, Deno |
| Python | Python 3 do Fedora, uv, MarkItDown |
| Terminal turbinado | ripgrep, fd, fzf, zoxide, bat, eza, jq, lazygit, btop, fastfetch, tldr |
| Mídia | FFmpeg (RPM Fusion), yt-dlp |
| IA | Claude Code (instalador oficial), Claude Desktop (pergunta), Google Chrome (para o Chrome DevTools MCP, quando você escolhe instalar skills) |

**[2] Completo**: tudo do Essencial e mais Go, Java 25, .NET 10, Rust (rustup) e Docker (oficial; se ainda não tiver para a sua versão do Fedora, usa o `moby-engine` do Fedora).

## O que ele configura

- `~/.bashrc` e `~/.zshrc`: PATH, Node pelo fnm, zoxide (`z`), fzf (Ctrl+R), Oh My Posh e os atalhos `ll`, `lt`, `lg` e `vim` (abre o Neovim). Tudo fica entre as linhas `# >>> setup-fedora >>>` e `# <<< setup-fedora <<<`, e rodar de novo troca só esse trecho.
- zsh como shell padrão (se você escolher).
- Kitty e Konsole com o tema e a fonte; VS Code com tema, ícones, fonte e formatar ao salvar (só se ainda não houver configurações).
- Git: nome, e-mail, branch padrão `main`.
- uv: o do Fedora vem proibido de baixar outras versões do Python; o script libera em `~/.config/uv/uv.toml`, porque o MarkItDown e o SkillSpector pedem o 3.12/3.13.

## Neovim nos três sistemas

Escolha a opção Neovim no `setup-dev.bat` (Windows), `setup-fedora.sh` ou `setup-mx.sh`. No Linux, `SF_NEOVIM=n` pula a etapa. Os três usam a pasta `nvim/` e verificam os plugins e o tema após sincronizar. No Windows, a configuração fica em `%LOCALAPPDATA%\nvim`. No Linux, o log do editor fica em `~/setup-neovim-log.txt`.

- **Base [LazyVim](https://www.lazyvim.org/)**: LSP, autocompletar, busca, Git e formatação já configurados.
- **Tema Catppuccin Mocha**, o mesmo do Kitty, do KDE e do VS Code.
- **Árvore de arquivos na lateral** (Neo-tree), com os arquivos ocultos aparecendo em cinza.
- **Claude Code dentro do Neovim** (extra `claudecode`).
- **Linguagens**: TypeScript/JavaScript, Tailwind, Python, JSON, Markdown, YAML, TOML, Docker e Git. Go, Rust, Java e .NET entram sozinhos se estiverem instalados (perfil Completo).
- Antes da troca, o setup guarda a pasta anterior ao lado da original com o sufixo `.bak-<data>`. No Linux, o caminho padrão é `~/.config/nvim`. Guarde seus ajustes em `lua/plugins/meus.lua` dentro dessa pasta. As reinstalações reconhecem a marca `.setup-dev` e preservam esse arquivo.

| Atalho | O que faz |
| --- | --- |
| `Ctrl+n` ou `Espaço e` | abre e fecha a árvore de arquivos na lateral |
| `Ctrl+p` ou `Espaço Espaço` | acha arquivo pelo nome |
| `Espaço /` | procura texto no projeto |
| `Espaço a c` | abre o Claude Code ao lado (`Espaço a s` manda a seleção) |
| `Espaço g g` | lazygit |
| `Ctrl+s` | salva |
| `Shift+h` / `Shift+l` | aba anterior / próxima |
| `g d` / `K` | vai para a definição / mostra a documentação |
| `Espaço c a` | ações de código (corrigir, importar...) |

`Espaço` é a tecla líder: aperte e espere para ver o menu com todos os atalhos. Na árvore: `a` cria arquivo (termine com `/` para criar pasta), `d` apaga, `r` renomeia, `H` mostra ou esconde os ocultos e `?` mostra os atalhos dela.

## Claude Desktop no Fedora

A Anthropic publica o app oficial para Linux só para **Ubuntu e Debian** (beta). No Fedora, o script usa o [claude-desktop-rpm](https://github.com/ajithakdev/claude-desktop-rpm), um projeto da comunidade que baixa esse mesmo pacote oficial, confere a assinatura e o checksum e instala na sua pasta de usuário, com atualização automática. Não é suportado pela Anthropic: problemas vão para o GitHub do projeto.

- Abre pelo menu do KDE: **Claude**.
- As skills de `~/.claude/skills` valem na aba **Code** do app e no Claude Code do terminal.
- As skills da aba **Chat** e do **Cowork** são as da sua conta: adicione em claude.ai > Configurações > Capacidades.
- Cowork: rode `claude-desktop-rpm cowork` (usa sudo e ocupa cerca de 12 GB).

# baixar-skills.sh (Linux)

O instalador de skills em **shell puro** para o Linux. Você roda do zsh (ou do bash), sem PowerShell. Tem o mesmo catálogo e os mesmos 6 modos do `baixar-skills.bat`.

```bash
./baixar-skills.sh             # menu com os 6 modos
BS_MODO=2 ./baixar-skills.sh   # sem menu (no modo 3: BS_CATEGORIAS=1,5)
```

- As skills vão para `~/.claude/skills/`, o manifesto para `~/.claude/skills-baixadas-pelo-script.txt` e o log para `~/baixar-skills-log.txt`.
- O RTK, que no Windows vem pelo winget, aqui usa o instalador oficial (vai para `~/.local/bin`). O Google Chrome do Chrome DevTools MCP vem do `setup-fedora.sh`.
- O catálogo é uma cópia em shell do catálogo do `.bat`. Ao mudar um item num, mude no outro: o GitHub Actions roda `.github/scripts/paridade.py` e acusa qualquer diferença.

O GitHub Actions testa o Linux de três formas. No Ubuntu, confere se os catálogos batem, checa todos os links (modo 5), instala o Recomendado e remove tudo (modos 2 e 6). Num contêiner de **Fedora 45**, roda o `setup-fedora.sh` inteiro nos dois perfis e confere os programas.
