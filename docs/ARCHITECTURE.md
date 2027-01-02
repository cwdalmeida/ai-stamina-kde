# Arquitetura

O AI Stamina tem duas partes: um widget do Plasma, que cuida da interface e do
agendamento, e um helper em Python, que lê os logins locais e consulta os
provedores. Não há processo residente além do próprio Plasma: o widget executa o
helper, que imprime um JSON e termina.

```text
Plasma ── main.qml ── python3 -m ai_stamina_kde ── cli.py
              ▲                                      │
              │                            pacing.py (intervalo do Claude)
              │                                      │
              │                            snapshot.py ── discovery.py
              │                                      │
              └────────────── JSON v2 ◄──── providers/*.py ── APIs
```

## Widget: `plasmoid/contents`

| Arquivo | Papel |
| --- | --- |
| `ui/main.qml` | Estado, temporizadores e chamadas ao helper |
| `ui/CompactRepresentation.qml` | Item do painel: números, barras, anéis e gráficos |
| `ui/FullRepresentation.qml` | Popup, com um `ProviderSection.qml` por ferramenta |
| `ui/HistoryChart.qml` | Gráfico de linha do popup |
| `ui/config*.qml`, `config/config.qml` | Abas das configurações |
| `config/main.xml` | Opções salvas e seus valores padrão |
| `ui/UsageLogic.js` | Funções puras, testadas em `tests/qml` |
| `ui/ProviderCatalog.js` | Catálogo de ferramentas e métricas do lado do widget |
| `ui/Translations*.js` | Traduções próprias, independentes do idioma do Plasma |

Temporizadores em `main.qml`:

| Intervalo | O que faz |
| --- | --- |
| Configurável, 5 minutos por padrão | Atualiza os limites (`--json --pace`) |
| 15 segundos | Conta tokens locais (`--tokens`), se o painel tiver esse gráfico |
| 30 segundos | Recalcula contagens regressivas, sem chamar o helper |
| 24 horas | Procura uma versão nova (`--check-update`) |

A página de configurações não inicia outro helper. Ela lê o estado de `main.qml`
por uma ação interna do Plasma, `aiStaminaStatus`. Assim não disputa a renovação de
um token nem ignora uma espera.

## Helper: `src/ai_stamina_kde`

| Módulo | Papel |
| --- | --- |
| `cli.py` | Opções de linha de comando e impressão do JSON |
| `core/catalog.py`, `core/discovery.py` | Ferramentas conhecidas e quais estão instaladas |
| `core/snapshot.py` | Consulta os provedores em paralelo e monta o JSON |
| `core/pacing.py` | Decide quando o Claude pode ser lido e guarda a última leitura |
| `core/model.py` | Tipos de dados, estados e tipos de falha |
| `core/auth.py`, `core/token_cache.py` | Logins do Claude e do Codex; cache de tokens renovados |
| `core/environment.py`, `core/process.py` | Ambiente do shell de login; leitura de `/proc` |
| `core/history.py`, `core/share.py`, `core/tokens.py` | Histórico, compartilhamento e contagem de tokens |
| `core/http.py`, `core/parsing.py`, `core/storage.py`, `core/sqlite_store.py` | Rede, conversões e escrita segura |
| `core/update.py` | Consulta de versão nova no GitHub |
| `providers/*.py` | Um módulo por provedor |

Cada provedor tem um método `fetch()` que devolve um `ProviderUsage`. Uma exceção
inesperada em um deles vira erro só daquela ferramenta; as outras continuam.

## Falhas

O helper classifica cada falha e o widget decide o que mostrar:

- **Transitória, limite de requisições ou resposta inválida:** a última leitura boa
  continua visível, com uma marca.
- **Autenticação ou armazenamento:** a leitura anterior é descartada.

## Arquivos gravados

| Arquivo | Quando existe |
| --- | --- |
| `$XDG_STATE_HOME/ai-stamina-kde/waits.json` | Sempre que o Claude é lido pelo widget |
| `$XDG_STATE_HOME/ai-stamina-kde/history.json` | Com o histórico ligado |
| `~/.local/state/ai-usage/usage.json` | Com o compartilhamento ligado |
| `$XDG_CACHE_HOME/ai-stamina-kde/*-auth.json` | Com tokens renovados do Antigravity ou do Cursor CLI |

O helper também pode gravar um login renovado no arquivo da própria ferramenta. Os
detalhes estão em [privacy.md](privacy.md) e
[provider-contracts.md](provider-contracts.md), ambos em inglês.

## Como adicionar um provedor

1. Crie `providers/<nome>.py` e exporte a classe em `providers/__init__.py`.
2. Registre-o em `core/catalog.py` e em `provider_factory`, em `core/snapshot.py`.
   Se só for reconhecido pela chave, ajuste também `core/discovery.py`.
3. Inclua-o em `ui/ProviderCatalog.js` e nos padrões de `config/main.xml`, com o
   ícone em `images/provider-<nome>.svg`.
4. Traduza os textos novos nos quatro idiomas.
5. Escreva testes com respostas fictícias e documente o contrato.
