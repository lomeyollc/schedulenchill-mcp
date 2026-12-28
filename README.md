# Schedule & Chill MCP Server

A hosted [Model Context Protocol](https://modelcontextprotocol.io) server that lets an AI
agent schedule and publish social media posts — **YouTube, TikTok, LinkedIn, Instagram, Facebook Pages,
Bluesky and Mastodon**.

No install, no API key, no glue code. Paste one URL into your MCP client, approve a consent
screen, and the agent gets 24 typed tools.

```
https://schedulenchill.com/mcp-oauth
```

**Free plan available.** X is a paid add-on. Instagram needs a Business or Creator account.
Facebook means a Page you manage, not a personal profile. LinkedIn company pages are not supported.

---

## Connect

| App | How |
|---|---|
| claude.ai | Settings → Connectors → **Add custom connector**, then paste the URL. |
| ChatGPT | [Plugins](https://chatgpt.com/plugins) → **+** → **Add custom MCP server**, then paste the URL. The directory package is in [`packages/chatgpt`](packages/chatgpt). |
| Cursor | This repo is a Cursor plugin: [`.cursor-plugin/plugin.json`](.cursor-plugin/plugin.json) and [`mcp.json`](mcp.json). Or add the URL to your own `mcp.json`. |

Each app opens a browser window once, so you can sign in and approve access.

### Other clients

<details open>
<summary><b>Claude Code</b></summary>

```bash
claude mcp add --transport http schedule-and-chill https://schedulenchill.com/mcp-oauth
```
Then run `/mcp` and approve the browser consent screen.
</details>

<details>
<summary><b>Claude Desktop / ChatGPT / Cursor / VS Code / Zed</b></summary>

Add a remote (HTTP) MCP server with the URL `https://schedulenchill.com/mcp-oauth`.
Each app words it differently — "Add custom connector", "Add MCP server → HTTP", "Add
remote server" — but they all want the same URL. A browser window opens once for consent.
</details>

<details>
<summary><b>Anything that only takes a config file</b></summary>

```json
{
  "mcpServers": {
    "schedule-and-chill": {
      "type": "http",
      "url": "https://schedulenchill.com/mcp-oauth"
    }
  }
}
```
</details>

<details>
<summary><b>API key instead of OAuth</b></summary>

There is a second endpoint for scripts and clients that would rather send a header:

```
https://schedulenchill.com/mcp     Authorization: Bearer YOUR_API_KEY
```

Same tools, same behaviour. Create a key in Settings → API keys.
</details>

You will need a free account at [schedulenchill.com](https://schedulenchill.com) and at
least one connected social channel.

---

## Two transports, one server

| Endpoint | Auth | Use it when |
|---|---|---|
| `/mcp-oauth` | OAuth 2.1 + PKCE, dynamic client registration | Almost always. Nothing to copy or store, and each client is revocable on its own. |
| `/mcp` | Static bearer token | Scripts, CI, anything without a browser. |

Both are streamable HTTP and expose an identical surface: **24 tools, 4 resources, 2 prompts**.

---

## What the agent can do

Full reference with parameters: **[docs/tools.md](docs/tools.md)**.

| Area | Tools |
|---|---|
| Write & schedule | `schedule_post` · `update_post` · `duplicate_post` |
| Read the queue | `list_posts` · `list_scheduled` · `get_post` · `get_queue_slots` |
| Publish & recover | `publish_now` · `retry_post` · `cancel_post` · `delete_post` · `restore_post` |
| Accounts & limits | `get_accounts` · `get_groups` · `get_capabilities` · `get_tiktok_creator_info` · `get_youtube_playlists` |
| Media library | `browse_media` · `upload_media` · `update_media` · `list_asset_vocabulary` |
| Measurement | `get_stats` · `get_analytics` |
| Talk to us | `send_feedback` |

### Three things that will save you a bug report

1. **`schedule_post` requires `when`.** There is no default. Pass `"draft"`, `"now"`,
   `"next_slot"`, or an ISO-8601 timestamp. Publishing is irreversible, so it is never
   assumed — omitting `when` is an error, not a silent publish.
2. **Call `get_capabilities` before sending `platform_options`.** Unknown option keys are
   silently dropped and the call still reports success. A guessed key does not error; it
   publishes with the platform default, which can mean a post you meant to restrict goes
   out public.
3. **Queue slots are computed, not reserved.** `get_queue_slots` shows a human real times,
   but the same slot is returned to every caller until something occupies it. For a single
   post prefer `when="next_slot"` — the server resolves it at write time, so a batch never
   lands on the same minute.

### Reversibility

`cancel_post` and `delete_post` soft-delete, and `restore_post` brings a post back. A post
whose time has passed is restored as a draft rather than re-armed, so restoring never
publishes anything by itself. `publish_now` and `retry_post` send immediately and cannot be
undone — confirm with the human first.

---

## Registry

Published to the [Official MCP Registry](https://registry.modelcontextprotocol.io) as
`com.schedulenchill/mcp`, under a DNS-verified namespace. The manifest is
[`server.json`](server.json) in this repo.

---

## What this repo is

Docs, the registry manifest and the directory packages (ChatGPT in `packages/chatgpt`,
Cursor at the repo root) for a **hosted** server. There is nothing to run locally —
the server is operated by Schedule & Chill, in the same codebase as its REST API, so the
two surfaces do not drift apart. The product source is not open.

Issues and pull requests on the docs are welcome.

## Links

- Product — <https://schedulenchill.com>
- MCP server overview — <https://schedulenchill.com/mcp-server>
- Connect your AI tool — <https://schedulenchill.com/help/developers/mcp/connect>
- REST API docs — <https://schedulenchill.com/help/developers>
- Machine-readable facts — <https://schedulenchill.com/llms.txt>

Built by [Zakir Hossen](https://github.com/devzakir) · Lomeyo, LLC · MIT licensed docs.
