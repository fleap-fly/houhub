<h1 align="center">
  <a href="https://docs.houhub.app"><img src="../../public/icon.svg" alt="HouHub logo" width="64" align="absmiddle" /></a> HouHub
</h1>

<p align="center">
  <a href="https://github.com/fleap-fly/houhub"><img src="https://img.shields.io/github/stars/fleap-fly/houhub?style=flat&color=e91e63" alt="GitHub stars" /></a>
  <a href="https://github.com/fleap-fly/houhub/releases/latest"><img src="https://img.shields.io/github/v/release/fleap-fly/houhub?style=flat&color=e91e63" alt="Latest release" /></a>
  <a href="https://github.com/fleap-fly/houhub/releases"><img src="https://img.shields.io/github/downloads/fleap-fly/houhub/total?style=flat&color=e91e63" alt="Total downloads" /></a>
  <a href="../../LICENSE"><img src="https://img.shields.io/github/license/fleap-fly/houhub?style=flat&color=e91e63" alt="License" /></a>
  <a href="https://docs.houhub.app"><img src="https://img.shields.io/badge/docs-docs.houhub.app-3451b2?style=flat" alt="Documentation" /></a>
  <a href="https://docs.houhub.app/getting-started/installation"><img src="https://img.shields.io/badge/macOS%20%7C%20Windows%20%7C%20Linux%20%7C%20Docker%20%7C%20iOS%20%7C%20Android-03a9f4?style=flat" alt="Platforms: macOS, Windows, Linux, Docker, iOS, Android" /></a>
</p>

<p align="center">
  <sub><a href="../../README.md">English</a> · <a href="./README.zh-CN.md">简体中文</a> · <a href="./README.zh-TW.md">繁體中文</a> · <a href="./README.ja.md">日本語</a> · <a href="./README.ko.md">한국어</a> · <strong>Español</strong> · <a href="./README.de.md">Deutsch</a> · <a href="./README.fr.md">Français</a> · <a href="./README.pt.md">Português</a> · <a href="./README.ar.md">العربية</a></sub>
</p>

<p align="center">
  <strong>El espacio de trabajo de programación multiagente.</strong><br/>
  Ejecuta todos los agentes de programación con IA en un mismo lugar y deja que trabajen juntos.
</p>

<h3 align="center"><a href="https://github.com/fleap-fly/houhub/releases/latest"><ins>Descargar HouHub</ins></a> · <a href="https://docs.houhub.app"><ins>Documentación</ins></a></h3>

<p align="center">
  <picture>
    <source media="(prefers-color-scheme: dark)" srcset="../images/workspace-dark.png" />
    <img src="../images/workspace-light.png" alt="El espacio de trabajo de HouHub: una conversación con un agente junto a sus diffs en vivo y los archivos del proyecto" width="960" />
  </picture>
</p>

<table>
  <tr>
    <td width="50%" valign="top">🧩 <strong>Una interfaz para todos los agentes</strong><br/>Veintiún agentes integrados, y cualquier agente compatible con ACP puede sumarse: todos se presentan como la misma conversación estructurada, no como una terminal.</td>
    <td width="50%" valign="top">🔎 <strong>Sesiones que viajan</strong><br/>Importa, busca y retoma el historial que cada agente guarda en disco, y luego pásaselo a otro agente.</td>
  </tr>
  <tr>
    <td width="50%" valign="top">🤝 <strong>Agentes que trabajan juntos</strong><br/>Delega en otros agentes con una <code>@</code> o pon en cola tareas pendientes que se ejecutan sin supervisión en sus propios worktrees.</td>
    <td width="50%" valign="top">🌍 <strong>Allí donde trabajes</strong><br/>App de escritorio, servidor autoalojado o Docker, iPhone, iPad y Android, además de Telegram, Lark o WeChat.</td>
  </tr>
</table>

## ✨ Características

<table>
<tr>
<td width="50%" valign="middle">

### Asistentes personales

Asistentes con su propia personalidad y memoria. Chatea con ellos o menciónalos con `@` en cualquier conversación; reparten trabajo y lo siguen hasta el PR.

[Documentación →](https://docs.houhub.app/guide/assistants) · [Preferencias →](https://docs.houhub.app/guide/assistant-preferences)

</td>
<td width="50%" valign="middle">

- **Reparten trabajo** y revisan los resultados
- **Vigilan los pull requests** y transmiten las revisiones
- **Responden por ti** a las preguntas de los agentes
- **Te mantienen al día** con un resumen matutino

</td>
</tr>
<tr>
<td width="50%" valign="middle">

### Una interfaz para todos los agentes

21 agentes y cualquier agente ACP, con tarjetas de herramientas, diffs y respuestas interactivas.

[Documentación →](https://docs.houhub.app/guide/supported-agents) · [Agentes personalizados →](https://docs.houhub.app/guide/custom-agents) · [Renderizado de UI →](https://docs.houhub.app/guide/skills#cards-tables-and-charts-in-replies)

</td>
<td width="50%">
<picture>
  <source media="(prefers-color-scheme: dark)" srcset="../images/features/agents-dark.gif" />
  <img src="../images/features/agents-light.gif" alt="Una interfaz para todos los agentes" width="100%" />
</picture>
</td>
</tr>
<tr>
<td width="50%" valign="middle">

### Cada sesión, al alcance de una búsqueda

Importa, busca y retoma sesiones. Compártelas con otros agentes usando `@` y organízalas con etiquetas.

[Documentación →](https://docs.houhub.app/guide/aggregation) · [Etiquetas →](https://docs.houhub.app/guide/workspace#tag-conversations)

</td>
<td width="50%">
<picture>
  <source media="(prefers-color-scheme: dark)" srcset="../images/features/sessions-dark.gif" />
  <img src="../images/features/sessions-light.gif" alt="Cada sesión, al alcance de una búsqueda" width="100%" />
</picture>
</td>
</tr>
<tr>
<td width="50%" valign="middle">

### Colaboración multiagente

Delega con `@`. Los agentes trabajan en paralelo y muestran su progreso en tu conversación.

[Documentación →](https://docs.houhub.app/guide/multi-agent)

</td>
<td width="50%">
<picture>
  <source media="(prefers-color-scheme: dark)" srcset="../images/features/multi-agent-dark.gif" />
  <img src="../images/features/multi-agent-light.gif" alt="Colaboración multiagente" width="100%" />
</picture>
</td>
</tr>
<tr>
<td width="50%" valign="middle">

### Tareas pendientes que se ejecutan sin supervisión

Programa tareas en worktrees propios. Los agentes hacen el trabajo; tú revisas y apruebas los cambios.

[Documentación →](https://docs.houhub.app/guide/tasks) · [Procesamiento automático →](https://docs.houhub.app/guide/repository#let-it-pick-items-up-by-itself)

</td>
<td width="50%">
<picture>
  <source media="(prefers-color-scheme: dark)" srcset="../images/features/todos-dark.gif" />
  <img src="../images/features/todos-light.gif" alt="Tareas pendientes que se ejecutan sin supervisión" width="100%" />
</picture>
</td>
</tr>
<tr>
<td width="50%" valign="middle">

### Lienzo infinito

Organiza chats, archivos, terminales y notas en un lienzo infinito. Todos tus agentes a la vista.

[Documentación →](https://docs.houhub.app/guide/canvas)

</td>
<td width="50%">
<picture>
  <source media="(prefers-color-scheme: dark)" srcset="../images/features/canvas-dark.gif" />
  <img src="../images/features/canvas-light.gif" alt="Lienzo infinito" width="100%" />
</picture>
</td>
</tr>
<tr>
<td width="50%" valign="middle">

### Escritorio, servidor, móvil y chat

Escritorio, servidor, Docker o móvil. Habla con tus agentes también por Telegram, Lark y WeChat.

[Documentación →](https://docs.houhub.app/getting-started/deployment) · [Espacios de trabajo remotos →](https://docs.houhub.app/guide/workspace#desktop-and-browser) · [Apps móviles →](https://docs.houhub.app/getting-started/installation#mobile-apps) · [Canales de chat →](https://docs.houhub.app/guide/chat-channels)

</td>
<td width="50%">
<picture>
  <source media="(prefers-color-scheme: dark)" srcset="../images/features/anywhere-dark.gif" />
  <img src="../images/features/anywhere-light.gif" alt="Escritorio, servidor, móvil y chat" width="100%" />
</picture>
</td>
</tr>
<tr>
<td width="50%" valign="middle">

### Documentos de Office e investigación

Crea archivos Office con vista previa y abre PDF. Las skills de investigación funcionan con cualquier agente.

[Documentación →](https://docs.houhub.app/guide/office) · [Investigación →](https://docs.houhub.app/guide/research)

</td>
<td width="50%">
<picture>
  <source media="(prefers-color-scheme: dark)" srcset="../images/features/office-dark.gif" />
  <img src="../images/features/office-light.gif" alt="Documentos de Office e investigación" width="100%" />
</picture>
</td>
</tr>
<tr>
<td width="50%" valign="middle">

### Navegador y Uso del ordenador

Comparte páginas y errores del navegador de escritorio. Uso del ordenador (preliminar) opera ventanas compartidas.

[Documentación →](https://docs.houhub.app/guide/browser) · [Uso del ordenador →](https://docs.houhub.app/guide/computer-use)

</td>
<td width="50%">
<picture>
  <source media="(prefers-color-scheme: dark)" srcset="../images/features/browser-dark.gif" />
  <img src="../images/features/browser-light.gif" alt="Navegador y Uso del ordenador" width="100%" />
</picture>
</td>
</tr>
<tr>
<td width="50%" valign="middle">

### Línea de comandos y CI

`houhub-cli` conecta scripts y CI con un HouHub en marcha y emite respuestas o eventos JSON.

[Documentación →](https://docs.houhub.app/guide/command-line)

</td>
<td width="50%" valign="middle">

```bash
houhub-cli -a codex \
  -p "Review the latest commit"

git diff | houhub-cli -a codex \
  -p "Review this diff"
```

</td>
</tr>
<tr>
<td width="50%" valign="middle">

### Extensiones

Añade paneles, comandos, temas y hooks a HouHub, o da nuevas herramientas a los agentes. Instálalas desde el centro de extensiones, npm o GitHub.

[Documentación →](https://docs.houhub.app/guide/extensions) · [Escribir una →](https://docs.houhub.app/reference/extensions/) · [Que la escriba un agente →](https://docs.houhub.app/reference/extensions/#let-an-agent-write-it)

</td>
<td width="50%" valign="middle">

```bash
houhub-cli extension init my-board \
  --template panel --id acme.my-board
cd my-board
npm install && npm run build
houhub-cli extension dev dist
```

</td>
</tr>
</table>

**También incluye:**

- **[El ciclo de ingeniería completo](https://docs.houhub.app/guide/workspace)** — editor de código, diffs en vivo, [Git y worktrees](https://docs.houhub.app/guide/git), editor de fusión de tres paneles, terminales y vistas divididas
- **[Panel del repositorio](https://docs.houhub.app/guide/repository)** — incidencias, pull requests, comprobaciones y fusiones de GitHub, GitLab, Gitea y Forgejo; cualquier incidencia o PR puede convertirse en una tarea pendiente
- **[Automatizaciones](https://docs.houhub.app/guide/automations)** — guarda un compositor ya configurado y ejecútalo sin interfaz, con una programación cron o bajo demanda
- **[Conexiones](https://docs.houhub.app/guide/connections)** — reúne en una sola lista ordenada los inicios de sesión de un agente y las claves de proveedores de modelos, elige cuál usar dentro de una conversación y decide qué pasa cuando una se agota
- **[Cambiar de agente](https://docs.houhub.app/guide/conversations#switch-agent)** — pasa una conversación a otro agente: responde a tu próximo mensaje y sabe lo que se dijo antes
- **[Uso de tokens](https://docs.houhub.app/guide/token-usage)** — tendencias, tasa de aciertos de caché, un mapa de calor de actividad, el uso por carpeta, agente, modelo y sesión, y lo que costaría a precios de lista de la API
- **[Bifurcar y reconducir](https://docs.houhub.app/guide/workspace#follow-along-%E2%80%94-the-conversation)** — en los agentes que lo admiten, bifurca una conversación desde una respuesta terminada o inserta un mensaje en un turno que sigue en curso
- **[Habilidades](https://docs.houhub.app/guide/skills) y [MCP](https://docs.houhub.app/guide/mcp)** — paquetes de habilidades por agente, un escaneo de servidores MCP locales y búsqueda e instalación desde el registro
- **[Inicializador de proyecto](https://docs.houhub.app/guide/project-boot)** — genera la estructura inicial de un proyecto nuevo de forma visual, con vista previa en vivo
- **[Notificaciones](https://docs.houhub.app/reference/settings/general#desktop-notifications)** — notificaciones de escritorio, sonidos y un botón de la barra de tareas que parpadea o un icono del Dock que rebota cuando termina un turno o un agente te necesita
- **[Hazlo tuyo](https://docs.houhub.app/reference/settings/appearance)** — doce temas que puedes recolorear token a token, fondos de pantalla, radio de las esquinas, ancho del chat, CSS personalizado y una mascota de escritorio, con la interfaz en cualquiera de sus diez idiomas
- **[Copia de seguridad y sincronización](https://docs.houhub.app/reference/settings/system#backup-restore)** — copias de seguridad cifradas y sincronización de la configuración entre máquinas mediante un archivo o tu propio servidor WebDAV
- **[Esquema de URL](../../docs/url-scheme.md)** — `houhub://session/<id>` abre una conversación desde otra app (escritorio)
- **Y más** — casi todas las versiones añaden algo; las [notas de versión](https://github.com/fleap-fly/houhub/releases) recogen la lista completa

## 🤖 Agentes compatibles

HouHub ejecuta Claude Code, Codex, Pi, OpenCode y ZCode mediante sus propios programas y se comunica con los demás agentes mediante el [Agent Client Protocol](https://agentclientprotocol.com), así que todos reciben la misma interfaz estructurada. Veintiuno vienen integrados, y HouHub instala, fija la versión y actualiza la mayoría de ellos por ti:

<p>
  <a href="https://www.anthropic.com/claude-code"><kbd><img src="../images/agents/claude-code.svg" alt="" width="16" valign="middle" /> Claude Code</kbd></a> &nbsp;
  <a href="https://github.com/openai/codex"><kbd><img src="../images/agents/codex.svg" alt="" width="16" valign="middle" /> Codex</kbd></a> &nbsp;
  <a href="https://github.com/google-gemini/gemini-cli"><kbd><img src="../images/agents/gemini-cli.svg" alt="" width="16" valign="middle" /> Gemini CLI</kbd></a> &nbsp;
  <a href="https://openclaw.ai"><kbd><img src="../images/agents/openclaw.svg" alt="" width="16" valign="middle" /> OpenClaw</kbd></a> &nbsp;
  <a href="https://opencode.ai"><kbd><picture><source media="(prefers-color-scheme: dark)" srcset="../images/agents/opencode-dark.svg" /><img src="../images/agents/opencode.svg" alt="" width="16" valign="middle" /></picture> OpenCode</kbd></a> &nbsp;
  <a href="https://cline.bot"><kbd><picture><source media="(prefers-color-scheme: dark)" srcset="../images/agents/cline-dark.svg" /><img src="../images/agents/cline.svg" alt="" width="16" valign="middle" /></picture> Cline</kbd></a> &nbsp;
  <a href="https://hermes-agent.nousresearch.com"><kbd><picture><source media="(prefers-color-scheme: dark)" srcset="../images/agents/hermes-agent-dark.svg" /><img src="../images/agents/hermes-agent.svg" alt="" width="16" valign="middle" /></picture> Hermes Agent</kbd></a> &nbsp;
  <a href="https://www.codebuddy.ai"><kbd><picture><source media="(prefers-color-scheme: dark)" srcset="../images/agents/codebuddy-dark.svg" /><img src="../images/agents/codebuddy.svg" alt="" width="16" valign="middle" /></picture> CodeBuddy</kbd></a> &nbsp;
  <a href="https://www.kimi.com/code"><kbd><img src="../images/agents/kimi-code.svg" alt="" width="16" valign="middle" /> Kimi Code</kbd></a> &nbsp;
  <a href="../agents/minimax-code.md"><kbd><img src="../images/agents/minimax-code.svg" alt="" width="16" valign="middle" /> MiniMax Code</kbd></a> &nbsp;
  <a href="https://pi.dev"><kbd><img src="../images/agents/pi.svg" alt="" width="16" valign="middle" /> Pi</kbd></a> &nbsp;
  <a href="https://x.ai/cli"><kbd><picture><source media="(prefers-color-scheme: dark)" srcset="../images/agents/grok-dark.svg" /><img src="../images/agents/grok.svg" alt="" width="16" valign="middle" /></picture> Grok</kbd></a> &nbsp;
  <a href="https://cursor.com/cli"><kbd><picture><source media="(prefers-color-scheme: dark)" srcset="../images/agents/cursor-dark.svg" /><img src="../images/agents/cursor.svg" alt="" width="16" valign="middle" /></picture> Cursor</kbd></a> &nbsp;
  <a href="https://deepseek-harness.github.io/deepseek-harness/"><kbd><img src="../images/agents/deepseek-harness.svg" alt="" width="16" valign="middle" /> DeepSeek Harness</kbd></a> &nbsp;
  <a href="https://qoder.com"><kbd><picture><source media="(prefers-color-scheme: dark)" srcset="../images/agents/qoder-dark.svg" /><img src="../images/agents/qoder.svg" alt="" width="16" valign="middle" /></picture> Qoder</kbd></a> &nbsp;
  <a href="https://antigravity.google"><kbd><picture><source media="(prefers-color-scheme: dark)" srcset="../images/agents/google-antigravity-dark.svg" /><img src="../images/agents/google-antigravity.svg" alt="" width="16" valign="middle" /></picture> Google Antigravity</kbd></a> &nbsp;
  <a href="https://kiro.dev/cli/"><kbd><img src="../images/agents/kiro.svg" alt="" width="16" valign="middle" /> Kiro CLI</kbd></a> &nbsp;
  <a href="../agents/zcode.md"><kbd><img src="../images/agents/zcode.svg" alt="" width="16" valign="middle" /> ZCode</kbd></a> &nbsp;
  <a href="https://docs.trae.cn/cli_about-trae-code-cli-2"><kbd><img src="../images/agents/trae.svg" alt="" width="16" valign="middle" /> TRAE CLI</kbd></a> &nbsp;
  <a href="https://commandcode.ai"><kbd><img src="../images/agents/command-code.svg" alt="" width="16" valign="middle" /> Command Code</kbd></a> &nbsp;
  <a href="https://github.com/github/copilot-cli"><kbd><picture><source media="(prefers-color-scheme: dark)" srcset="../images/agents/github-copilot-dark.svg" /><img src="../images/agents/github-copilot.svg" alt="" width="16" valign="middle" /></picture> GitHub Copilot</kbd></a> &nbsp;
  <a href="https://docs.houhub.app/guide/custom-agents"><kbd>+ cualquier agente ACP</kbd></a>
</p>

¿No está en la lista? Elige cualquier agente del registro público de ACP o pega su JSON de distribución: HouHub lo instala, comprueba que puede arrancar y lo trata como uno integrado. Los requisitos de ejecución de cada agente y dónde guarda sus sesiones están en [Agentes compatibles](https://docs.houhub.app/guide/supported-agents).

## 📦 Instalación

**Escritorio** — los instaladores para macOS, Windows y Linux están en [Releases](https://github.com/fleap-fly/houhub/releases/latest); los pasos de puesta en marcha, en [Instalación](https://docs.houhub.app/getting-started/installation).

**Servidor** — ejecuta HouHub sin interfaz y accede desde cualquier navegador. En Linux o macOS:

```bash
curl -fsSL https://raw.githubusercontent.com/fleap-fly/houhub/main/install.sh | bash
HOUHUB_STATIC_DIR=/usr/local/share/houhub/web houhub-server
```

En Windows, con PowerShell:

```powershell
irm https://raw.githubusercontent.com/fleap-fly/houhub/main/install.ps1 | iex
$env:HOUHUB_STATIC_DIR="$env:LOCALAPPDATA\houhub-server\web"; houhub-server
```

**Docker** — el mismo servidor, en un solo contenedor:

```bash
docker run -d -p 3080:3080 -v houhub-data:/data -v houhub-home:/root ghcr.io/fleap-fly/houhub:latest
```

En ambos casos, abre `http://<host>:3080` en un navegador e introduce el token de acceso que el servidor muestra al arrancar (en el contenedor, lo ves con `docker logs`), o define `HOUHUB_TOKEN` para elegir el tuyo.

**Móvil** — instala la [app de iOS](https://apps.apple.com/app/houhub-client/id6785199071) o el [APK de Android](https://github.com/fleap-fly/houhub/releases?q=mobile-v2&expanded=true) y apúntala al **Servicio Web** de tu app de escritorio o a tu propio `houhub-server`: URL, token y listo. Los pasos de vinculación están en [Apps móviles](https://docs.houhub.app/getting-started/installation#mobile-apps).

Compose, binarios precompilados, compilación desde el código y actualizaciones in situ se cubren en [Despliegue](https://docs.houhub.app/getting-started/deployment); las variables de entorno, en [Configuración](https://docs.houhub.app/getting-started/configuration).

## 👥 Comunidad y soporte

- **WeChat** — escanea el código QR para unirte a nuestro grupo de debates, comentarios y novedades:

  <picture>
    <source media="(prefers-color-scheme: dark)" srcset="../images/weixin-dark.jpg" />
    <img src="../images/weixin-light.jpg" alt="WeChat" width="200" />
  </picture>

- **Incidencias** — ¿has encontrado un error o echas en falta una función? [Abre una incidencia](https://github.com/fleap-fly/houhub/issues).
- **Privacidad** — local por defecto: el análisis, el almacenamiento y las operaciones sobre proyectos se quedan en tu máquina, y los modos web y servidor están protegidos con autenticación por token. Más detalles en [Privacidad y seguridad](https://docs.houhub.app/reference/privacy).
- **LinuxDO** — gracias a la comunidad de [LinuxDO](https://linux.do) por su apoyo.
- **Apóyanos** — [dale una estrella al repositorio](https://github.com/fleap-fly/houhub) para seguir su evolución.

## 🤝 Contribuir

Las incidencias y los pull requests son bienvenidos. Para compilar HouHub tú mismo, empieza por [Desarrollo](https://docs.houhub.app/reference/development) y [Arquitectura](https://docs.houhub.app/reference/architecture).

<a href="https://github.com/fleap-fly/houhub/graphs/contributors">
  <img src="https://contrib.rocks/image?repo=fleap-fly/houhub" alt="Colaboradores de HouHub" />
</a>

## ⭐ Historial de estrellas

<a href="https://www.star-history.com/?repos=fleap-fly%2Fhouhub&type=date&releases=&legend=bottom-right">
 <picture>
   <source media="(prefers-color-scheme: dark)" srcset="https://api.star-history.com/chart?repos=fleap-fly/houhub&type=date&theme=dark&legend=bottom-right" />
   <source media="(prefers-color-scheme: light)" srcset="https://api.star-history.com/chart?repos=fleap-fly/houhub&type=date&legend=bottom-right" />
   <img alt="Star History Chart" src="https://api.star-history.com/chart?repos=fleap-fly/houhub&type=date&legend=bottom-right" />
 </picture>
</a>

## 🙏 Agradecimientos

- [Agent Client Protocol](https://agentclientprotocol.com) — el estándar abierto con el que HouHub se conecta a la mayoría de sus agentes
- [Superpowers](https://github.com/obra/superpowers) — impulsa el módulo de habilidades de expertos de HouHub
- [OfficeCLI](https://github.com/iOfficeAI/OfficeCLI) — impulsa el flujo de trabajo de documentos Office de HouHub
- [scientific-agent-skills](https://github.com/K-Dense-AI/scientific-agent-skills) — impulsa las habilidades de Investigación científica de HouHub (subconjunto con licencia MIT)
- [json-render](https://github.com/vercel-labs/json-render) — impulsa las tarjetas, tablas y gráficos del Renderizado de UI de HouHub
- [cua-driver](https://github.com/trycua/cua) — impulsa el Uso del ordenador de HouHub

## 📜 Licencia

Apache-2.0. Consulta [LICENSE](../../LICENSE).
