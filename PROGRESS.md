# Andamento

Passagem de bastão entre agentes. Leia depois do [AGENTS.md](AGENTS.md) e confirme
com `git status` e `git log -n 5 --oneline`. O repositório é público: não inclua
dados pessoais nem credenciais.

## 1. Estado atual

- **Versão:** 0.3.0 lançada. A `main` tem duas mudanças ainda não lançadas, #6 e #7.
- **Branch ativa:** `chore/organize-repo`, criada a partir de `c6ebb7e`.
- **Testes locais em 2027-01-01:** pytest com 283 aprovados; QML com 47 aprovados;
  `compileall` sem erros; `qmllint` do Qt 6 com os mesmos 337 avisos da `main`.
- **CI:** o workflow consta como ativo, mas nunca teve uma execução no GitHub.

## 2. Trabalho em andamento

Organização do repositório, sem mudança de lógica.

- **Concluído:** AGENTS.md, CLAUDE.md, PROGRESS.md, CHANGELOG.md e
  docs/ARCHITECTURE.md criados; planos antigos movidos para docs/archive/; README.md
  e .gitignore atualizados; comentários obsoletos sobre PySide6 corrigidos em
  pyproject.toml e tests/conftest.py.
- **Falta:** revisar e integrar à `main`.
- **Não testado:** instalação com `scripts/install.sh` e o widget aberto no Plasma,
  porque nenhum arquivo deles mudou.

## 3. Próximo passo

1. Revisar `chore/organize-repo` e integrá-la à `main` por pull request.
2. Conferir a aba Actions no GitHub e habilitar os workflows, se estiverem
   bloqueados. Depois, confirmar que um pull request dispara os testes.
3. Em um pull request separado, incluir os testes QML no CI, que hoje só roda o
   pytest.

## 4. Bloqueios, problemas conhecidos e tentativas descartadas

- **CI sem execuções:** a causa provável, não confirmada, é que o GitHub exige
  habilitar os workflows em forks.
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
- Sem mudança por enquanto, até decisão do mantenedor: LICENSE, o workflow do CI e a
  branch remota `minhas-alteracoes`, já contida na `main`.

## 6. Histórico

| Data | Agente | Branch/commit | O que foi feito | Próximo foco |
| --- | --- | --- | --- | --- |
| 2027-01-01 | Claude Code | `chore/organize-repo`, sobre `c6ebb7e` | Auditoria e organização do repositório | Revisar e integrar a branch; habilitar o CI |
