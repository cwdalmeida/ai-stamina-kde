# Andamento

Passagem de bastão entre agentes. Leia depois do [AGENTS.md](AGENTS.md) e confirme
com `git status` e `git log -n 5 --oneline`. O repositório é público: não inclua
dados pessoais nem credenciais.

## 1. Estado atual

- **Versão:** 0.4.0, lançada em 2027-01-01 com a tag `v0.4.0` em `0175af2`. Não há
  mudanças do widget à espera de lançamento.
- **Branch ativa:** nenhuma. Crie a próxima a partir da `main`.
- **Testes em 2027-01-01:** pytest com 283 aprovados; QML com 47 aprovados;
  `compileall` sem erros; `qmllint` do Qt 6 com 337 avisos já conhecidos. O
  mantenedor testou a 0.4.0 no Plasma.
- **CI:** roda Python 3.11, Python 3.14 e QML em cada pull request e em cada push na
  `main`. Passou em `0175af2`.

## 2. Trabalho em andamento

Nada em andamento.

## 3. Próximo passo

Não há tarefa definida; combine a próxima com o mantenedor. Sugestões:

1. Criar um teste que confira se a versão coincide nos seis arquivos.
2. Buscar revisão de falantes nativos para espanhol, francês e alemão.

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
- LICENSE fica como está até decisão do mantenedor.

## 6. Histórico

| Data | Agente | Branch/commit | O que foi feito | Próximo foco |
| --- | --- | --- | --- | --- |
| 2027-01-01 | Claude Code | `chore/organize-repo`, sobre `c6ebb7e` | Auditoria e organização do repositório | Revisar e integrar a branch; habilitar o CI |
| 2027-01-01 | Claude Code | `ci/qml-tests`, sobre `c6ebb7e` | Testes QML no CI, depois de o mantenedor habilitar o Actions | Revisar e integrar o #8 e o #9 |
| 2027-01-01 | Claude Code | `chore/release-0.4.0`, sobre `ba30cd7` | #8 e #9 integrados; 0.4.0 preparada | Testar no Plasma, integrar e publicar o release |
| 2027-01-01 | Claude Code | `main`, em `0175af2` | 0.4.0 publicada; branches já integradas excluídas | Combinar a próxima tarefa |
