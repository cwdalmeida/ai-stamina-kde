# Andamento

Passagem de bastão entre agentes. Leia depois do [AGENTS.md](AGENTS.md) e confirme
com `git status` e `git log -n 5 --oneline`. O repositório é público: não inclua
dados pessoais nem credenciais.

## 1. Estado atual

- **Versão:** 0.3.0 lançada. A `main` tem duas mudanças ainda não lançadas, #6 e #7.
- **Branches ativas:** `chore/organize-repo` ([#8]) e `ci/qml-tests` ([#9]), ambas
  criadas a partir de `c6ebb7e` e independentes entre si.
- **Testes locais em 2027-01-01:** pytest com 283 aprovados; QML com 47 aprovados;
  `compileall` sem erros; `qmllint` do Qt 6 com os mesmos 337 avisos da `main`.
- **CI:** funcionando desde 2027-01-01, quando o Actions foi habilitado. No #9, os
  jobs de Python 3.11, Python 3.14 e QML passaram. A `main` ainda só roda o pytest.

## 2. Trabalho em andamento

### Organização do repositório ([#8])

Sem mudança de lógica.

- **Concluído:** AGENTS.md, CLAUDE.md, PROGRESS.md, CHANGELOG.md e
  docs/ARCHITECTURE.md criados; planos antigos movidos para docs/archive/; README.md
  e .gitignore atualizados; comentários obsoletos sobre PySide6 corrigidos em
  pyproject.toml e tests/conftest.py.
- **Falta:** revisar e integrar à `main`.
- **Não testado:** instalação com `scripts/install.sh` e o widget aberto no Plasma,
  porque nenhum arquivo deles mudou.

### Testes QML no CI ([#9])

- **Concluído:** job `qml` em `.github/workflows/tests.yml`, que passou a se chamar
  "Tests".
- **Falta:** revisar e integrar à `main`.

## 3. Próximo passo

1. Conferir se o CI passou no [#8] e no [#9], revisar e integrar os dois à `main`, em
   qualquer ordem.
2. Depois dos merges, confirmar que o CI passou na `main` e atualizar este arquivo.
3. Decidir com o mantenedor quando lançar a próxima versão, com o #6 e o #7.

## 4. Bloqueios, problemas conhecidos e tentativas descartadas

- **Limite da Anthropic:** leituras frequentes do Claude são recusadas por até uma
  hora. Ler a cada 30 minutos não bastou; por isso o #6 passou a usar também a
  leitura do próprio Claude Code. O limite não é documentado. As últimas recusas
  ficam em `waits.json`.
- **Traduções:** espanhol, francês e alemão ainda não foram revisados por falantes
  nativos.
- **Versão em seis arquivos:** nenhum teste confere se eles coincidem.

## 5. Decisões e restrições

- Documentos de trabalho em português do Brasil; código, commits, README.md,
  docs/privacy.md e docs/provider-contracts.md continuam em inglês.
- Só o Claude Code precisa de arquivo-ponte. O Codex lê o AGENTS.md diretamente.
- `update.py` e as pastas `plasmoid/`, `src/` e `tests/` ficam onde estão.
- Sem mudança por enquanto, até decisão do mantenedor: LICENSE e a branch remota
  `minhas-alteracoes`, já contida na `main`.

## 6. Histórico

| Data | Agente | Branch/commit | O que foi feito | Próximo foco |
| --- | --- | --- | --- | --- |
| 2027-01-01 | Claude Code | `chore/organize-repo`, sobre `c6ebb7e` | Auditoria e organização do repositório | Revisar e integrar a branch; habilitar o CI |
| 2027-01-01 | Claude Code | `ci/qml-tests`, sobre `c6ebb7e` | Testes QML no CI, depois de o mantenedor habilitar o Actions | Revisar e integrar o #8 e o #9 |

[#8]: https://github.com/cwdalmeida/ai-stamina-kde/pull/8
[#9]: https://github.com/cwdalmeida/ai-stamina-kde/pull/9
