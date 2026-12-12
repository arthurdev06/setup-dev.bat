"""Confere se o catálogo do baixar-skills.sh (Linux) é igual ao do baixar-skills.bat (Windows).

Rode: python3 .github/scripts/paridade.py
Sai com erro e lista as diferenças se algum item existir só de um lado ou estiver diferente.
"""
import re
import sys
from pathlib import Path

RAIZ = Path(__file__).resolve().parents[2]
DEPOIS = {
    'Instalar-ChromeSeFaltar': 'chrome', 'Preparar-VideoUse': 'videouse',
    'Preparar-ClaudeVideo': 'claudevideo', 'Configurar-AgentReach': 'agentreach', 'Ativar-Rtk': 'rtk',
}


def catalogo_bat():
    t = (RAIZ / 'baixar-skills.bat').read_text(encoding='utf-8').replace('\r\n', '\n')
    ini = t.index('$Catalogo = @(')
    fim = t.index('\n)\n', ini)
    itens = {}
    for linha in t[ini:fim].split('\n'):
        linha = linha.strip()
        if not linha.startswith('@{'):
            continue
        corpo = linha[2:linha.rindex('}')]
        it = {}
        m = re.search(r"Depois=\{(.*)\}\s*$", corpo)
        if m:
            it['Depois'] = m.group(1)
            corpo = corpo[:m.start()]
        for k, v in re.findall(r"(\w+)=((?:@\([^)]*\))|(?:'[^']*')|(?:\$\w+))", corpo):
            if v.startswith('@('):
                it[k] = re.findall(r"'([^']*)'", v)
            elif v.startswith("'"):
                it[k] = v[1:-1]
            elif v == '$true':
                it[k] = True
            elif v == '$EsteRepo':
                it[k] = 'arthurdev06/setup-dev.bat'
        tipo = it['Tipo']
        if tipo == 'skill':
            alvo = ','.join(x if x else '.' for x in it['Inc'])
            pasta = it.get('Pasta', '')
        elif tipo == 'plugin':
            alvo, pasta = it['Id'], ''
        elif tipo == 'npx':
            alvo, pasta = it['Pacote'], ''
        elif tipo == 'uvtool':
            alvo, pasta = it['Pacote'], it.get('Ferramenta', '')
        elif tipo == 'winget':          # no Linux vira instalador oficial (script)
            tipo, alvo, pasta = 'script', None, it.get('Comando', '')
        depois = next((v for k, v in DEPOIS.items() if k in it.get('Depois', '')), '')
        chave = it.get('Repo') or it.get('Pacote')
        if tipo == 'skill':
            chave += ' ' + alvo
        itens[chave] = {
            'tipo': tipo, 'cat': it['Cat'], 'nicho': '1' if it.get('Nicho') else '0', 'alvo': alvo,
            'pasta': pasta, 'args': ' '.join(it.get('Args', [])), 'remover': ' '.join(it.get('Remover', [])),
            'requer': ','.join(it.get('Requer', [])), 'depois': depois,
        }
    return itens


def catalogo_sh():
    t = (RAIZ / 'baixar-skills.sh').read_text(encoding='utf-8')
    ini = t.index("CATALOGO <<'EOF'\n") + len("CATALOGO <<'EOF'\n")
    fim = t.index('\nEOF\n', ini)
    itens = {}
    for linha in t[ini:fim].split('\n'):
        if not linha.strip():
            continue
        c = linha.split('|')
        if len(c) != 13:
            raise SystemExit(f'linha do catálogo .sh com {len(c)} campos (precisa de 13): {linha}')
        tipo, cat, nicho, nome, repo, alvo, pasta, args, remover, requer, depois, obs, fonte = c
        chave = repo or alvo
        if tipo == 'skill':
            chave += ' ' + alvo
        itens[chave] = {
            'tipo': tipo, 'cat': cat, 'nicho': nicho, 'alvo': None if tipo == 'script' else alvo,
            'pasta': pasta, 'args': args, 'remover': remover, 'requer': requer, 'depois': depois,
        }
    return itens


def main():
    bat, sh = catalogo_bat(), catalogo_sh()
    erros = []
    for k in sorted(set(bat) - set(sh)):
        erros.append(f'só no .bat: {k}  -> adicione no catálogo do baixar-skills.sh')
    for k in sorted(set(sh) - set(bat)):
        erros.append(f'só no .sh:  {k}  -> adicione no catálogo do baixar-skills.bat')
    for k in sorted(set(bat) & set(sh)):
        for campo in bat[k]:
            if bat[k][campo] != sh[k][campo]:
                erros.append(f'{k}: {campo} difere (.bat={bat[k][campo]!r}, .sh={sh[k][campo]!r})')
    if erros:
        print('Os catálogos do .bat e do .sh estão diferentes:')
        for e in erros:
            print('  -', e)
        sys.exit(1)
    print(f'Catálogos iguais: {len(bat)} itens no .bat e no .sh.')


if __name__ == '__main__':
    main()
