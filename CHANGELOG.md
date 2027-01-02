# Changelog

Mudanças que o usuário do widget percebe. O formato segue o
[Keep a Changelog](https://keepachangelog.com/pt-BR/1.1.0/), e as versões, o
[versionamento semântico](https://semver.org/lang/pt-BR/). As versões até a 0.3.0
foram reconstruídas dos releases e do histórico do Git.

## [Não lançado]

## [0.4.0] - 2027-01-01

### Adicionado

- Opção para mostrar no painel o tempo até a semana reiniciar. Com um gráfico, cada
  tempo usa a cor da linha do seu limite. ([#7])

### Alterado

- Os minutos no painel aparecem como "m" em todos os idiomas. ([#7])

### Corrigido

- O widget consulta menos a Anthropic: usa a leitura do próprio Claude Code quando
  ela é mais nova e faz uma só requisição por leitura. ([#6])
- No popup, os blocos de uma ferramenta não se estendem mais por trás da seção
  seguinte enquanto há um aviso visível. ([#6])

## [0.3.0] - 2026-12-31

### Adicionado

- Três gráficos no painel: tokens usados, sessão e semana, cada um com sua cor.
  ([#2])
- Contagem de tokens do Claude Code e do Codex a cada 15 segundos, a partir dos
  arquivos de sessão deste computador, sem contatar ninguém. ([#2])
- Ícone próprio. ([#3])
- `update.py`, que baixa, instala e confere a versão mais recente.

### Corrigido

- O Claude é lido no máximo a cada 30 minutos, e a espera continua valendo depois de
  reiniciar o Plasma. ([#1])

## [0.2.1] - 2026-12-29

### Corrigido

- Um login expirado do Claude Code volta a ser renovado.
- O texto "Reorder" não aparece mais atrás da alça de arrastar.

## [0.2.0] - 2026-12-29

### Adicionado

- Configurações em abas: Geral, Painel, Gráfico de linha e Ferramentas.
- Opções para ocultar os ícones e escolher o lado dos nomes no painel.
- Escolha das cores do gráfico do painel.
- Traduções para espanhol, francês e alemão, ainda sem revisão de falantes nativos.

### Corrigido

- O login salvo por versões novas do Antigravity e do `agy` volta a ser encontrado.

## [0.1.0] - 2026-12-29

Primeira versão do AI Stamina for KDE, baseada no
[AI Usage](https://github.com/burakgon/ai-usage-kde-widget), de Burak. A numeração
recomeçou em 0.1.0, porque 2.2.1 era a versão do projeto original.

### Adicionado

- Gráficos no painel, com largura, altura e posição do ícone ajustáveis.
- Gráfico de linha no popup, com histórico.
- Nomes das ferramentas e tempo até a sessão reiniciar no painel.
- Tradução para o português do Brasil.

### Alterado

- Nome e identificador próprios, que permitem instalar o widget ao lado do original.

[Não lançado]: https://github.com/cwdalmeida/ai-stamina-kde/compare/v0.4.0...main
[0.4.0]: https://github.com/cwdalmeida/ai-stamina-kde/compare/v0.3.0...v0.4.0
[0.3.0]: https://github.com/cwdalmeida/ai-stamina-kde/compare/v0.2.1...v0.3.0
[0.2.1]: https://github.com/cwdalmeida/ai-stamina-kde/compare/v0.2.0...v0.2.1
[0.2.0]: https://github.com/cwdalmeida/ai-stamina-kde/compare/v0.1.0...v0.2.0
[0.1.0]: https://github.com/cwdalmeida/ai-stamina-kde/releases/tag/v0.1.0
[#1]: https://github.com/cwdalmeida/ai-stamina-kde/pull/1
[#2]: https://github.com/cwdalmeida/ai-stamina-kde/pull/2
[#3]: https://github.com/cwdalmeida/ai-stamina-kde/pull/3
[#6]: https://github.com/cwdalmeida/ai-stamina-kde/pull/6
[#7]: https://github.com/cwdalmeida/ai-stamina-kde/pull/7
