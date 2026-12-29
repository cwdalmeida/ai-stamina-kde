.pragma library

// The widget's own translations. KDE's catalogs follow the desktop's language;
// these follow the widget's Language setting, so it can speak Portuguese on an
// English desktop. `i18n` and its variants are redefined on top of this file
// in main.qml and configGeneral.qml.
//
// Every table is plain JSON keyed by the English text, so that
// tests/test_translations.py can find a text without a translation.

const LANGUAGES = ["auto", "en", "pt_BR"]

const TEXTS = {
    "Settings": "Configurações",
    "AI Stamina": "AI Stamina",
    "AI Stamina for KDE": "AI Stamina for KDE",
    "Left": "Restante",
    "Show how much of each limit is left": "Mostrar quanto resta de cada limite",
    "Used": "Usado",
    "Show how much of each limit is used": "Mostrar quanto de cada limite foi usado",
    "Refresh Now": "Atualizar agora",
    "Configure AI Stamina…": "Configurar o AI Stamina…",
    "AI Stamina %1 is available.": "A versão %1 do AI Stamina está disponível.",
    "View Release": "Ver versão",
    "Couldn't load usage": "Não foi possível carregar o uso",
    "Reading your usage…": "Lendo seu uso…",
    "No supported tools found": "Nenhuma ferramenta compatível encontrada",
    "Sign in to a supported AI coding tool, then refresh.": "Entre em uma ferramenta de IA compatível e atualize.",
    "No tools are tracked": "Nenhuma ferramenta acompanhada",
    "Choose the tools to track in the widget's settings.": "Escolha as ferramentas nas configurações do widget.",
    "Configure…": "Configurar…",
    "Line charts show the last:": "Gráficos de linha mostram os últimos:",
    "Updated %1": "Atualizado às %1",
    "Every %1": "A cada %1",
    "No readings in this period yet.": "Ainda não há leituras neste período.",
    "now": "agora",
    "Showing the last reading. %1": "Mostrando a última leitura. %1",
    "No usage limits reported for this account.": "Nenhum limite de uso informado para esta conta.",
    "Credits": "Créditos",
    "Extra usage": "Uso extra",
    "Resets": "Renovações",
    "next expires in %1": "a próxima expira em %1",
    "%1 of %2": "%1 de %2",
    "spent": "gastos",
    "left": "restante",
    "Banked usage-limit resets. Redeem them in the provider's own app.": "Renovações de limite guardadas. Resgate-as no aplicativo do próprio provedor.",
    "Expires %1": "Expira em %1",
    "Resets in %1": "Renova em %1",
    "Resetting…": "Renovando…",
    "Runs out in %1": "Acaba em %1",
    "Runs out soon": "Acaba em breve",
    "used": "usado",
    "At its pace since this window started, it runs out before it resets.": "No ritmo desde o início deste período, acaba antes de renovar.",
    "Every minute": "A cada minuto",
    "Every 5 minutes": "A cada 5 minutos",
    "Every 15 minutes": "A cada 15 minutos",
    "Every 30 minutes": "A cada 30 minutos",
    "Every hour": "A cada hora",
    "Numbers": "Números",
    "Numbers and bars": "Números e barras",
    "Numbers and rings": "Números e anéis",
    "Numbers, bars, and chart": "Números, barras e gráfico",
    "Chart": "Gráfico",
    "Off": "Desativado",
    "Checking…": "Verificando…",
    "No key found": "Nenhuma chave encontrada",
    "Not installed": "Não instalado",
    "Waiting for usage": "Aguardando leitura",
    "Connected · %1": "Conectado · %1",
    "Connected": "Conectado",
    "Showing the last reading": "Mostrando a última leitura",
    "Not logged in": "Sem login",
    "Rate limited": "Limite de consultas atingido",
    "Temporarily unavailable": "Temporariamente indisponível",
    "Version %1 is available.": "A versão %1 está disponível.",
    "AI Stamina is up to date.": "O AI Stamina está atualizado.",
    "Could not check for updates.": "Não foi possível verificar atualizações.",
    "Language:": "Idioma:",
    "Automatic": "Automático",
    "Show:": "Mostrar:",
    "How much is left": "Quanto resta",
    "How much is used": "Quanto foi usado",
    "Panel style:": "Estilo do painel:",
    "Line chart:": "Gráfico de linha:",
    "Keep a history and chart it in the popup": "Guardar um histórico e mostrá-lo na janela do widget",
    "X axis:": "Eixo X:",
    "Names:": "Nomes:",
    "Show each tool's name beside its icon": "Mostrar o nome de cada ferramenta ao lado do ícone",
    "Session:": "Sessão:",
    "Show the time until the session resets, below the name": "Mostrar o tempo até a sessão renovar, abaixo do nome",
    "Icon position:": "Posição do ícone:",
    "Left of the chart": "À esquerda do gráfico",
    "Right of the chart": "À direita do gráfico",
    "Above the chart": "Acima do gráfico",
    "Below the chart": "Abaixo do gráfico",
    "Panel chart:": "Gráfico do painel:",
    "Chart width:": "Largura do gráfico:",
    "%1 px": "%1 px",
    "Chart height:": "Altura do gráfico:",
    "%1% of the panel": "%1% do painel",
    "Peaks show when a limit was being used; the busiest moment fills the height. The blue layer shows how much is left or used, from 0 to 100%.": "Os picos mostram quando o limite estava sendo usado; o momento de maior uso ocupa toda a altura. A camada azul mostra quanto resta ou quanto foi usado, de 0 a 100%.",
    "%1 min": "%1 min",
    "Saves the percentages of the last 7 days on this computer. Turning it off deletes them.": "Salva os percentuais dos últimos 7 dias neste computador. Desativar apaga esses dados.",
    "Refresh:": "Atualização:",
    "Sharing:": "Compartilhamento:",
    "Share with other apps": "Compartilhar com outros aplicativos",
    "Saves your limits to ~/.local/state/ai-usage/usage.json after every refresh, so terminals and other apps can show them. It never holds a sign-in token.": "Salva seus limites em ~/.local/state/ai-usage/usage.json a cada atualização, para que terminais e outros aplicativos possam mostrá-los. O arquivo nunca contém credenciais de acesso.",
    "Startup:": "Inicialização:",
    "Starts with Plasma while the widget stays on a panel.": "Inicia com o Plasma enquanto o widget estiver em um painel.",
    "Tools": "Ferramentas",
    "Track the tools you use, pick what the panel shows, and drag to set their order.": "Acompanhe as ferramentas que você usa, escolha o que aparece no painel e arraste para definir a ordem.",
    "Check Again": "Verificar novamente",
    "Press Alt+Up or Alt+Down to change the order.": "Pressione Alt+Seta para cima ou Alt+Seta para baixo para mudar a ordem.",
    "Drag to reorder": "Arraste para reordenar",
    "Track": "Acompanhar",
    "Panel": "Painel",
    "Show %1 in the panel": "Mostrar %1 no painel",
    "This account doesn't report %1 right now.": "Esta conta não informa %1 no momento.",
    "AI Stamina for KDE %1": "AI Stamina for KDE %1",
    "Reads the logins your tools already saved on this computer and asks only each provider's own usage endpoint. No account or analytics.": "Lê os logins que suas ferramentas já salvaram neste computador e consulta somente o serviço de uso de cada provedor. Sem conta nem coleta de dados.",
    "Check for Updates": "Verificar atualizações",
    "Source Code": "Código-fonte",
    "Remove Widget…": "Remover widget…",
    "Remove AI Stamina?": "Remover o AI Stamina?",
    "This removes the widget from the panel. Your tools' logins are not changed.": "Isto remove o widget do painel. Os logins das suas ferramentas não são alterados.",
    "%1d %2h": "%1d %2h",
    "%1d": "%1d",
    "%1h %2m": "%1h %2min",
    "%1m": "%1min",
    "Retry in %1.": "Nova tentativa em %1.",
    "Ready to retry.": "Pronto para tentar de novo.",
    "Could not read the helper's output.": "Não foi possível ler a saída do programa auxiliar.",
    "The helper exited with code %1.": "O programa auxiliar terminou com o código %1.",
    "Error: %1": "Erro: %1",
    "Loading…": "Carregando…",
    "No panel metrics selected.": "Nenhum limite selecionado para o painel.",
    "(runs out before it resets)": "(acaba antes de renovar)",
    "(last reading)": "(última leitura)",
    "Update Available…": "Atualização disponível…",
    "Session": "Sessão",
    "Weekly": "Semanal",
    "Daily": "Diário",
    "Sonnet": "Sonnet",
    "Fable": "Fable",
    "Extra Usage": "Uso extra",
    "Spark": "Spark",
    "Spark Weekly": "Spark semanal",
    "Total Usage": "Uso total",
    "Auto Usage": "Uso do Auto",
    "API Usage": "Uso da API",
    "Argon Weekly": "Argon semanal",
    "Claude": "Claude",
    "Claude Weekly": "Claude semanal",
    "Chat": "Chat",
    "Completions": "Sugestões de código",
    "Free Trial": "Teste grátis",
    "Web Searches": "Buscas na web"
}

// Keyed by "singular|plural". Portuguese counts 0 as singular.
const PLURALS = {
    "%1 hour|%1 hours": ["%1 hora", "%1 horas"],
    "%1 minute|%1 minutes": ["%1 minuto", "%1 minutos"],
    "%1 available|%1 available": ["%1 disponível", "%1 disponíveis"],
    "%1 credit|%1 credits": ["%1 crédito", "%1 créditos"],
    "%1 reset without a known expiration|%1 resets without a known expiration": ["%1 renovação sem data de expiração conhecida", "%1 renovações sem data de expiração conhecida"]
}

// The panel's tiny labels. "Sm" keeps weekly apart from the session's "S".
const SHORT_LABELS = {
    "S": "S",
    "W": "Sm",
    "D": "D",
    "So": "So",
    "F": "F",
    "E": "E",
    "R": "R",
    "Sp": "Sp",
    "SpW": "SpSm",
    "C": "C",
    "T": "T",
    "A": "A",
    "API": "API",
    "ArW": "ArSm",
    "Cl": "Cl",
    "ClW": "ClSm",
    "Ch": "Ch",
    "Co": "Sg",
    "FT": "TG",
    "WS": "BW"
}

// The helper prints its messages in English; the first pattern that fits wins,
// so the specific ones come first.
const HELPER_MESSAGES = {
    "Not logged in. Run `%1` to authenticate.": "Sem login. Execute `%1` para entrar.",
    "Not logged in. Run `%1`.": "Sem login. Execute `%1`.",
    "Not logged in. Sign in through %1.": "Sem login. Entre pelo %1.",
    "Not logged in. Sign in to GitHub Copilot or run `%1`.": "Sem login. Entre no GitHub Copilot ou execute `%1`.",
    "Re-login for live usage. Run `%1` and sign in again.": "É preciso entrar de novo para ler o uso. Execute `%1` e faça login.",
    "Token expired. Run `%1` to log in again.": "Token expirado. Execute `%1` para entrar de novo.",
    "Token conflict. Run `%1` to log in again.": "Conflito de token. Execute `%1` para entrar de novo.",
    "Token revoked. Run `%1` to log in again.": "Token revogado. Execute `%1` para entrar de novo.",
    "Session expired. Run `%1` to log in again.": "Sessão expirada. Execute `%1` para entrar de novo.",
    "GitHub token expired. Run `%1` again.": "Token do GitHub expirado. Execute `%1` de novo.",
    "%1 session expired. Run `%2`.": "Sessão do %1 expirada. Execute `%2`.",
    "%1 session expired. Sign in through %2.": "Sessão do %1 expirada. Entre pelo %2.",
    "%1 session expired. Sign in again.": "Sessão do %1 expirada. Entre de novo.",
    "%1 needs you to sign in again. Open %2 or run `%3`.": "O %1 precisa que você entre de novo. Abra o %2 ou execute `%3`.",
    "%1's session needs renewing. Open %2 or run `%3`.": "A sessão do %1 precisa ser renovada. Abra o %2 ou execute `%3`.",
    "%1's editor login is encrypted. Sign in to the Cursor CLI with `%2`.": "O login do editor %1 é criptografado. Entre na CLI do Cursor com `%2`.",
    "%1's login changed while refreshing. Try again.": "O login do %1 mudou durante a atualização. Tente de novo.",
    "%1 login changed during refresh. Refresh again.": "O login do %1 mudou durante a atualização. Atualize de novo.",
    "%1's refreshed login could not be saved.": "Não foi possível salvar o login renovado do %1.",
    "%1 session could not be saved.": "Não foi possível salvar a sessão do %1.",
    "%1 credentials could not be updated.": "Não foi possível atualizar as credenciais do %1.",
    "%1 could not refresh its session.": "O %1 não conseguiu renovar a sessão.",
    "%1 could not renew its session.": "O %1 não conseguiu renovar a sessão.",
    "This Claude organization doesn't allow OAuth sign-ins, so its usage can't be read.": "Esta organização do Claude não permite login por OAuth, então o uso não pode ser lido.",
    "Google doesn't share this account's quota. Open Antigravity or `%1` to read it.": "O Google não informa a cota desta conta. Abra o Antigravity ou o `%1` para lê-la.",
    "Usage not available for API key.": "O uso não está disponível para chave de API.",
    "Command Code rejected its login. Run `%1`.": "O Command Code recusou o login. Execute `%1`.",
    "%1 rejected the API key.": "O %1 recusou a chave de API.",
    "Kiro rejected KIRO_API_KEY. Check the key.": "O Kiro recusou a KIRO_API_KEY. Confira a chave.",
    "No Token Harbor key found. Run `%1`.": "Nenhuma chave do Token Harbor encontrada. Execute `%1`.",
    "No GLM Coding Plan key found in Claude Code or OpenCode.": "Nenhuma chave do GLM Coding Plan encontrada no Claude Code ou no OpenCode.",
    "No active GLM Coding Plan on this Z.ai key.": "Esta chave da Z.ai não tem um GLM Coding Plan ativo.",
    "No active Cursor subscription.": "Nenhuma assinatura ativa do Cursor.",
    "Verify your Token Harbor email to read its usage.": "Confirme seu e-mail no Token Harbor para ler o uso.",
    "This GitHub account has no Copilot access.": "Esta conta do GitHub não tem acesso ao Copilot.",
    "Grok team accounts have no personal quota.": "Contas de equipe do Grok não têm cota pessoal.",
    "%1 weekly quota is unavailable for this account.": "A cota semanal do %1 não está disponível para esta conta.",
    "%1 usage data is unavailable for this account.": "Os dados de uso do %1 não estão disponíveis para esta conta.",
    "%1 quota data is unavailable.": "Os dados de cota do %1 não estão disponíveis.",
    "%1 usage is unavailable.": "O uso do %1 não está disponível.",
    "%1 is rate limited. Try again later.": "O %1 limitou as consultas. Tente mais tarde.",
    "Update check failed (%1).": "A verificação de atualizações falhou (%1).",
    "Update check could not reach GitHub.": "A verificação de atualizações não conseguiu acessar o GitHub.",
    "GitHub returned an invalid release version.": "O GitHub retornou um número de versão inválido.",
    "GitHub returned an invalid release.": "O GitHub retornou uma versão inválida.",
    "%1 usage request failed (%2).": "A consulta de uso do %1 falhou (%2).",
    "%1 token refresh failed (%2).": "A renovação do token do %1 falhou (%2).",
    "%1 returned unreadable usage data.": "O %1 retornou dados de uso ilegíveis.",
    "%1 returned an invalid refreshed token.": "O %1 retornou um token renovado inválido.",
    "%1 quota response changed.": "A resposta de cota do %1 mudou de formato.",
    "%1 usage response changed.": "A resposta de uso do %1 mudou de formato.",
    "%1 could not be reached.": "Não foi possível acessar o %1.",
    "%1 could not be refreshed.": "Não foi possível atualizar o %1."
}

// "en" or "pt_BR" for the Language setting. `systemLanguages` are the desktop's.
function resolved(setting, systemLanguages) {
    if (setting === "en" || setting === "pt_BR")
        return setting
    const first = systemLanguages && systemLanguages.length > 0 ? String(systemLanguages[0]) : ""
    return first.toLowerCase().indexOf("pt") === 0 ? "pt_BR" : "en"
}

function filled(message, args) {
    return message.replace(/%([1-9])/g, (placeholder, number) =>
        Number(number) <= args.length ? String(args[Number(number) - 1]) : placeholder)
}

function text(language, message, args) {
    const translated = language === "pt_BR" ? TEXTS[message] : undefined
    return filled(translated === undefined ? message : translated, args || [])
}

// Counted by the first argument, as in i18np.
function plural(language, singular, plural, args) {
    const count = Number(args[0])
    const translated = language === "pt_BR" ? PLURALS[singular + "|" + plural] : undefined
    if (translated)
        return filled(translated[count === 0 || count === 1 ? 0 : 1], args)
    return filled(count === 1 ? singular : plural, args)
}

function shortLabel(language, label) {
    const translated = language === "pt_BR" ? SHORT_LABELS[label] : undefined
    return translated === undefined ? label : translated
}

let helperPatterns = null

function helperMessage(language, message) {
    if (language !== "pt_BR" || !message)
        return message
    if (helperPatterns === null) {
        helperPatterns = Object.keys(HELPER_MESSAGES).map(key => ({
            expression: new RegExp("^" + key.replace(/[.*+?^${}()|[\]\\]/g, "\\$&").replace(/%[1-9]/g, "(.+?)") + "$"),
            translated: HELPER_MESSAGES[key]
        }))
    }
    for (const pattern of helperPatterns) {
        const match = pattern.expression.exec(message)
        if (match)
            return filled(pattern.translated, match.slice(1))
    }
    return message
}
