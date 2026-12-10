---
title: "Connect an AI assistant over MCP"
description: "Point Claude, ChatGPT, Codex, Cursor, VS Code, GitHub Copilot CLI, Windsurf, Gemini CLI, Zed, Cline, Goose, Muse, Grok, Grok Bot, or Arcade at https://mcp.blowhorn.ai."
weight: 70
---

Connect an MCP client to Blowhorn's hosted MCP server at
`https://mcp.blowhorn.ai`. `https://mcp.blowhorn.ai/mcp` still works for
setups saved before December 2026, with its own metadata at
`https://mcp.blowhorn.ai/.well-known/oauth-protected-resource/mcp`. The
server is Streamable HTTP. Cloud 1.0.416 and later serve 37 tools: 27
reads and ten writes.

The reads show your queue, uploads, profiles and
workspaces, connections and computers, schedules, approval requests,
activity and plan. The writes save, change or retract content items,
upload an image or video through your Google Drive, create or change
schedules, and pause or stop an organization's scheduled work. The
[MCP server reference](/docs/reference/mcp-server/#the-hosted-gateway)
lists every tool with the scope it needs; `tools/list` shows the
current set. The server also serves the resource
`cloud://account/context` and two prompts, `draft-posts` and
`weekly-results`, and no sampling. Where a tool needs an organization,
pass it as the `organizationId` argument.

Each tool needs its own scope, and the client asks for the scopes when
you sign in: the content and media writes need `content:write`, the
schedule writes `schedule:write`, and the organization pause and stop
`controls:write`. An item the assistant writes stays a draft unless it
is marked ready (`data.approved` true), and the assistant cannot
approve. Approval before publishing is a plan entitlement no plan
includes yet ([Pricing](https://blowhorn.ai/pricing)), so a ready item
is not held and your desktop app posts it on your own schedule.

Once your plan includes it, what the assistant writes waits for a person
([Approve posts an AI app wrote](/docs/how-to/publish/approve-ai-app-posts/)).
No hosted tool publishes, approves, runs anything on demand or reads a
secret. Have the assistant show you a draft before it writes. Send the
`idempotencyKey` argument on `insertContentItem`, and
`expectedFingerprint` from the latest read on an update.

Sign in with OAuth when the client can. A client that supports MCP
OAuth 2.1 needs only the URL. Dynamic client registration and PKCE are
on. The resource is `https://mcp.blowhorn.ai`. The authorization
server is the one advertised in
`https://mcp.blowhorn.ai/.well-known/oauth-protected-resource`. A
client that cannot finish that sign-in sends a Blowhorn API token as
`Authorization: Bearer <token>`. Create the token in
[Get a Blowhorn API token](#get-a-blowhorn-api-token). Put no other
secret in a client config.

What the hosted server is, and how it relates to the desktop app's own
process, is in the [MCP server reference](/docs/reference/mcp-server/).
New to this? Follow [Connect an assistant and read your
queue](/docs/tutorials/first-mcp-connection/) first.

## The server URL

Every client uses the same URL.

```json
{
  "mcpServers": {
    "blowhorn": {
      "type": "http",
      "url": "https://mcp.blowhorn.ai"
    }
  }
}
```

When the client cannot finish OAuth, add the token header:

```json
{
  "mcpServers": {
    "blowhorn": {
      "type": "http",
      "url": "https://mcp.blowhorn.ai",
      "headers": {
        "Authorization": "Bearer <token>"
      }
    }
  }
}
```

Replace `<token>` with the token from
[Get a Blowhorn API token](#get-a-blowhorn-api-token). Restart the
client after you save the config. Most clients only pick up a new
server on restart.

## Connect your client

### Claude Desktop

Open **Settings**, then **Developer**, then **Edit Config**, and add the
entry above to `claude_desktop_config.json`. Save and restart Claude
Desktop. If it offers an OAuth sign-in for this URL, use that and omit
the header.

### Claude Code

```bash
claude mcp add --transport http blowhorn https://mcp.blowhorn.ai
```

If sign-in does not complete, add the header:

```bash
claude mcp add --transport http blowhorn https://mcp.blowhorn.ai \
  --header "Authorization: Bearer <token>"
```

Check it with `claude mcp list`.

### ChatGPT

ChatGPT on the web connects only to remote servers. Add a custom
connector with the URL `https://mcp.blowhorn.ai`. Sign in with
OAuth if ChatGPT offers it. Otherwise send the Bearer token where it
asks for an authorization header.

### OpenAI Codex CLI

```bash
codex mcp add blowhorn --url https://mcp.blowhorn.ai
```

If the CLI asks for a bearer token, give it the Blowhorn API token.

### Cursor

In **Settings**, then **MCP**, add a server with the URL
`https://mcp.blowhorn.ai`. Or write `.cursor/mcp.json`:

```json
{
  "mcpServers": {
    "blowhorn": {
      "url": "https://mcp.blowhorn.ai"
    }
  }
}
```

Add the `headers` object from above when Cursor does not complete
OAuth sign-in.

### VS Code with GitHub Copilot

In `.vscode/mcp.json`:

```json
{
  "servers": {
    "blowhorn": {
      "type": "http",
      "url": "https://mcp.blowhorn.ai"
    }
  }
}
```

Add `"headers": { "Authorization": "Bearer <token>" }` when sign-in
does not complete. For GitHub Copilot in the terminal, see
[GitHub Copilot CLI](#github-copilot-cli).

### GitHub Copilot CLI

```bash
copilot mcp add --transport http blowhorn https://mcp.blowhorn.ai
```

Check it with `copilot mcp list`, and see its details with
`copilot mcp get blowhorn --json`. Remove it with
`copilot mcp remove blowhorn`.

If sign-in does not complete, add the header:

```bash
copilot mcp add --transport http --header "Authorization: Bearer <token>" blowhorn https://mcp.blowhorn.ai
```

The add command writes the user config at `~/.copilot/mcp-config.json`.
For one workspace instead, write `.mcp.json` or `.github/mcp.json` in
the workspace:

```json
{
  "mcpServers": {
    "blowhorn": {
      "type": "http",
      "url": "https://mcp.blowhorn.ai"
    }
  }
}
```

### Windsurf (Devin Desktop)

Add an MCP server with the URL `https://mcp.blowhorn.ai`. Use the
same JSON entry as [The server URL](#the-server-url), including the
Bearer header when Windsurf does not finish OAuth.

### Gemini CLI

```bash
gemini mcp add --transport http blowhorn https://mcp.blowhorn.ai
```

If it cannot finish OAuth, pass the Bearer header the same way Claude
Code does.

### Zed

In Zed's settings, add an MCP server whose URL is
`https://mcp.blowhorn.ai`. Add the Bearer header when Zed does not
finish OAuth.

### Cline

In Cline's MCP settings, set the server URL to
`https://mcp.blowhorn.ai`. Add the Bearer header when Cline does
not finish OAuth.

### Goose

Add an extension of type **streamable HTTP** with the URI
`https://mcp.blowhorn.ai`. Add the Bearer header when Goose does
not finish OAuth.

### Muse

A listing in Muse's connector directory is planned, and Blowhorn is not
listed there yet. Until then, add it as a custom connector. These steps
were checked in the Muse app 15.1 on macOS:

1. In a Muse chat, ask Muse to add a custom MCP connector with the URL
   `https://mcp.blowhorn.ai`. Settings, Connectors has no add button for
   a custom connector, so the chat is where you add it.
2. Choose **Connect** on the connector card Muse shows.
3. Your browser opens the Blowhorn sign-in. Sign in with your Blowhorn
   account and allow Muse on the consent screen.
4. Back in Muse, allow it to share information with blowhorn.ai.

The connector then shows under Settings, Connectors, Connected as
**Blowhorn - Custom**, where **Disconnect** removes it.

An OAuth connection that is granted only read scopes is read-only: it
can call the reads it was granted, and every write is refused. The
client chooses the scopes it asks for, and Blowhorn's consent screen
allows or denies them together, so the connection is read-only only
when Muse asks for read scopes alone. A Bearer token
is never read-only: it acts with your own permissions. See
[A read-only connection](/docs/reference/mcp-server/#a-read-only-connection).

### Grok

Grok Build connects over HTTP. If it completes the OAuth sign-in from
the URL alone, add the server with no header:

```bash
grok mcp add --transport http blowhorn https://mcp.blowhorn.ai
```

If it cannot finish OAuth, pass a Blowhorn API token instead:

```bash
grok mcp add --transport http blowhorn https://mcp.blowhorn.ai \
  --header "Authorization: Bearer <token>"
```

Check it with `grok mcp list`.
[Vendor docs](https://docs.x.ai/build/features/mcp-servers).

Grok on the web can use the same URL as a custom connector and
complete the Blowhorn OAuth sign-in. If it cannot finish OAuth, send a
Blowhorn API token as a Bearer token instead.
[Vendor docs](https://docs.x.ai/grok/connectors).

### Grok Bot

Blowhorn is not in Grok Bot's connector catalog yet. Add it as a
custom MCP server. Grok Bot runs in the cloud, so it cannot start
Blowhorn's local server on your Mac. It connects to the hosted server
at `https://mcp.blowhorn.ai`. No token or header is needed for the
add step: you sign in with OAuth.

The hosted server has the 37 tools described at the top of this page,
so your bot can read your queue, a post, your profiles, your activity,
your connections, where your social accounts are signed in, your
schedules and what waits for approval. It can
add or change a post in your queue, can create or change schedules and
pause or stop your organization's scheduled work, and can upload an
image or video through your Google Drive.

Each tool needs its own
scope, the writes `content:write`, `schedule:write` or
`controls:write`, as the
[MCP server reference](/docs/reference/mcp-server/#the-hosted-gateway)
lists for each tool. They do not publish, approve or run anything: your
desktop app posts what they write on your own schedule, and an item
the bot writes stays a draft unless it is marked ready. Until your plan
includes approval before publishing, a ready item is not held for you
to approve. To publish right away instead, use the
[CLI](/docs/how-to/publish/post-content/) or
[blowhorn-axi](/docs/reference/cli/blowhorn-axi/) on the Mac where
Blowhorn runs, or the desktop app's own process described in the [MCP
server reference](/docs/reference/mcp-server/).

1. In a chat with your bot, ask it to add a custom MCP server. Say
   "custom" so the bot does not look in the catalog:

   > Add a custom MCP server named blowhorn at
   > https://mcp.blowhorn.ai.

2. The bot shows the name and the URL and asks you to confirm. Check
   that the URL is exactly `https://mcp.blowhorn.ai`, then confirm.
3. The bot shows a connect card. Open it. You land on the Blowhorn
   sign-in page at [cloud.blowhorn.ai](https://cloud.blowhorn.ai). Sign
   in, or create a new Blowhorn account there. Approve access.
4. Back in the chat, check it in your next message. Ask:

   > Which Blowhorn tools do you have? Then list my Blowhorn
   > connections.

   The bot should list the 37 tools above and answer from
   `getConnections`. Where a tool needs an organization, it is passed
   as the `organizationId` argument.

To connect a second Blowhorn account, such as a demo account, without
replacing an existing connector, add another custom MCP server under a
different name (for example `blowhorn-demo`) at the same URL. If the
connector dialog offers a header, send `Authorization: Bearer <token>`
with an API token made while signed in to that account.

If a client cannot finish OAuth, send a Blowhorn API token as
`Authorization: Bearer <token>` instead. The steps are in
[Get a Blowhorn API token](#get-a-blowhorn-api-token).

If the bot reports `401 Unauthorized` when it connects, the OAuth
sign-in did not finish, or a Bearer header is missing or malformed.
Sign in again, or use the header `Authorization: Bearer <token>` with
a current token. If it connects but a tool call fails with a `401`,
the sign-in expired or the token was revoked: sign in again, or get a
new token and update the header. If you connected before 20 November
2026, sign in once more: the sign-in address changed, so the client
registers again and completes sign-in once. If you opened the URL in a
browser and saw a JSON error, that is expected: see
[Opening the gateway URL in a browser](#opening-the-gateway-url-in-a-browser).

### Arcade

Arcade connects to the hosted server. Do not create a new Arcade
server or deploy one. Register the existing hosted server as a Remote
MCP.

1. Open the [Arcade servers dashboard](https://app.arcade.dev/servers).
2. Choose **Add Server**, then **Remote MCP**.
3. Set the ID to `blowhorn` and the URI to `https://mcp.blowhorn.ai`.
4. Under **Advanced settings**, choose **OAuth2 authorization**. Leave
   Client ID, Client Secret, Authorization URL, and Token URL empty so
   Arcade can use dynamic client registration. That is the same pattern
   as Arcade's Atlassian remote MCP guide.
5. Save, then complete the Blowhorn OAuth sign-in.
6. Pick the tools in an MCP Gateway.

The tools are the 37 tools described at the top of this page.
This is a connection in your Arcade account. Blowhorn is not listed in
Arcade's public catalog.

[Arcade Remote MCP docs](https://docs.arcade.dev/en/operate/governance/remote-mcp-servers).


## Upload images and video

Before the first upload, connect Google Drive once, from the desktop
app's Settings or in a browser, as in
[Connect Google Drive](/docs/how-to/set-up/connect-google-drive/). The agent cannot do
this step and never signs in to Google. Only the `gdrive` backend is
served.

1. `getMediaAssetQuota` lists the limits and your live
   `driveConnections` (an empty array, never null, when there is none).
2. `createMediaAsset` with `contentType`, `bytes`, `sha256`,
   `locationStripped` and `backend` `gdrive`. It answers a `pending`
   asset and a Google resumable session URL.
3. `PUT` the bytes to that session URL with the `Content-Type` and no
   `Authorization` header. Cloud is not in this path. Never store or
   log the session URL.
4. `completeMediaAsset` makes the asset `ready`. Completing a `ready`
   asset again is `200`. If the file is not in Drive yet, you get `409`
   `meshery_cloud-3881`; retry after the upload finishes.
5. `insertContentItem` or `updateContentItem` with `mediaAssetIds` (at
   most 20 distinct ready assets).
6. Your desktop app posts the item on your own schedule once it is
   marked ready and not held for approval. There is no hosted approve
   or post tool. Until your plan includes approval before publishing,
   a ready item does not wait for a person.

The posted item carries the asset, not any link in `image_url`,
`video_url` or `gdrive_link`. Name one asset per item: a post takes one
file. An item whose asset is not ready, has expired or does not suit
the platform fails alone with a reason and stays queued; it is never
posted as text alone
([codes](/docs/reference/content-queue/#media-assets-on-a-post)).

Limits, error codes (`meshery_cloud-3870` to `meshery_cloud-3882`) and
the optional `connectionId` rules are in the
[MCP server reference](/docs/reference/mcp-server/#upload-images-and-video).
A token without `content:write` is refused with `403 insufficient_scope`.


## Authentication

### Create an account as an agent

If you do not have a Blowhorn account yet, do not look for an MCP tool
that creates one. The `auth_sign_up` tool is intentionally not
exposed, because account creation is consequential. Create the
account with `blowhorn auth sign-up` or `blowhorn-axi auth sign-up`,
then come back here for a token. The steps are in
[Create an account as an agent](/docs/how-to/set-up/create-an-account-as-an-agent/).

### Get a Blowhorn API token

Use this when the client cannot finish OAuth. The Blowhorn desktop app
has no screen for creating a token. Create it on your Blowhorn
account's web page:

1. Open [cloud.blowhorn.ai/security/tokens](https://cloud.blowhorn.ai/security/tokens)
   and sign in with your Blowhorn account. This is the **Tokens** tab
   under **Security**.
2. Click **Create**.
3. Enter a **Token Name** that says where the token is used, such as
   `grok-bot-mcp`, and a **Token Purpose**, then click **Create**. The
   new token appears in the list.
4. In that token's row, click the **Download** icon. The download saves
   a file named `token_<id>.json`.
5. Open the file. Its `"token"` field holds a base64-encoded JSON
   object, not the API token itself. Decode it and use the
   `access_token` inside, for example:

   ```bash
   jq -r .token token_<id>.json | base64 -d | jq -r .access_token
   ```

   The base64 may be unpadded; add `=` padding if your `base64` tool
   complains. Give a client that `access_token` value, and nothing
   else, where it asks for the Bearer token; the client sends it as
   `Authorization: Bearer <token>`. The undecoded `"token"` value is
   refused with `401 invalid_token`.

Make one token per client, so you can revoke one without breaking the
others, and delete the downloaded file once the token is in the
client. To stop using a token, delete it from the same page with the
**Delete** icon in its row, or see
[Revoke a leaked token](#revoke-a-leaked-token).

### Opening the gateway URL in a browser

`https://mcp.blowhorn.ai` is an endpoint for MCP clients. A client
sends each request as a JSON-RPC `POST`. A browser that opens the URL
gets a short page that says what the address is and shows the server
URL to copy. Any other `GET` without a token gets the `401` sign-in
challenge as a short JSON error:

```json
{"error":"unauthorized","error_description":"Bearer token required. Discover the authorization server via the resource_metadata URL in WWW-Authenticate."}
```

That is the server working as designed, not a fault: it answers MCP
messages, not page requests. To check from a browser that the server is up, open
[mcp.blowhorn.ai/healthz](https://mcp.blowhorn.ai/healthz) instead,
which answers `{"ok":true,...}`. To check your token, connect a
client and ask it which Blowhorn tools it has.

### Revoke a leaked token

If an API token for your Blowhorn account leaks, revoke it at once.
Having the token is enough; no sign-in is needed:

```bash
read -rs TOKEN   # paste the token, then press Enter
printf '{"token": "%s"}' "$TOKEN" | curl -sS -X POST https://cloud.blowhorn.ai/revoke \
  -H 'Content-Type: application/json' --data-binary @- -w 'HTTP %{http_code}\n'
```

A 200 response means the token no longer works, if it existed. A 200
does not confirm the token existed. A 503 response means nothing was
revoked, so run the call again.

While you are still signed in with a token you trust, you can delete
the token by ID instead. List your tokens with
`GET https://cloud.blowhorn.ai/api/identity/tokens`, then send
`DELETE https://cloud.blowhorn.ai/api/identity/tokens?tokenId=<id>`
with `Authorization: Bearer <token>`.

## Example prompts

Start with a read, and read the result before you ask for another:

> List my content items.

> Show me one content item and tell me its status.

> What events do you see, and which connections are set up?

> Which of my posts are waiting for approval?

> Which computers are running Blowhorn right now?

A request to publish right away, approve or run a post has no tool on
this server. The assistant should say so. It can save a content item
or upload media when its connection has `content:write`, create or
change a schedule with `schedule:write`, and pause or stop scheduled
work with `controls:write`;
read [what the writes do](/docs/reference/mcp-server/#what-the-writes-do)
before you ask for one.

## Troubleshooting

- **The client shows no Blowhorn server.** The URL must be exactly
  `https://mcp.blowhorn.ai`. Restart the client after saving the
  config. Claude Desktop only reads its config at startup.
- **The client reports 401.** The OAuth sign-in did not finish, or the
  Bearer header is missing or malformed. Use the header
  `Authorization: Bearer <token>` with a current token, or sign in
  again. If you connected before 20 November 2026, sign in once more:
  the sign-in address changed, so the client registers again and
  completes sign-in once.
- **A tool call returns 401 after the client connected.** The sign-in
  expired, or the token was revoked. Sign in again, or create a new
  token and update the header.
- **A tool call answers `403 insufficient_scope`.** The client was not
  granted the scope that tool needs. Every tool needs its own scope,
  reads included, and a connection made before Cloud 1.0.415 may hold
  none. Sign in again from the client so it asks for the scopes; if the
  sign-in then fails with `invalid_scope`, remove the server from the
  client and add it again.
- **A tool call answers `plan_required`.** The organization's plan does
  not include what the tool needs, and nothing was done. An
  Organization Admin or Organization Owner can change the plan; see
  [When your plan does not include a tool](/docs/reference/mcp-server/#when-your-plan-does-not-include-a-tool).
- **The tool list is not the 37 tools.** A different set of tools
  means the client is pointed at a different server: set the URL to
  `https://mcp.blowhorn.ai` and remove any command that starts a local
  process. The same tools with one more or one fewer means the hosted
  server changed after this page did: the
  [MCP server reference](/docs/reference/mcp-server/#the-hosted-gateway)
  has the current table.
- **A browser shows a short page or a JSON error at the server URL.** That is expected. See
  [Opening the gateway URL in a browser](#opening-the-gateway-url-in-a-browser).

## Related

- [Create an account as an agent](/docs/how-to/set-up/create-an-account-as-an-agent/) -
  create a Blowhorn account from the command line
- [MCP server reference](/docs/reference/mcp-server/) - the hosted
  server and the desktop app's own process
- [How the MCP server keeps you in control](/docs/explanation/mcp-and-safety/) -
  how the server, the CLI and approvals fit together
- [You are in control](/docs/explanation/youre-in-control/) -
  approval modes, pauses, and every safety control in one place
- [blowhorn-axi](/docs/reference/cli/blowhorn-axi/) - the agent
  CLI, for an assistant that runs shell commands instead of MCP
