---
title: "Connect an assistant and read your queue"
description: "Add Blowhorn's hosted MCP server to Claude Desktop and ask it to read your content items."
weight: 30
---

In this tutorial you connect Claude Desktop to Blowhorn's hosted MCP
server. You ask it which tools it has, then you ask it to read your
content items. The read steps below do not post or change anything. It
takes a few minutes.

## Before you start

You need:

- A Blowhorn account. To create one from the command line, see
  [Create an account as an agent](/docs/how-to/set-up/create-an-account-as-an-agent/).
- Claude Desktop, installed and signed in.
- A Blowhorn API token, if Claude Desktop does not finish the OAuth
  sign-in. The steps are in [Get a Blowhorn API
  token](/docs/how-to/set-up/connect-mcp-client/#get-a-blowhorn-api-token).

## 1. Add the hosted server {#section-1-add-the-hosted-server}

1. In Claude Desktop, open **Settings**, then **Developer**, then
   **Edit Config**.
2. Add this entry to `claude_desktop_config.json`. If Claude Desktop
   completes OAuth for the URL, omit the `headers` object. Otherwise
   replace `<token>` with your Blowhorn API token.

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

3. Save the file and restart Claude Desktop.

The other clients, and what to do when sign-in fails, are in
[Connect an AI assistant over
MCP](/docs/how-to/set-up/connect-mcp-client/).

## 2. Ask which tools it has {#section-2-ask-which-tools-it-has}

In a new chat, ask:

> Which Blowhorn tools do you have?

Cloud 1.0.416 and later serve 37 tools, so you should see 37 tools:
27 reads, such as `listContentItems`, `getProfiles`, `listSchedules`
and `listRequests`, and ten writes, such as `insertContentItem` and
`createSchedule`. The [MCP server
reference](/docs/reference/mcp-server/#the-hosted-gateway) lists every
one. A newer Cloud can add more; `tools/list` shows the current set.
If Claude Desktop asked for fewer scopes when you signed in, the tools
it was not granted still show, and a call to one is refused with
`403 insufficient_scope`.
If the list is empty, or the client says it cannot connect, check the
URL and the token, then restart Claude Desktop. A `401` means the
header is missing, the token is no longer valid, or you need to sign
in again.

## 3. Read your content {#section-3-read-your-content}

Ask:

> List my content items and tell me the status of each one you can see.

The assistant calls `listContentItems` and answers from that result.
This step writes nothing.

## 4. Before you let it write {#section-4-before-you-let-it-write}

Stop here for this lesson, and read this before you ask the assistant
to write anything. Each of the ten write tools needs a write scope: the
content and media writes need `content:write`, `createSchedule` and
`updateSchedule` need `schedule:write`, and `updateOrgSchedulePause`
and `updateOrgScheduleStop` need `controls:write`. Four of them save,
change or retract content items and two upload an image or video
through your Google Drive. The other four create or change schedules
and pause or stop an organization's scheduled work.

A content item the assistant marks ready does not wait for your
approval: your desktop app posts it on your own schedule, so a post
your assistant adds goes out when your schedule picks it up. One it
does not mark ready waits as a draft. An upload alone is never posted;
it goes out only when a content item names it. The assistant cannot
publish directly, approve a post or run a job; the app does the
posting. Approval before publishing is a plan feature
([Pricing](https://blowhorn.ai/pricing)), and no plan includes it yet.
Once your plan includes it, what the assistant writes waits for you in
the app's **Held for approval** list
([Approve posts an AI app wrote](/docs/how-to/publish/approve-ai-app-posts/)).

So when you want a post from it later:

1. Ask the assistant to show you the draft in the chat first, and read
   it before you say yes.
2. Then let it write the post, and check it in the app's Content
   screen before your schedule runs. Pause your schedule in the app if
   you want more time.

A connection without `content:write` is refused with
`403 insufficient_scope` when it tries to write content, so a
connection granted only read scopes can only read.

## Related

- [Connect an AI assistant over MCP](/docs/how-to/set-up/connect-mcp-client/) -
  the same hosted URL in every other client
- [MCP server reference](/docs/reference/mcp-server/) - what the hosted
  server serves
