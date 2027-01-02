# Andamento

Passagem de bastão entre agentes. Leia depois do [AGENTS.md](AGENTS.md) e confirme
com `git status` e `git log -n 5 --oneline`. O repositório é público: não inclua
dados pessoais nem credenciais.

## 1. Estado atual

- **Versão:** 0.4.0 preparada em `chore/release-0.4.0`, com o #6 e o #7. A tag
  `v0.4.0` e o release no GitHub ainda não existem; o último lançado é o 0.3.0.
- **Base:** `main` em `ba30cd7`, com a organização do repositório ([#8]) e os testes
  QML no CI ([#9]) integrados.
- **Testes locais em 2027-01-01:** pytest com 283 aprovados; QML com 47 aprovados;
  `compileall` sem erros; `qmllint` do Qt 6 com 337 avisos já conhecidos.
- **CI:** roda Python 3.11, Python 3.14 e QML em cada pull request e em cada push na
  `main`. Passou em `ba30cd7`.

## 2. Trabalho em andamento

### Lançamento da 0.4.0

- **Concluído:** versão trocada nos seis arquivos e CHANGELOG.md fechado.
- **Falta:** integrar o pull request, criar a tag e publicar o release.
- **Não testado:** instalação com `scripts/install.sh` e o widget aberto no Plasma.

## 3. Próximo passo

1. Testar a 0.4.0 no Plasma e integrar o pull request de lançamento.
2. Com a confirmação do mantenedor, criar a tag `v0.4.0` no commit integrado e
   publicar o release. Se for em outro dia, corrigir antes a data no CHANGELOG.md.
3. Atualizar este arquivo.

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
| 2027-01-01 | Claude Code | `chore/release-0.4.0`, sobre `ba30cd7` | #8 e #9 integrados; 0.4.0 preparada | Testar no Plasma, integrar e publicar o release |

[#8]: https://github.com/cwdalmeida/ai-stamina-kde/pull/8
[#9]: https://github.com/cwdalmeida/ai-stamina-kde/pull/9
