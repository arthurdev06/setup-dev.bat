---
name: voice-dna
description: Monta e usa o "DNA da voz" do usuário, um perfil de como ele escreve e fala, para que roteiros, posts, legendas e e-mails soem como ele. Use quando ele pedir para escrever "no meu estilo", "com a minha voz", "como eu falo", quando colar textos ou transcrições dele para análise, ou ao escrever conteúdo em nome dele se já existir um perfil salvo.
---

# Voice-DNA

O perfil de voz fica em `~/.claude/voice-dna/perfil.md`, fora da pasta da skill. Assim, atualizar as skills pelo `baixar-skills.bat` não apaga o perfil.

## 1. Escolher o modo

- **Não existe `~/.claude/voice-dna/perfil.md`** e o usuário quer escrever algo: diga em uma frase que dá para montar o perfil dele em 2 minutos e pergunte se ele quer fazer isso antes. Se ele recusar, escreva normalmente.
- **O usuário mandou textos dele** (ou pediu para montar ou atualizar o perfil): vá para "Montar o perfil".
- **Já existe perfil** e o pedido é escrever conteúdo em nome dele: vá para "Escrever com a voz".

## 2. Montar o perfil

Material ideal: de 10 a 20 textos reais do usuário. Transcrições de vídeos falados valem mais que legendas, porque mostram como ele fala de verdade. Peça o que faltar, uma vez só.

Leia tudo antes de escrever qualquer coisa. Analise **como** ele se expressa, não sobre o que fala. Para cada item, cite trechos dele entre aspas:

1. **Registro**: formal ou solto, ritmo, energia, se fala com "você", "vocês" ou "a gente".
2. **Frases**: tamanho típico, se encadeia ideias com "e", "mas", "aí" ou corta seco; pontuação e uso de emoji.
3. **Expressões e manias**: palavras, gírias, aberturas e transições que se repetem, copiadas literalmente.
4. **Como abre**: os tipos de gancho que ele usa nas primeiras frases.
5. **Como fecha**: chamadas para ação, perguntas, bordões de saída.
6. **Como explica**: exemplos, analogias, números, histórias pessoais.
7. **Anti-voz**: o que ele nunca diz ou faria (termos, tons, formatos). Inclua os vícios de texto de IA que não aparecem nos textos dele.

Salve em `~/.claude/voice-dna/perfil.md` (crie a pasta) com uma seção por item, mais uma seção "Exemplos de referência" com 3 trechos curtos que melhor representam a voz. Se já existir um perfil, mostre o que mudou e só substitua com o ok do usuário.

Mostre o perfil e pergunte o que soou errado. Corrija o arquivo com o que ele disser.

## 3. Escrever com a voz

1. Leia `~/.claude/voice-dna/perfil.md` inteiro antes de escrever.
2. Escreva o conteúdo pedido usando as expressões, o ritmo e os ganchos do perfil, sem exagerar nas manias (no máximo uma ou duas por texto curto).
3. Releia contra a seção "Anti-voz" e tire tudo que bater com ela.
4. Se outras skills de escrita estiverem instaladas (`dumbify`, `storytelling`, `viral-hooks`, `anti-ai-writing`), aplique-as antes e use esta por último: a voz do usuário tem a palavra final.

Não invente fatos, histórias ou números da vida do usuário para soar mais pessoal. Se o texto pedir uma história dele, pergunte.
