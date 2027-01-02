# Instruções para agentes

Fonte única de regras deste repositório, para qualquer agente de IA. O Codex lê
este arquivo diretamente; o Claude Code chega aqui pelo [CLAUDE.md](CLAUDE.md).
Regras novas entram aqui, nunca nos arquivos-ponte.

## Visão geral

AI Stamina for KDE é um widget do KDE Plasma 6 que mostra quanto resta dos limites
de ferramentas de IA para programação. Tem duas partes:

- **Widget** em QML e JavaScript, em [plasmoid/](plasmoid).
- **Helper** em Python 3.11+, só com a biblioteca padrão, em
  [src/ai_stamina_kde/](src/ai_stamina_kde). O widget o executa como
  `python3 -m ai_stamina_kde` e lê o JSON que ele imprime.

É um fork independente do [AI Usage](https://github.com/burakgon/ai-usage-kde-widget),
com identificador e numeração próprios. Leia também:

- [docs/ARCHITECTURE.md](docs/ARCHITECTURE.md): como as partes se encaixam.
- [docs/provider-contracts.md](docs/provider-contracts.md): endpoints, logins e
  regras de cada provedor.
- [docs/privacy.md](docs/privacy.md): o que é lido, salvo e enviado.

O que está em [docs/archive/](docs/archive) descreve um aplicativo que não existe
mais. Não use como referência.

## Início de sessão

Antes de editar qualquer arquivo:

1. Leia este arquivo e depois o [PROGRESS.md](PROGRESS.md).
2. Rode `git status` e `git log -n 5 --oneline`.
3. Se o PROGRESS.md divergir do Git, vale o Git. Corrija o PROGRESS.md.

## Comandos

```bash
# Ambiente de testes (uma vez)
python3 -m venv .venv
.venv/bin/python -m pip install -e ".[test]"

# Testes
QT_QPA_PLATFORM=offscreen .venv/bin/python -m pytest
QT_QPA_PLATFORM=offscreen /usr/lib/qt6/bin/qmltestrunner -input tests/qml

# Verificações estáticas
python3 -m compileall -q src
/usr/lib/qt6/bin/qmllint plasmoid/contents/ui/*.qml

# Ver a saída do helper sem consultar provedores
PYTHONPATH=src python3 -m ai_stamina_kde --catalog
```

O `qmllint` do Qt 6 termina com saída 0 e mais de 300 avisos, quase todos
`unqualified`. Compare com a `main` antes de atribuir um aviso à sua mudança. Use o
caminho completo: o `qmllint` do PATH pode ser o do Qt 5, que não acusa nada.

Estes comandos alteram o computador do usuário. Só rode a pedido dele:

- `./scripts/install.sh [--restart-plasma]`: instala o helper e o widget.
- `python3 update.py [--no-restart]`: muda para a `main`, faz pull e reinstala.

## Convenções

- **Idioma:** português do Brasil nas conversas e nos documentos de trabalho
  (AGENTS.md, PROGRESS.md, CHANGELOG.md, docs/ARCHITECTURE.md e novos documentos).
  Ficam em inglês o código, os comentários, as mensagens de commit, o README.md,
  docs/privacy.md e docs/provider-contracts.md.
- **Commits:** [Conventional Commits](https://www.conventionalcommits.org/), como
  `feat:`, `fix:`, `docs:` e `chore:`.
- **Branches:** trabalhe fora da `main` e integre por pull request. Só faça commit
  ou push quando o usuário pedir.
- **Textos da interface:** escritos em inglês com `i18n`, `i18nc` ou `i18ncp` e
  traduzidos nos quatro arquivos `Translations*.js` de idioma. As mensagens do
  helper seguem a mesma regra. Os testes acusam traduções ausentes.
- **Lógica do widget:** funções puras ficam em `UsageLogic.js`, com testes em
  `tests/qml`.
- **Mudança em provedor:** atualize docs/provider-contracts.md e, se mudar o que é
  lido, salvo ou enviado, docs/privacy.md.

## O que não fazer

- Não adicione dependências de execução ao helper.
- Não imprima, registre nem versione tokens, chaves, IDs de conta ou respostas
  brutas dos provedores. Testes usam dados fictícios.
- Não reduza o intervalo de 30 minutos entre leituras do Claude. Evite também rodar
  o helper com `--providers` sem `--pace`: cada execução consulta a Anthropic.
- Não resgate resets. Eles são somente leitura.
- Não mude o identificador `io.github.cwdalmeida.aistamina`.
- Não mova [update.py](update.py) da raiz. As notas da versão 0.3.0 mandam
  executá-lo ali, e ele calcula os caminhos a partir dessa pasta.
- Não use dados reais de conta nas capturas de tela.
- Não apague `ai-stamina-kde.png` nem `.directory` da raiz local. São o ícone da
  pasta no Dolphin e ficam fora do Git.

## Fim de sessão ou troca de agente

1. Rode os testes que se aplicam à mudança.
2. Atualize o [PROGRESS.md](PROGRESS.md): estado real, onde parou, próximo passo
   exato e o que **não** foi testado. O repositório é público, então não inclua
   dados pessoais.
3. Atualize o [CHANGELOG.md](CHANGELOG.md), em "Não lançado", só se houve mudança
   que o usuário do widget percebe.
4. Atualize o [README.md](README.md) se mudou uso, instalação ou estrutura.

## Lançamento de versão

Só a pedido do usuário.

1. Troque a versão nos seis lugares. Nenhum teste confere se eles coincidem:
   - `pyproject.toml`
   - `plasmoid/metadata.json`
   - `plasmoid/contents/ui/main.qml`
   - `plasmoid/contents/ui/configGeneral.qml`
   - `scripts/install.sh`
   - `src/ai_stamina_kde/__init__.py`
2. No CHANGELOG.md, passe "Não lançado" para a nova versão, com a data.
3. Rode todos os testes e integre com `chore: release X.Y.Z`.
4. Crie a tag `vX.Y.Z` e o release no GitHub. O aviso de atualização do widget
   depende do release.
