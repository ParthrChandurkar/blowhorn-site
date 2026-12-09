---
title: "MCP server"
description: "The hosted MCP server clients connect to, and the desktop app's own process: one tool per CLI command, dry run first for anything that changes state."
weight: 225
---

Clients connect to the hosted server at `https://mcp.blowhorn.ai`.
The steps are in [Connect an AI assistant over
MCP](/docs/how-to/set-up/connect-mcp-client/). That server reads your
queue, writes content items and media, and can create or change
schedules and pause or stop an organization's scheduled work. It never
publishes, approves or runs anything (see
[The hosted gateway](#the-hosted-gateway) below). The rest of this page
describes the process the desktop app
ships, which speaks stdio and is not a client configuration.

That process is generated, not hand-written. The app's
`blowhorn mcp-server` binary carries the bundle compiled in from
`schemas/dist/openapi.yaml` and builds one tool per operation, except
the few [hidden by default](#hidden-tools), named by the operation id
(`post`, `schedule_trigger_now`, `profile_list`, and so on). A few
commands are split into two tools, so a distinct form gets its own
tool: a read-only check, a fleet-wide scope, or a sign-up form. The
base tool refuses the split-out argument and names the tool that owns
it. A command added to the CLI appears as a tool once that binary is
rebuilt, and `make mcp-generate` fails if the tool list ever stops
matching the bundle. `--schema` or `BLOWHORN_MCP_OPENAPI` can name
another bundle. The tool inputs are the command's
flags and arguments, taken from the same schemas the CLI reference is
built from.

## How it relates to the CLI and to blowhorn-axi

There are two agent doors into the same commands, and they differ in
how the agent talks, not in what it can do, apart from the few
tools the MCP server [hides by default](#hidden-tools). The MCP server
is the standard plug: any MCP client can discover one tool per command
and call it over the protocol. [blowhorn-axi](/docs/reference/cli/blowhorn-axi/) is the
agent command line: an agent runs it directly and reads compact,
agent-shaped answers, with every write a dry run until `--confirm`.
Both drive the same `blowhorn` commands, and both rehearse before they
act. If your assistant speaks MCP, connect it to the hosted server. If
it runs shell commands, give it `blowhorn-axi` or the CLI itself. The
steps for connecting a client are in
[Connect an AI assistant over MCP](/docs/how-to/set-up/connect-mcp-client/).

## Tour of the tools

The tools are grouped the way the command bundle groups them, and a
group's tools cover the commands in it, no more and no less, except
the few that are [hidden by default](#hidden-tools) and the few split
into two tools:

- **Act** - the outward actions: `post`, `comment`, `follow`,
  `unfollow`, `accept`, `withdraw`, `find`, and `source`, plus the
  connection, invitation, and reconciliation actions.
- **Manage** - profiles, content, schedules, risk, and config:
  `profile list`, `profile status`, `content list`, `content upsert`,
  `schedule list`, `schedule trigger-now`, `risk show`, and
  `config show`, among others.
- **Connect** - the sign-ins and the browser: `auth status`,
  `chrome profiles`, `chrome map`, `slack send`, and `slack whoami`,
  among others.
- **Run** - the service, the desktop app, and the store:
  `service status`, `service tick-now`, `desktop status`, and
  `store`.
- **Observe** - what happened: `analytics history`,
  `analytics activity`, `analytics activities`, `diagnostics reports`,
  and `report`.
- **Meta** - the computer itself: `setup` and `upgrade`. `uninstall`
  is hidden by default.

A tool's name is its command's operation id, so the
[CLI reference](/docs/reference/cli/) documents exactly what each tool does: find
the command there for its flags, its examples, and its exit codes.

## Starting it

Do not put this process in a client config. Clients use the hosted
URL in [Connect an AI assistant over
MCP](/docs/how-to/set-up/connect-mcp-client/).

The desktop app writes `blowhorn-mcp` to `~/.local/bin` (version 1.61.0
or later; see [The blowhorn-mcp command](#the-blowhorn-mcp-command)),
and so does a checkout install (`tools/install.sh`). That command
starts the app's process over stdio. Any arguments after the command
go to the server unchanged, so `~/.local/bin/blowhorn-mcp --list-tools`
prints the tool list and exits. The npm package
[`blowhorn-mcp`](https://www.npmjs.com/package/blowhorn-mcp) is a
launcher too, released separately from the app, and is not a server to
point a client at. Until its next release it starts the server only when
`~/.local/bin/blowhorn-mcp` exists (the app or `tools/install.sh` writes it).

From a checkout with the Rust engine built (`make engine-rust-build`),
the checkout's `blowhorn-mcp` launcher runs that binary's `mcp-server`
subcommand:

```bash
engine/rust/target/release/blowhorn mcp-server
```

It takes the same options and environment as below. The server exists
only in that binary: `BLOWHORN_FRONT_DOOR=python`, which hands CLI
commands to the Python engine, does not apply to it, and a checkout
that has not built the binary cannot start it (`blowhorn-mcp` says so
on stderr and exits 1).

The server reads the bundle from `--schema`, then
`BLOWHORN_MCP_OPENAPI`, and otherwise the bundle compiled into the
binary. It runs the `blowhorn` named by `--cli`, then
`BLOWHORN_MCP_CLI`, and otherwise the `blowhorn` binary that is
serving. It prints nothing but protocol frames to stdout;
diagnostics go to stderr, and tool arguments are never logged,
because an argument can itself be a secret.

### From the installed app

The app carries the server inside
`Blowhorn.app/Contents/Resources/engine`: the engine binary
(`bin/blowhorn`), with the command bundle compiled in, and
`blowhorn-mcp` runs `bin/blowhorn mcp-server`. Each time it opens, the
app also writes
its commands (`blowhorn`, `blowhorn-axi` and `blowhorn-mcp`) to
`~/.local/bin`, but only where the path is free or already holds the
app's own command, which contains the line
`Managed by Blowhorn installer`. Any other file at that path is left
alone, and `BLOWHORN_MCP_CLI` must then name the `blowhorn` executable
you want instead. The app runs on macOS.

#### The `blowhorn-mcp` command

Blowhorn 1.61.0 and later write `~/.local/bin/blowhorn-mcp` beside the
other two commands. It starts the app's process. It is not a command
to put in a client config. Clients connect to the hosted server. When
`~/.local/bin/blowhorn` is not the app's (it lacks the line
`Managed by Blowhorn installer`), `BLOWHORN_MCP_CLI` names the
`blowhorn` executable to use; `blowhorn-mcp` keeps a value already set
in its environment.

It finds the app again if the app moves, the way `blowhorn` does, and
sets `BLOWHORN_MCP_CLI` to the `blowhorn` command beside it unless the
client already set one. It prints nothing to stdout before the server
starts. With the app in the Trash, no app found at all, or an engine
without `bin/blowhorn`, it starts nothing: it prints one line to
stderr and exits 1, and it never runs the uninstall or the cleanup
that the `blowhorn` command runs in those cases. A checkout install
(`tools/install.sh`) also writes `~/.local/bin/blowhorn-mcp`, which
runs `tools/bin/blowhorn-mcp.sh`. That script runs
`engine/rust/target/release/blowhorn mcp-server`, or, when the binary
is not built, prints one line to stderr naming
`make engine-rust-build` and exits 1. The tools run the `blowhorn`
launcher beside it unless the client already set `BLOWHORN_MCP_CLI`.

| Fact | With the app |
|---|---|
| App launcher | `/Users/<you>/.local/bin/blowhorn-mcp` (1.61.0 or later). Clients do not use this. |
| Server | `/Applications/Blowhorn.app/Contents/Resources/engine/bin/blowhorn mcp-server` |
| `blowhorn` command | `~/.local/bin/blowhorn`, rewritten by the app each time it opens |
| Config file the tools read | `~/Library/Application Support/Blowhorn/home/.blowhorn.yaml`, the app's own home, not a `.blowhorn.yaml` in the client's working directory |
| Tool list | Follows the app's version; updating the app updates the tools |
| A moved app | The `~/.local/bin` commands find the app again on their own. |

The `blowhorn` command runs through the app's engine record, the same
way the app and the background service do, which is why its config is
the app's home rather than the client's directory.

## Options and environment

| Flag | Environment | What it does |
|---|---|---|
| `--schema PATH` | `BLOWHORN_MCP_OPENAPI` | The OpenAPI bundle to load. |
| `--cli PATH` | `BLOWHORN_MCP_CLI` | The `blowhorn` executable each tool call runs. |
| `--timeout SECONDS` | `BLOWHORN_MCP_TIMEOUT` | How long one tool call may run. Default 600. |
| `--transport stdio` | | The only transport served. `http` refuses at startup. |
| `--allow-hidden-tool NAME` | `BLOWHORN_MCP_ALLOW_HIDDEN_TOOLS` | Serve one [hidden tool](#hidden-tools) by name. The flag repeats; the variable takes a comma-separated list; the two combine. |
| `--metrics-port PORT` | `BLOWHORN_MCP_METRICS_PORT` | Serve [metrics](#metrics) on `http://127.0.0.1:PORT/metrics`. Off when neither is set; the flag wins over the variable. `0` picks a free port. |
| `--list-tools` | | Print the tool list as JSON and exit. |
| `--check-coverage` | | Check the tool list and its output schemas cover the bundle and exit. |
| `--version` | | Print the Blowhorn version and exit. |

The flag wins over its environment variable, except for
`--allow-hidden-tool`, whose names add to the variable's.

## What a tool call does

A tool call runs the matching `blowhorn` command as a subprocess, with
the tool arguments mapped to its flags and positional arguments, and
returns what the command printed. Commands that support `--json` run
with it, so the result is structured JSON; the rest return their text.
Credentials come the way the CLI takes them, from your existing
Blowhorn config and environment. The stdio transport does not use
OAuth: that belongs to a remote server, not to a process on your own
computer.

`chrome_confirm`, `profile_create` and `profile_update` also take a
`stdin_document` argument: the JSON document the command reads on
stdin. Passing it adds the command's `--payload-stdin` flag. Every
other call runs with stdin closed.

<a id="safety-dry-run-first-confirm-to-act"></a>

## Dry run first, confirm to act

A tool that only reads runs as asked. A tool that changes anything
runs with `--dry-run` unless the call passes `confirm` as true. With
`confirm` true it performs the real run, and where the command has its
own confirm flag (the Slack send, edit, delete and react commands) it
passes that through too, so the two gates agree. A changing command
with no dry-run path refuses without `confirm` rather than running
for real, and a call that passes both `confirm` and `dry_run` is
refused as contradictory.

Which tools read, which change something, which may destroy or
overwrite state, and which are hidden is recorded in the schema bundle
as `x-mcp` on each operation: `expose`, `readOnly` and `destructive`
(shape `McpOperation`, authored in `schemas/data/mcp-operations.json`).
The server refuses to start on a bundle in which any operation has no
`x-mcp`, and names that operation: classify it in
`schemas/data/mcp-operations.json` and rebuild the bundle with
`make schemas-bundle`.

Note the limit of this transport: there is no desktop-app approval
step here. On this server, `confirm` true is the approval. If you want
a person to approve each write in the app, use the queue and the
approval mode, not a confirmed MCP call. Approval mode is a Team plan
feature and stays `off` until your plan includes it (see
[Configuration](/docs/reference/configuration/#approval-mode)).

Tool results never carry stored credentials such as tokens or passwords
(the one-file upload URL that the hosted `createMediaAsset` returns is a
short-lived grant, described under the hosted tools). A string, number, object or array
under a secret-named key (for example `access_token` or `GH_TOKEN`) is
replaced with `"[redacted]"` before the result reaches the client. A
boolean or null under such a key is kept, because neither can carry a
secret: `auth_status` reports `"token_configured": true` as it is. Two
more values are kept, both decided by the tool's output schema at that
place: a value the schema limits to a fixed list (`enum` or `const`)
that the value is on, such as `auth_login`'s `token_store`
(`keychain` or `file`), and a value whose schema is marked
`x-mcp-not-secret: true`, such as `profile_status`'s
`credential_keys_present`, which lists the names of the credential keys
that are set, never their values. This holds for every session,
whatever its protocol version, so the text and `structuredContent`
always say the same thing.

Text output is redacted too. After a secret-named word, a value that
follows `:` or `=` is replaced, with or without spaces and with the key
or the value in double or single quotes (`"access_token": "abc123"`,
`'access_token': 'abc123'`, `access_token = abc123`,
`password:hunter2`), as is the word after `Bearer`. This text rule runs
over output that is not JSON and over every string value in each line
of a JSON Lines stream (described below), one string at a time, so
`?token=abc123` in a progress line's URL is replaced and every line
stays valid JSON. One JSON document is redacted key by key with the
rule above and nothing else, so a kept value such as
`"api_token": true` stays valid JSON. A failed run
reports its exit code and its (redacted) error, never the argv it ran.

### Destructive and additive tools

Every tool carries the standard MCP hints, and they follow from
`x-mcp`:

| Hint | Read-only tool | Additive tool | Destructive tool |
|---|---|---|---|
| `readOnlyHint` | true | false | false |
| `destructiveHint` | false | false | true |
| `idempotentHint` | true | false | false |
| `openWorldHint` | false | true | true |

`destructiveHint` tells a client whether a changing tool can take
something away. False means the tool only adds new things, such as a
post, a comment, a follow, a star, a Slack message, an accepted
invitation, a new record or a reaction. Blowhorn's own bookkeeping on
the record it just acted on, such as marking a content item as posted,
does not count as changing what exists. True means it may delete,
overwrite, replace or undo existing state: an upsert, a set, an edit,
a delete, an unfollow, a withdrawal,
a pause or a stop. Where the command's code leaves it unclear, the
tool is marked destructive. A client may use the hint to ask you
before a destructive call; an additive call still reaches the outside
world, so it is still a dry run until `confirm` is true.

The additive tools are `accept`, `analytics`, `diagnostics_bundle`, `diagnostics_case_prepare`, `diagnostics_case_send`,
`chrome_create_profile`,
`chrome_extension_enable`, `chrome_open`, `chrome_open_profile`,
`chrome_remember`,
`chrome_spaces_setup`, `comment`,
`diagnostics_opened`, `diagnostics_support`, `find`, `follow`, `post`,
`profile_create`, `slack_react`, `slack_send`, `star` and `storage_connect`
(it only prints your Blowhorn account's Google Drive page, which you open), and the
page-invitation tool described in the next paragraph. Every other
changing tool is destructive. `risk_grid` is read-only: it only reads
your profiles and runs, so it runs for real with no `confirm`. `find`
stays a preview: it writes nothing to your profiles, but every call
signs in to Bluesky live, so it is a dry run until `confirm` is true,
like any other changing tool. `analytics` stays a preview too: it only
reads the platforms, but every call signs in live and writes export
files, so it is a dry run until `confirm` is true, like any other
changing tool.

Some commands are split into more than one tool, so each form keeps
its own label. The page-invitation command is additive, and its
held-entry form, `invite_held`, carries `--requeue` and `--dismiss` (a
destructive tool, because it removes a held entry or rewrites its
note). `slack_react` is additive, and `slack_unreact` carries `--remove`
(it deletes a reaction). `post` gains `post_check_queue`, which only
shows pending posts and is read-only, and `chrome_attach_chrome` gains
`chrome_attach_chrome_status`, the `status` action on its own, also
read-only. `schedule_pause` and `schedule_resume` each gain an `--all`
form for every computer sharing the store, `auth_login` gains
`auth_login_sign_up`, `profile_auth` gains `profile_auth_all`, and
`auth_anonymous_usage_stats` gains `auth_anonymous_usage_stats_on` and
`auth_anonymous_usage_stats_off`, and `auth_share_activity_publicly` gains
`auth_share_activity_publicly_on` and `auth_share_activity_publicly_off`.
The base tool does not accept the split-out
arguments: a call to `slack_react` that names `remove` is refused as an
unknown argument, and the refusal says `remove belongs to slack_unreact`.
The base tool's description ends by naming each split-out argument and
the tool that takes it, since the command summary it shares with the CLI
still mentions them.

When the tool that owns a split-out argument is [hidden](#hidden-tools)
and not served, the refusal says that tool is labeled experimental and
is not available for use, as `chrome_attach_chrome` does for `action`
`uninstall-agent`. A split-out tool needs its own form: `slack_unreact`
requires `remove`, and `invite_held` refuses a call with neither
`requeue` nor `dismiss`. Apart from those, a split-out tool takes every
argument its base tool takes. The command line does not change; the
split is only in the MCP tools. Other commands are destructive when one
of their flags removes something, such as `schedule_bootstrap`
(`--replace`).

### Hidden tools

Eleven tools are hidden from MCP clients by default. Seven of them
remove or replace your Blowhorn install, remove a background
service or a LaunchAgent, or sign you out: `uninstall`,
`service_uninstall`, `service_adopt`, `auth_logout`, `desktop_build`,
`desktop_install`, and `chrome_attach_chrome_uninstall_agent`, which is
the `uninstall-agent` action of `blowhorn chrome attach-chrome` split
out of that command. `profile_verify` reads the app password or token
it checks on stdin, and an MCP call never has one to give it.
`auth_sign_up` creates a Blowhorn account and also reads the password
on stdin, so it stays hidden the same way.
`approvals_approve` and `approvals_deny` decide a request to approve a
held post, which is a person's act: `blowhorn approvals approve` and
`deny` refuse an agent caller, and Cloud refuses an AI app's own
sign-in on those routes, so opting them in gains nothing. A person
decides in the desktop app or a terminal (see [Approve posts an AI app
wrote](/docs/how-to/publish/approve-ai-app-posts/)). `approvals_list` is
served: an agent may read what waits. They are not in
`tools/list`, and a call to one answers that the tool is labeled experimental and is not available for
use. The answer never says how to enable it: that is the operator's
choice, below. Their `x-mcp` (or the `x-mcp` variant that
names them) says `expose: false`. Account creation is consequential,
so agents use `blowhorn auth sign-up` or `blowhorn-axi auth sign-up`
instead of opting `auth_sign_up` in. The steps are in [Create an
account as an agent](/docs/how-to/set-up/create-an-account-as-an-agent/).

To serve one, name it when the server starts, with
`--allow-hidden-tool NAME` (repeat the flag for more) or
`BLOWHORN_MCP_ALLOW_HIDDEN_TOOLS` (a comma-separated list). The two
combine. There is no wildcard: each tool is named on its own. A name
that is not a hidden tool, a typo or a tool that is already served,
stops the server at startup with exit 1 and a line on stderr listing
the hidden tools, so an opt-in never silently does nothing. An
opted-in tool keeps its hints, its `outputSchema` and every gate
above: it still runs as a dry run until `confirm` is true.
`--list-tools` and `--check-coverage` honour the same opt-ins, so
the coverage check holds an opted-in tool to the same output schema
rules as the rest and leaves a hidden one it is not serving alone.

```bash
BLOWHORN_MCP_ALLOW_HIDDEN_TOOLS=auth_logout \
  ~/.local/bin/blowhorn-mcp --allow-hidden-tool service_uninstall
```

### Agent account sign-up

Do not opt `auth_sign_up` in to create an account. Use
`blowhorn auth sign-up` or `blowhorn-axi auth sign-up`, as described
in [Create an account as an
agent](/docs/how-to/set-up/create-an-account-as-an-agent/). The CLI
sends these requests to `https://cloud.blowhorn.ai`. Every request
sends `User-Agent: blowhorn-cli/<version>` and no `Cookie` header.

| Step | Request | Success |
| --- | --- | --- |
| Challenge | `POST /api/identity/signup-challenges` | `201` |
| Create | `POST /api/identity/signups` | `202`, returns the signup id |
| Verify, on the same computer | `POST /api/identity/signups/{id}/verify` | `201` and a token. A `202` means provisioning, and is retried. |
| Resend | `POST /api/identity/signups/{id}/resend-code` | `202`. Honor `verification.resendAvailableAt` (about 60 seconds), and use the newest code. |
| After verify | `GET /api/identity/users/profile`, or `blowhorn auth status --json` | `200`. Calls use `Authorization: Bearer`. |
| Tear down | `DELETE /api/identity/users/self` | `204`. There is no CLI delete command yet. After that, the token returns `401`. |

The token is kept the same way `blowhorn auth login` keeps it, and
never appears in `--json` output. Never print the password, the
token, or the verifier. The commands landed in the
[sign-up CLI change](https://github.com/blowhorn-ai/blowhorn/pull/4028).
The axi wrappers landed in the
[blowhorn-axi sign-up change](https://github.com/blowhorn-ai/blowhorn/pull/4042).

### MCP calls always run as an agent

Every command the server runs gets `BLOWHORN_ACTOR=agent`, whatever
the server's own environment says. `BLOWHORN_ACTOR=human` (or any
other value) in the client's `env` is ignored, and the server says so
in one line on stderr when it starts. No tool takes an argument that
names the caller. Under approval mode `agent` or `all`, on a plan that
includes approval before publishing, the queue
rules in [You are in control](/docs/explanation/youre-in-control/)
therefore apply to MCP calls exactly as they apply to any other agent
caller. No plan includes it yet, so for now every run's mode is `off`. `content_approve` is a tool like any other, but
`content approve` refuses an agent caller in every approval mode, so
an agent can never approve its own content through this server. Under
`off` that refusal protects little: an agent's content writes keep the
`Approved?` value it sets, and confirmed ad-hoc actions publish, so
nothing waits for a person.

## Structured output

A session that negotiated protocol version `2025-06-18` or `2025-11-25`
gets structured results. A session on `2024-11-05` or `2025-03-26`, or
one that has not sent `initialize`, gets the same output it always did:
no `outputSchema`, no `structuredContent`, and no validation. The
version is kept per connection.

Where the schema comes from. Each tool's `outputSchema` is generated
when the server starts, from the command's success (2xx)
`application/json` response schema in the schema bundle
(`schemas/dist/openapi.yaml`), the same schema the
[CLI reference](/docs/reference/cli/) documents for `--json`. It is not written
by hand. The server removes the bundle's `x-` annotations, carries
every shape the response refers to under `$defs`, and points each
`$ref` there. MCP requires the root to be an object: a response whose
root is a `oneOf`, `allOf` or `$ref` in which every branch is an object
gets `type: object` added at the root, and nothing else changes.

Text-only tools. A tool whose command has no `--json` flag (its
response is `text/plain`, for example `accept`, `comment` or
`config_path`) has no `outputSchema` and never returns
`structuredContent`. The [CLI reference](/docs/reference/cli/) shows which commands
take `--json`.

What a result carries. When a JSON tool's command exits 0, the server
parses its output and checks it against the tool's `outputSchema`. If
it conforms, the result carries the redacted JSON twice: as
`structuredContent`, and as the text content item, so clients that
read only text still work. Data that was not checked is never returned
as `structuredContent`.

JSON Lines. When the output is a JSON Lines stream (two or more lines,
each one JSON document), the final document is the result: only it is
checked against the `outputSchema` and returned as `structuredContent`.
The earlier lines are progress events. The text content item keeps
every line, each redacted. This rule is the same for every tool, not
tied to one command. If any line is not JSON, or the final document
does not match, the result is an error as described below.

| Case | Result |
|---|---|
| Output conforms | `isError` false, the JSON as text and as `structuredContent`. |
| Output is a JSON Lines stream whose final document conforms | `isError` false, the final document as `structuredContent`, every line as text. |
| Output is neither one JSON document nor a JSON Lines stream | `isError` true, no `structuredContent`. The first text item says the output did not match the tool's `outputSchema` and why; the second holds the redacted output. |
| Output is JSON but does not conform | `isError` true, no `structuredContent`. The first text item lists each mismatch as a path and a reason (for example `$.argv[1]: expected string`); the second holds the redacted JSON. |
| Output conforms, but only before redaction | `isError` false, no `structuredContent`. The first text item is the redacted JSON; the second says that redaction made it stop matching, and where. |
| Command exits nonzero, times out, or the call is refused | As before: `isError` true with the error text, no `structuredContent`. |

The reasons and the output in an error result are each cut to 4000
characters; the output is redacted, and the reasons carry only paths and
schema literals. An error result means the output did not
match, not that the command failed: the command exited 0, and a
changing command may already have acted. Read the output before you
call the tool again.

Redaction. The output is checked as the command printed it, then
redacted, then checked again. A value under a secret-named key that
redaction keeps (a boolean, null, a value on its schema's fixed list,
or a value marked `x-mcp-not-secret`) arrives intact. Anything else
there becomes the string `"[redacted]"`. The server checks every tool's
schema when it starts and refuses to start if a secret-named field
would reject `"[redacted]"` without being kept by one of those rules,
so no tool declares a schema it can never meet. In the current schemas
no field is affected. The "only before redaction" row above remains as
a safety net. Some MCP client libraries refuse a result that has no
`structuredContent` from a tool that declares an `outputSchema`; with
such a client, read such a result as text, or use a session on an
earlier protocol version.

`auth_login`. With `confirm` true, a real sign-in prints a JSON Lines
stream: an `{"event":"authorize"}` line, then the sign-in result. On a
`2025-06-18` or later session the sign-in result is the
`structuredContent` and the result is `isError` false, so there is no
reason to try again. Do not call it again after a successful sign-in:
a second sign-in replaces the token this one saved and revokes it. A
dry run prints one document and is checked normally.

## Metrics

Once you turn metrics on, the server counts its own work in memory:
tool calls, how long they took, errors, and whether a session is open.
Metrics are off by default, and then nothing is counted. The counts are
local only. Nothing sends them anywhere; you read them yourself, from
your own computer.

### What is collected

Every metric comes from one checked-in catalog,
`schemas/data/mcp-metrics.json`, and `/metrics` shows exactly these and
nothing else:

| Metric | Type | Labels | What it says |
|---|---|---|---|
| `blowhorn_mcp_active_sessions` | gauge | | 1 while a stdio session is initialized and open, 0 before and after. |
| `blowhorn_mcp_errors_total` | counter | `kind` | Errors the server answered, by kind: protocol errors and failed or refused tool calls. |
| `blowhorn_mcp_server_info` | info | `version`, `transport` | The running MCP server: its release version and transport. |
| `blowhorn_mcp_tool_call_duration_seconds` | histogram | `tool` | Seconds each tools/call took to answer, the CLI subprocess included. |
| `blowhorn_mcp_tool_calls_total` | counter | `tool`, `outcome` | tools/call requests answered, by tool and outcome. |

The label values:

- `tool` is a tool name from the server's own tool list. A call naming
  a tool the server does not have is counted as `unknown`, never under
  the name the client sent.
- `outcome` is `ok` (the command ran and succeeded), `error` (the call
  failed or named no tool) or `refused` (a change the server would not
  run without `confirm`, or `confirm` with `dry_run`; see
  [Dry run first](#dry-run-first-confirm-to-act)).
- `kind` is `timeout`, `cli_not_found`, `nonzero_exit`, `refused`,
  `invalid_arguments`, `unknown_tool`, `tool_error` (a failed result no
  other kind names), or one of the JSON-RPC errors `parse_error`,
  `invalid_request` and `method_not_found`. Every kind is shown from
  the start, at 0.
- `version` is the Blowhorn release and `transport` is `stdio`.
- The duration buckets run from 0.05 to 600 seconds, the longest a
  tool call may take by default.

No label ever holds a tool argument, post text, a profile or account
name, or error text, so the number of series stays bounded by the
number of tools.

### Turning it on

Pass `--metrics-port PORT`, or set `BLOWHORN_MCP_METRICS_PORT`. The
server then answers `GET /metrics` on 127.0.0.1 only, in the
Prometheus text format (`text/plain; version=0.0.4`), and any other
path is a 404. It also refuses (403) any request whose `Host` header
is not `127.0.0.1:PORT` or `localhost:PORT`, so a web page that points
its own name at 127.0.0.1 (DNS rebinding) cannot read the numbers. It
logs the address on stderr when it starts. With neither set, nothing
is counted and no port is opened.

```bash
~/.local/bin/blowhorn-mcp --metrics-port 9465
```

The listener runs only while that process runs, and the counts start
again at 0 each time the process starts. Two processes need two ports.

A port the server cannot bind (already in use, or not permitted) does
not stop it. It prints one warning on stderr naming the port and the
error, ending `metrics disabled for this process`, and then serves its
tools as usual without metrics. A port value that is not a
number from 0 to 65535 is a usage error (exit 2).

Several processes that share one fixed port leave metrics to the first
one. The others print the warning. Port `0` picks a free port for each
process instead and logs it on stderr.

To collect the numbers with a Prometheus on the same computer:

```yaml
scrape_configs:
  - job_name: blowhorn-mcp
    static_configs:
      - targets: ["127.0.0.1:9465"]
```

## Protocol details

| Item | Behavior |
|---|---|
| Methods | `initialize`, `ping`, `tools/list` and `tools/call`. Notifications get no reply. Any other method, `resources/*` and `prompts/*` included, answers `-32601` (method not found). |
| Batches | A JSON-RPC batch (an array) is refused with `-32600` (invalid request). |
| Protocol versions | `2024-11-05`, `2025-03-26`, `2025-06-18` and `2025-11-25`. A client asking for one of these gets it; any other request gets `2025-11-25`. |
| Server info | Name `blowhorn-mcp`; version is the Blowhorn release. |
| Annotations | Each tool's four hints come from its operation's `x-mcp` in the bundle (or, for a split tool, from its own variant), never from a list in the server. A tool whose `x-mcp` says `readOnly`: `readOnlyHint` and `idempotentHint` true, `destructiveHint` and `openWorldHint` false. Any other tool: `readOnlyHint` and `idempotentHint` false, `openWorldHint` true, and `destructiveHint` true only when `x-mcp` also says `destructive`; see [Destructive and additive tools](#destructive-and-additive-tools). A tool with `expose` false is no tool unless it is [opted in](#hidden-tools); one with no `x-mcp`, or one that does not match `McpOperation`, stops the server from starting. |
| Results | A text content item with the command's output; a `--json` command's output is the JSON text. A session on `2025-06-18` or later also gets `outputSchema` on each JSON tool and `structuredContent` in its results; see [Structured output](#structured-output). |
| Errors | A command that exits nonzero returns `isError` true with its exit code and its stderr (or stdout), redacted and cut to 4000 characters. A command that runs past the timeout returns `isError` true with a timed-out message only, no exit code or output. An unknown tool name also returns `isError` true, not a protocol error. |

## What it does not do

It serves stdio only. It does not serve Streamable HTTP, OAuth, or
per-organization scoping. Those belong to the hosted Blowhorn MCP
server, documented in the next section. Asking this server for HTTP
refuses at startup:

```bash
~/.local/bin/blowhorn-mcp --transport http
```

### The hosted gateway

A permanent transport proxy runs at `https://mcp.blowhorn.ai`
(`hosted/` in blowhorn-ai/blowhorn-mcp). It is the public edge of the
hosted server. `https://mcp.blowhorn.ai/mcp` still works for setups saved
before December 2026, with its own metadata at
`/.well-known/oauth-protected-resource/mcp` (resource
`https://mcp.blowhorn.ai/mcp`).
It forwards each MCP request to Cloud's `/mcp` and Cloud's answer
back. Cloud owns the tools, token checks and activity events. The Worker
serves RFC 9728 protected-resource metadata locally (both
`/.well-known/oauth-protected-resource` and
`/.well-known/oauth-protected-resource/mcp`), naming Cloud's Blowhorn
authorization server, and rewrites Cloud's `401` `WWW-Authenticate` so
`resource_metadata` points at this origin.

Connect with OAuth 2.1 (dynamic client registration and PKCE), or with
a Blowhorn API token as `Authorization: Bearer <token>`. The
authorization server is the one advertised in
`https://mcp.blowhorn.ai/.well-known/oauth-protected-resource`. The
resource is `https://mcp.blowhorn.ai`. Create a token on the Tokens
page of your Blowhorn account; the steps are in
[Get a Blowhorn API token](/docs/how-to/set-up/connect-mcp-client/#get-a-blowhorn-api-token). The
Blowhorn desktop app has no screen for creating one.
[Arcade](/docs/how-to/set-up/connect-mcp-client/#arcade) registers this URL
as a Remote MCP and leaves the OAuth client fields empty so dynamic
client registration can run.

Cloud 1.0.415 serves 23 tools through the gateway: thirteen reads and
ten writes. Earlier Cloud releases served fewer: 15 at 1.0.412 through
1.0.414, and 14 at 1.0.405 through 1.0.411. Newer Cloud versions add more tools; `tools/list` shows the current set. The server
also serves the resource `cloud://account/context` and two prompts,
`draft-posts` and `weekly-results`. It does not offer sampling.

Each tool has one classification. A Read tool returns data and changes
nothing in your content, connections, schedules or uploads. A Write tool
changes something in your Blowhorn account. A Sensitive write would
purchase, send, share, approve or publish; no hosted tool is one. No
tool both reads and writes under a read's name.

Every tool call, read or write, is recorded as an event in your Blowhorn
activity, which `getEvents` lists: the tool, the outcome and the
arguments, with every value under a secret-named key redacted. Recording
is best effort and never delays or changes a result. A call refused by
the gateway's rate limit, or with `401`, records nothing. That event is
the only thing a Read leaves behind.

| Tool | Classification | Scope needed | What it does | Side effects |
|------|----------------|--------------|--------------|--------------|
| `getConnections` | Read | None beyond sign-in | Lists your connections, such as your connected social profiles, with a count by status | None beyond the activity event |
| `getEvents` | Read | None beyond sign-in | Lists your activity events | None beyond the activity event |
| `listContentItems` | Read | None beyond sign-in | Lists the content items in your queue | None beyond the activity event |
| `getContentItem` | Read | None beyond sign-in | Returns one content item | None beyond the activity event |
| `listSchedules` | Read | None beyond sign-in | Lists your schedules | None beyond the activity event |
| `getScheduleById` | Read | None beyond sign-in | Returns one schedule | None beyond the activity event |
| `getPlatformSessions` | Read | None beyond sign-in | Lists where each social account is signed in ([Where an account is signed in](#where-an-account-is-signed-in)) | None beyond the activity event |
| `getChromeProfileMappings` | Read | None beyond sign-in | Lists the computers you can see in the organization, each with the Google Chrome profiles mapped there and the Blowhorn profiles and platforms they serve ([Chrome profile mappings in your account](/docs/reference/chrome-profile-mappings/)) | None beyond the activity event |
| `getMediaAssetQuota` | Read | None beyond sign-in | Returns the upload limits, the storage in use and your Google Drive connections | None beyond the activity event |
| `listMediaAssets` | Read | None beyond sign-in | Lists your uploaded images and videos | None beyond the activity event |
| `getMediaAsset` | Read | None beyond sign-in | Returns one uploaded image or video and its status | None beyond the activity event |
| `getOrgSchedulePause` | Read | None beyond sign-in | Returns whether the organization's scheduled work is paused | None beyond the activity event |
| `getOrgScheduleStop` | Read | None beyond sign-in | Returns whether the organization's scheduled work is stopped | None beyond the activity event |
| `insertContentItem` | Write | `content:write` | Saves a new content item | Adds an item to your queue. It stays a draft unless marked ready (`data.approved` true); the desktop app posts a ready item on your own schedule, and it waits for a person's approval only where the organization's plan includes approval. Counts toward the organization's daily cap on items created by AI apps. Records the activity event |
| `updateContentItem` | Write | `content:write` | Changes a saved content item | Changes the stored item, which then goes out, or waits for approval, the same way. Records the activity event |
| `updateContentItemFields` | Write | `content:write` | Changes some fields of a saved content item | Changes only those fields of the stored item. Records the activity event |
| `retractContentItem` | Write | `content:write` | Retracts a saved content item | Takes the item out of what the desktop app will post. Records the activity event |
| `createMediaAsset` | Write | `content:write` | Starts the upload of an image or video and answers a one-file upload URL for your Google Drive | Records a `pending` asset, which counts toward the pending upload caps. The file itself lands in your own Google Drive when the agent sends the bytes. The upload URL in the result is a grant: whoever holds it can send that one file until it expires, so a client must never store, log or show it. Records the activity event |
| `completeMediaAsset` | Write | `content:write` | Checks the uploaded file against its declared size, type and SHA-256 | Makes the asset `ready`, so a content item can name it. A file that fails the check is rejected and moved to the trash in your Google Drive. Records the activity event |
| `createSchedule` | Write | `schedule:write` | Creates a schedule | Adds a schedule. The desktop app still does the posting from your computer. Records the activity event |
| `updateSchedule` | Write | `schedule:write` | Changes a schedule | Changes the stored schedule. Records the activity event |
| `updateOrgSchedulePause` | Write | `controls:write` | Pauses or resumes the organization's scheduled work | Changes the organization's pause setting. Records the activity event |
| `updateOrgScheduleStop` | Write | `controls:write` | Stops or releases the stop on the organization's scheduled work | Changes the organization's stop setting. Records the activity event |

`getConnections`, `getEvents`, `listContentItems`, `getContentItem`,
`listSchedules`, `getScheduleById` and `getPlatformSessions` let a client
review your queue, a post, your activity, your connections, where your
social accounts are signed in and your schedules.
`getChromeProfileMappings` shows which Google Chrome profiles are mapped
on which computer. The media reads and writes are for attaching an image
or video, as in [Upload images and video](#upload-images-and-video).

The ten writes are Write, not Sensitive write: they change what is
saved in your account, and none of them purchases, sends, shares,
approves or publishes. No hosted tool publishes directly, approves an
item or runs anything. The schedule tools create or change schedules
and pause or stop an organization's scheduled work, but the desktop app
still does the posting from your computer. There is no hosted delete
tool.

Cloud redacts every value under a secret-named key before a result
leaves, so no result carries a password, token, cookie or credential.
One result is a grant all the same: the `upload.url` that
`createMediaAsset` returns lets its holder send that one file to your
Google Drive until `upload.expiresAt`. Treat it as a secret: a client
must never store, log or show it, or put it in a content item.

Every tool also carries the standard MCP annotations, set from the kind
of request it makes and never written by hand. Every tool has
`openWorldHint` false. A read has `readOnlyHint` true, `destructiveHint`
false and `idempotentHint` true. A write has `readOnlyHint` false and
`destructiveHint` false; its `idempotentHint` differs by tool.

#### Inputs and outputs

`tools/list` is the source of truth for the inputs: it serves each
tool's full `inputSchema` (JSON Schema), with its title, description and
annotations. The table names the main arguments. Every tool also takes
an optional `organizationId`, the organization the call acts in; left
out, your selected organization applies, or your only one.

A result is the JSON Cloud answered, as one text block, and as
`structuredContent` too when it is a JSON object. No tool advertises an
`outputSchema`. A result larger than 2 MB is not returned: the call
answers a tool error. A content item has the shape in the
[content item contract](/docs/reference/content-item-contract/).

| Tool | Inputs | Output |
|------|--------|--------|
| `getConnections` | Optional: `kind`, `status`, `type`, `name`, `search`, `filter`, `order`, `page`, `pageSize` | A page of connections, with a count by status |
| `getEvents` | Optional: `scope` (`user`, the default, or `organization`, which needs permission to administer the organization), `search`, `filter`, `order`, `page`, `pagesize` | A page of activity events |
| `listContentItems` | Optional: `search`, `profile`, `threadId` (one whole thread), `order` (`rowNumber`, `createdAt` or `updatedAt`), `page`, `pageSize` | A page of content items |
| `getContentItem` | Required: `contentItemId` | The content item |
| `listSchedules` | Optional: `workspaceId`, `status`, `search`, `order`, `page`, `pageSize` | A page of schedules. A schedule that is running names the connection that runs it |
| `getScheduleById` | Required: `scheduleId` | The schedule |
| `getPlatformSessions` | Optional: `platform`, `handle`, `installationId`, `state`, `page`, `pageSize` | A page: `locations`, `page`, `pageSize` and `totalCount` ([Where an account is signed in](#where-an-account-is-signed-in)) |
| `getChromeProfileMappings` | Optional: `installationId`, `appProfileId`, `ownerUserId`, `page`, `pageSize` | A page of computers, each with its mapped Google Chrome profiles. Never a cookie, token, credential, folder path or Google account email |
| `getMediaAssetQuota` | None of its own | The accepted content types, the size, retention and storage limits, the storage in use, the `backends` served and `driveConnections` |
| `listMediaAssets` | Optional: `status` (`pending`, `ready`, `rejected` or `expired`), `search`, `order` (`createdAt`, `expiresAt` or `bytes`), `page`, `pageSize` | A page of media assets |
| `getMediaAsset` | Required: `mediaAssetId` | The media asset with its status and, when rejected, its `rejectionReason`. No upload or download URL |
| `getOrgSchedulePause` | Required: `orgId` | Whether the organization's scheduled work is paused, with `pausedAt`, `pausedBy` and `reason` |
| `getOrgScheduleStop` | Required: `orgId` | Whether the organization's scheduled work is stopped, with `stoppedAt`, `stoppedBy`, `reason` and `raisedPause` |
| `insertContentItem` | Required: `profile`. Optional: `data` (the content values), `mediaAssetIds`, `idempotencyKey` (sent to Cloud as the `Idempotency-Key` header), `threadId` with `threadIndex`, `replyToId`, `rowNumber`, `rulesOfEngagement`. Leave `approvalPolicy` out: an AI app that sets it is refused | The saved content item |
| `updateContentItem` | Required: `contentItemId`, `profile`, `expectedFingerprint` (from the latest read). Optional: `data`, `mediaAssetIds`, `rowNumber`, `rulesOfEngagement`. Leave `approvalPolicy` out, or send the stored value | The saved content item |
| `updateContentItemFields` | Required: `contentItemId`, `expectedFingerprint` (from the latest read). Optional: `data` (only the keys to change; a key sent as null is removed), `profile`, `rowNumber`, `mediaAssetIds`. Leave `approvalPolicy` out: an AI app that changes it is refused | The saved content item |
| `retractContentItem` | Required: `contentItemId`. Optional: `expectedFingerprint`, `reason` | The content item, no longer ready and held for approval |
| `createMediaAsset` | Required: `backend` (`gdrive`), `contentType`, `bytes`, `sha256`, `locationStripped`. Optional: `connectionId`, `name`, `retainUntil` | The `pending` media asset and an `upload` object: `method`, `url`, `headers` and `expiresAt` |
| `completeMediaAsset` | Required: `mediaAssetId` | The media asset, now `ready` |
| `createSchedule` | Required: `name`, `action`. Optional: `params`, `runAt`, `recurrence`, `timezone`, `workspaceId`, `dryRun`, `paused`, `enabled`, `status`, `idempotencyKey` (sent to Cloud as the `Idempotency-Key` header) | The created schedule |
| `updateSchedule` | Required: `scheduleId`, `name`, `action`. Optional: `params`, `runAt`, `nextRunAt`, `recurrence`, `timezone`, `paused`, `enabled`, `status`, `dryRun`, `expectedUpdatedAt` (the `updatedAt` of the latest read) | The changed schedule |
| `updateOrgSchedulePause` | Required: `orgId`, `paused`. Optional: `reason` | The organization's pause setting |
| `updateOrgScheduleStop` | Required: `orgId`, `stopped`. Optional: `reason` | The organization's stop setting |

#### Permissions

Every tool runs as the user who authorized the client, with that user's
organization membership and permissions in Blowhorn. Connecting a client
adds no permission: a tool returns only what you could see yourself, and
a write changes only what you could change yourself. An organization you
do not belong to answers as not found. An OAuth scope can narrow a
connection further ([A read-only connection](#a-read-only-connection));
it never widens one. The gateway and the tools filter nothing of their
own.

#### A read-only connection

Reads need no scope beyond your sign-in. Each write needs a write
scope, named in the Scope needed column: `content:write` for the
content and media writes, `schedule:write` for `createSchedule` and
`updateSchedule`, and `controls:write` for `updateOrgSchedulePause` and
`updateOrgScheduleStop`. So an OAuth connection that is granted only
`content:read` is a read-only connection: it can call the thirteen
reads, and each of the ten writes is refused with `403 insufficient_scope`.
The authorization server offers `content:read` and `content:write`
beside the sign-in scopes (`openid`, `offline_access`, `offline`), so a
client can ask for the read scope alone.

This is how production Cloud 1.0.414 behaves. Cloud's next release also
checks each read's own scope (layer5io/meshery-cloud#6604); the Scope
needed column will name those scopes when it ships.

The client decides which scopes to ask for. Blowhorn's consent screen
is one allow or deny for everything the client asked for; it has no
switch that removes `content:write` from a request.
A connection is read-only when the client asks for `content:read`
without `content:write`. When a client asks for both and you allow it,
the connection can write.

This limit belongs to an OAuth sign-in. A Blowhorn API token sent as a
Bearer header acts with your own permissions and is not narrowed by an
OAuth scope, so a Bearer token is never a read-only connection.

#### What the writes do

The content writes (`insertContentItem`, `updateContentItem`,
`updateContentItemFields` and `retractContentItem`) add or change
content items and do not publish, approve or run anything. The schedule
writes create or change schedules and pause or stop an organization's
scheduled work. The desktop app posts an item only when it passes two
gates: it is marked ready (`data.approved` true, the `Approved?`
column) and it is not held for approval (the item's `approved` is not
false). Approval before publishing is a plan entitlement
([Pricing](https://blowhorn.ai/pricing)) that no plan includes yet:
until the organization's plan includes it, an item they write is not
held, so one written with `data.approved` true is posted on your own
schedule and one written without it waits as a draft until a person
marks it ready in the app. Once the plan includes it, those writes are
held until a person approves them, whatever `data.approved` says, and
read as `held` in the app and in `content list`. Each organization has a daily cap on
items created by AI apps; a create past it answers `429`. Send the
`idempotencyKey` argument on `insertContentItem` so a retry is safe.
Send `expectedFingerprint`
from the latest read on `updateContentItem`; a stale value answers 409
and changes nothing. A token without `content:write` is refused with
`403 insufficient_scope`. Where a tool needs an organization, pass it
as the `organizationId` argument. `createMediaAsset` and
`completeMediaAsset` upload a file and post nothing: an upload goes out
only when a content item names it in `mediaAssetIds`.

#### Status handling

A call can fail in two places, and a client has to read both.

The request itself can be refused, with an HTTP status. The tool did not
run:

| HTTP status | When | What to do |
|-------------|------|------------|
| `401` | No Bearer token, or one that is expired, revoked or not valid. The answer carries `WWW-Authenticate: Bearer` with a `resource_metadata` URL, the OAuth challenge | Sign in again through OAuth, or send a current token |
| `403` `insufficient_scope` | The OAuth token does not carry the scope the tool needs (a write without `content:write`, for example). The `WWW-Authenticate` header names the scope. Nothing ran | Authorize again with that scope, or keep the connection read-only |
| `408` | The gateway did not receive the whole request body in 20 seconds (`blowhorn-mcp-1014`). Nothing was sent to Cloud | Send the request again |
| `429` | The gateway's rate limit (`blowhorn-mcp-1010`). The answer carries `Retry-After`, and nothing was sent to Cloud | Wait the seconds in `Retry-After`, then retry |
| `502` | The gateway could not connect to Cloud (`blowhorn-mcp-1011`), or Cloud answered a redirect, which the gateway never follows (`blowhorn-mcp-1013`) | Retry after a pause, waiting longer each time |
| `503` | Cloud could not check the token (`temporarily_unavailable`, with `Retry-After: 5`), or the gateway's rate limiter is unavailable. Nothing ran | Wait the seconds in `Retry-After` when the answer carries it, else pause, then retry |
| `504` | Cloud did not start to answer in 20 seconds (`blowhorn-mcp-1012`) | Retry after a pause. A write may have gone through: read the item first, or repeat `insertContentItem` with the same `idempotencyKey` |

The gateway's `blowhorn-mcp-NNNN` codes are in the
[Error codes table](https://github.com/blowhorn-ai/blowhorn-mcp/blob/master/hosted/README.md#error-codes)
of the gateway's own README.

Or the tool ran and was refused. That is a tool error: the HTTP status
is `200`, and the JSON-RPC result has `isError` true. When Cloud refused
the call, the text starts `Cloud answered <status>.` and goes on with
Cloud's message. No header from Cloud's refusal reaches the client, so
there is no `Retry-After` to read: the wait is in the table.

| Tool error | When | What to do |
|------------|------|------------|
| Invalid arguments | The arguments do not fit the tool's `inputSchema`. The text names each problem, and Cloud was not called | Fix the arguments |
| `Cloud answered 400.` | A value was not accepted, such as an id that is not a UUID or a `mediaAssetIds` entry that is not `ready` | Fix the request; the same call fails again |
| `Cloud answered 403.` | Your own permissions do not allow the call, such as `getEvents` with `scope` `organization` without permission to administer the organization, or an `approvalPolicy` an AI app may not set | Change the request, or ask an administrator of the organization |
| `Cloud answered 404.` | Not found, or you are not a member of the organization named | Check the id and the `organizationId` |
| `Cloud answered 409.` with `structuredContent.code` `organization_selection_required` | You belong to several organizations and named none. `structuredContent.choices` lists them, each with an `id`, a `name` and a `description` | Call again with one `id` as `organizationId` |
| `Cloud answered 409.` | `updateContentItem` sent a stale `expectedFingerprint`, or a media asset's state does not accept the call. Nothing changes | Read the item or the asset again, then retry |
| `Cloud answered 429.` | The organization's daily cap on items created by AI apps, or a pending upload cap (`meshery_cloud-3882`) | For the daily cap, stop creating items until the cap resets; it is counted by day. For a pending upload cap, complete or wait out the pending uploads, and retry no sooner than 60 seconds later |
| `Cloud answered 5xx.`, `Cloud did not answer within 20 seconds.` or `Could not reach Cloud.` | Cloud failed or timed out inside the call | Retry after a pause. For a write, read the item first or reuse the `idempotencyKey` |
| `Cloud's answer is larger than 2 MB.` | The result is past the size limit | Ask for a smaller page |

A tool name the server does not serve is a JSON-RPC error, `-32602`
`Unknown tool.`, with HTTP status `200`.

The gateway allows 60 tool calls a minute for each token and 1200
requests a minute for each network address. Past either, it answers
`429` with `Retry-After` set to the seconds left in the window, and the
refused request is not sent to Cloud. A refusal from Cloud carries an
error code in its text, such as those in the
[upload error table](#upload-images-and-video).

### Upload images and video

An agent can attach an image or video to a content item. The bytes go
from the agent straight to your own Google Drive; Cloud never carries
them. The five media tools are `getMediaAssetQuota`, `listMediaAssets`
and `getMediaAsset` (reads) and `createMediaAsset` and
`completeMediaAsset` (writes, `content:write`). Only the `gdrive`
backend is served.

Before the first upload, connect Google Drive once, in a browser,
through `GET /api/integrations/gdrive/authorize` on the same Cloud host
you are signed in on (production and staging are different hosts, and a
connection on one is not on the other). The agent cannot do this step
and never signs in to Google.

The flow:

1. `getMediaAssetQuota` lists the limits below and `driveConnections`,
   your live Drive connections (an empty array, never null, when there
   is none). `connectionId` is optional on create: omitted, your single
   live Drive connection is used. None named and none exist is `404`
   `meshery_cloud-3880`; several and none named is `400`
   `meshery_cloud-3871`, so pass one `id` from `driveConnections`.
2. `createMediaAsset` with `contentType`, `bytes`, `sha256`,
   `locationStripped` (`false` unless the agent removed location
   metadata before hashing) and `backend` `gdrive`. It answers a
   `pending` asset and an `upload` object: a Google resumable session
   `url`, `headers` and `expiresAt`.
3. `PUT` the bytes to that session URL in one request, with the
   `Content-Type` from `upload.headers` and no `Authorization` header.
   Cloud is not in this path. The session URL is a one-file grant:
   never store it, log it or put it in a content item.
4. `completeMediaAsset` checks the stored file against the declared
   size, type and SHA-256 and makes the asset `ready`. Completing a
   `ready` asset again is `200` and changes nothing, so a retry is
   safe. A `409` `meshery_cloud-3881` means the file is not in Drive
   yet: the asset stays `pending`, retry after the upload finishes.
5. `insertContentItem` or `updateContentItem` with `mediaAssetIds`: at
   most 20 distinct `ready` assets of the organization, or the write is
   `400` `meshery_cloud-3879`.
6. The desktop app posts the item on your own schedule once it is
   marked ready (`data.approved` true) and not held for approval. There
   is no hosted approve, post or run tool. Until the
   organization's plan includes approval before publishing, the item is
   not held, so `data.approved` alone decides.

When the desktop app posts the item, it reads each asset again, downloads
it and attaches it in place of the item's links: an item with
`mediaAssetIds` posts those files, never its `image_url`, `video_url` or
`gdrive_link`. One file per post on X, LinkedIn, Bluesky, Instagram,
TikTok and YouTube; Reddit, Hacker News, Slack, GitHub and Facebook take
none. An item whose assets cannot be posted (not completed, expired,
deleted, too large or of a type the platform does not take) fails alone
with a typed reason, such as `media_asset_not_ready`, stays queued and is
never posted as text alone. The codes are in
[Media assets on a post](/docs/reference/content-queue/#media-assets-on-a-post).

`updateMediaAsset`, delete, download and the signed content relay are
not hosted tools: changing retention can shorten it, which acts as a
delete, and a download URL is a bearer grant that an AI app must not
hold. A `rejected` or `expired` asset, or one past its `retainUntil`,
answers `409` `meshery_cloud-3874` to a complete.

Limits (defaults; `getMediaAssetQuota` is the source of truth for the
caller):

| Limit | Default |
|-------|---------|
| Content types | `image/png`, `image/jpeg`, `image/gif`, `image/webp`, `image/heic`, `video/mp4`, `video/quicktime`, `video/webm` |
| Largest image | 20 MiB |
| Largest video | 2 GiB (the schema also caps one `PUT` at 5 GiB) |
| Upload window | 86400 seconds from create |
| Retention | 30 days by default, 90 days at most |
| Storage per organization | 50 GiB (`bytesLimit`; 0 means no limit). `bytesUsed` is `null` when it could not be measured, never a made-up 0 |
| Pending uploads | 10 per OAuth client and 25 per user (0 means no cap) |
| Request rate (`media_assets`) | 10 requests per second, burst 200 |

Past a pending cap, create is refused with `429` `meshery_cloud-3882`.
Complete or wait out the pending assets, and retry no sooner than 60
seconds later.

Errors (`meshery_cloud-3870` to `meshery_cloud-3882`). Through MCP each
one arrives as a tool error, not as an HTTP status: the result has
`isError` true and its text starts `Cloud answered <status>.`, with the
status in the HTTP column ([Status handling](#status-handling)). No
`Retry-After` header reaches the client:

| Code | HTTP | Meaning |
|------|------|---------|
| `meshery_cloud-3870` | 400 | The id in the path is not a UUID |
| `meshery_cloud-3871` | 400 | Invalid payload, including several Drive connections with none named |
| `meshery_cloud-3872` | 404 | Not found, or the caller is not a member of the organization |
| `meshery_cloud-3873` | 409 | The upload would exceed `bytesLimit` |
| `meshery_cloud-3874` | 409 | The asset's status does not accept the call |
| `meshery_cloud-3875` | 409 | Complete rejected the file for its size, type or checksum (the file is trashed) |
| `meshery_cloud-3876` | 502 | Google Drive refused or failed |
| `meshery_cloud-3877` | 403 | The content URL signature is bad or has lapsed |
| `meshery_cloud-3878` | 500 | A database, key or `SERVER_BASE_URL` failure |
| `meshery_cloud-3879` | 400 | A `mediaAssetIds` entry is not a live `ready` asset of the organization |
| `meshery_cloud-3880` | 404 | `connectionId` is not the caller's live Drive connection, or none was named and the caller has none |
| `meshery_cloud-3881` | 409 | Complete while the file is not in Drive yet: retry |
| `meshery_cloud-3882` | 429 | Too many pending uploads |

A token without `content:write` is refused with `403` `insufficient_scope`
before any of these.

### Where an account is signed in

`getPlatformSessions` answers "where is X @blowhorn_ai signed in?". The tool
is a Read and needs no scope beyond your sign-in. When a Blowhorn desktop
app reports the browser sign-ins it holds, the tool lists the matching ones:
the computer (connection id, install id, host name, status and last heartbeat)
and the session (platform, handle, `signed_in`, `signed_out` or `unknown`,
when it was last verified, the Blowhorn profile and the Google Chrome profile
that hold it).

Name the organization with `organizationId` (otherwise your selected one),
and narrow the answer with `platform`, `handle`, `installationId` and
`state`, which is one of `signed_in`, `signed_out` or `unknown`. Results come
back in pages: ask for one with `page` and `pageSize` (`page` starts at 0).
The answer carries `locations`, each one account signed in on one computer (a
`desktop` and a `session`), the `page` and `pageSize` it used, and
`totalCount`, the number of matches across all pages. It never returns
cookies, tokens, credentials or the Google account email of a Google Chrome
profile.

Your Blowhorn account decides who sees what, with the same organization membership and
permission checks as `getConnections`: you get only your own computers, or
every computer in the organization if you administer it; an organization you do
not belong to answers as not found. The gateway and the tool filter nothing.

An empty answer means no computer has reported that account yet, not that it is
signed out. A session is only as fresh as its `lastVerifiedAt`, and a computer
that is offline still shows its last report.

The gateway is stateless: every MCP message is its own JSON-RPC `POST` to
the server URL. Opening the URL in a browser shows a short page that names
the server URL to copy. Any other `GET` without a token answers the `401`
OAuth challenge as JSON, such as `Bearer token required`. That is by design; see
[Opening the gateway URL in a browser](/docs/how-to/set-up/connect-mcp-client/#opening-the-gateway-url-in-a-browser).
`GET /healthz` answers `{"ok": true, ...}` without calling Cloud, so use it to
check that the gateway is up.

If a token you send through this gateway leaks, see
[Revoke a leaked token](/docs/how-to/set-up/connect-mcp-client/#revoke-a-leaked-token).

## Checking it

```bash
make mcp-generate   # verify the tool list and its output schemas cover the bundle
make mcp-test       # run the server's tests
```

Those targets need a checkout. With the app, run
`~/.local/bin/blowhorn-mcp --version` and
`~/.local/bin/blowhorn-mcp --list-tools`.

`--list-tools` prints the tool list as JSON and `--check-coverage`
runs the same coverage check on its own, both without serving. The
check fails, naming each offender, when an operation in the bundle has
no tool (a hidden one counts only when opted in), when a tool whose command has a JSON result has no output
schema, when an output schema uses a keyword the server cannot
enforce, or when a field under a secret-named key would reject
`"[redacted]"` and is not a boolean, null, `enum` or `const`, or marked
`x-mcp-not-secret` (named by tool and schema path, such as
`diagnostics_send #/properties/token_configured`). Mark a field in its
component's source YAML under `schemas/components/`, with a one-line
reason, then run `make schemas-bundle`. The server runs the same check
at startup and does not start when it fails. Both
also check the [metric catalog](#metrics) in the bundle, and refuse
one that does not conform, as serving does. With metrics on, read
them with `curl -s http://127.0.0.1:9465/metrics`. A tool
call may run at most 600 seconds by default
(`BLOWHORN_MCP_TIMEOUT`, or `--timeout`, changes that); see
[Options and environment](#options-and-environment).

The process is also checked under a real third-party client: GitHub
Copilot CLI 1.0.116 opened a stdio session with it on 2026-11-26,
negotiated protocol 2025-11-25 and listed its tools. The live check
is `tests/test_copilot_cli_mcp_live.py`, and its hermetic half is the
contract suite's `mcp-call-*` cases (`make contract-tests`): a read
call answers, a state-changing call dry-runs, and one with no dry-run
path refuses without confirmation. That check exercises the process. Clients still
connect to the hosted server.

## Catalog listings

The server is listed in the
[official MCP Registry](https://registry.modelcontextprotocol.io/) as
`io.github.blowhorn-ai/blowhorn`, status `active`, and its launcher is on
npm as [`blowhorn-mcp`](https://www.npmjs.com/package/blowhorn-mcp). It is also
in the [Gemini CLI extensions gallery](https://geminicli.com/extensions/?name=blowhorn-aiblowhorn-mcp)
as `@blowhorn-ai/blowhorn-mcp`, built from the repository's
`gemini-extension.json`; see
[Gemini CLI](/docs/how-to/set-up/connect-mcp-client/#gemini-cli).
The registry lists versions from 0.1.1 on, and npm from 0.1.0 on. As of
2026-12-05 the latest on npm is 1.4.1, and the registry's latest row is
1.4.1. That registry row lists the hosted remote,
`https://mcp.blowhorn.ai`, and no stdio package, as the `server.json`
in the repository does. The commands below print the current versions.

Version 1.0.0 is the first stable release of the launcher. It adds no
launcher features over 0.1.4. It moves the launcher and the registry
entry to Apache-2.0 (0.1.4 on npm still says AGPL-3.0-only), and it
changes the hosted endpoint's rate limiter. The launcher needs Node.js
20 or later.

The listing input, `server.json`, lives in the public
[blowhorn-mcp repository](https://github.com/blowhorn-ai/blowhorn-mcp)
beside the source of the npm launcher. It carries the npm launcher's
version, not the Blowhorn release's, and each registry publish pairs with
an npm publish of the same version. Other public catalogs are not
listed yet beyond the Gemini CLI gallery. Arcade does not list Blowhorn in its public catalog. An
Arcade user adds the hosted URL as a Remote MCP; see
[Arcade](/docs/how-to/set-up/connect-mcp-client/#arcade). A public Arcade
partner or Registry listing has not been submitted. A listing in the
Meta Muse connector directory is planned and Blowhorn is not listed
there yet; until then a Muse user adds the hosted URL as a custom
connector, as in
[Muse](/docs/how-to/set-up/connect-mcp-client/#muse).

To check the listing yourself:

```sh
npm view blowhorn-mcp version
curl -s "https://registry.modelcontextprotocol.io/v0.1/servers?search=blowhorn"
```

The first prints the latest npm version. The second lists the registry
entries; the one named `io.github.blowhorn-ai/blowhorn` with
`"isLatest": true` is the current one.

See also the [CLI reference](/docs/reference/cli/) for the commands themselves,
[Create an account as an agent](/docs/how-to/set-up/create-an-account-as-an-agent/)
for command-line account sign-up,
[Connect an AI assistant over MCP](/docs/how-to/set-up/connect-mcp-client/)
for the client-by-client setup steps, and
[Settings and configuration](/docs/reference/configuration/) for the config and
environment the server's subprocesses inherit.
