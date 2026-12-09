---
title: "Approve posts an AI app wrote"
description: "Review the posts your Blowhorn account holds for approval, and approve or deny each one, in the desktop app or with the CLI."
weight: 25
---

When your organization requires approval before publishing, a post an AI
app writes through the [hosted MCP server](/docs/explanation/mcp-and-safety/)
is held in your Blowhorn account until a person decides it. Nothing posts
while it is held. This page shows how to find those posts and decide them.

## What approving does

A post is posted only when two things are true (the
[two gates](/docs/reference/content-queue/#two-gates)):

1. It is **marked ready**: its `Approved?` is `yes`.
2. Nothing **holds** it for approval.

Approving a request lifts the hold, and nothing else. If the post is not
marked ready, it stays a draft until someone marks it ready. Denying a
request keeps the post held: it will not post as it is. Editing or deleting
the post closes its request, and an edit that leaves it unapproved opens a
fresh one.

AI apps can't approve posts, their own or anyone's. A decision needs a
person's own sign-in and the **Decide Content Item Approvals** permission in
your organization. An AI app connected over MCP can see what waits, with the
`listRequests` and `getRequest` tools and the `approvals:read` scope, so it can
tell you a post is held; it has no tool that decides one.

## In the desktop app

1. When posts are held, Home shows **Review N held posts** under **Needs
   you**, and the rail marks Home with a dot.
2. Choose **Review N held posts** (N is how many wait; **Review 1 held
   post** for one). It opens **Held
   for approval**. The list shows, for each post, who wrote it
   and whether an AI app did (with the app's client ID), when, the platform
   and profile it posts as, and what it says. A post that is not marked
   ready says so before you decide.
3. Choose **Approve** or **Deny**. A note at the bottom right of the window
   says what happened, and the next post's button takes the focus. When
   nothing is left, the list says **Nothing is held for approval** and the
   **Needs you** row and the dot go away. After approving a draft, open it in **Activity** and
   choose **Approve** in its footer: that marks it ready, so it can post.

The list reads your account again each time you come back to the Blowhorn
window, and after each decision.

## With the CLI

List what is waiting (pending requests, newest first):

```bash
blowhorn approvals list
blowhorn approvals list --status all --json
```

Approve or deny one by its ID, with an optional note the writer can read:

```bash
blowhorn approvals approve 0193a0b2-7c1d-7e4f-8a90-1b2c3d4e5f61
blowhorn approvals deny 0193a0b2-7c1d-7e4f-8a90-1b2c3d4e5f62 --note "Not on brand"
```

Then mark a draft ready, if it is not:

```bash
blowhorn content approve 21
```

`--dry-run` shows the request as it is and decides nothing. A run that is an
agent, or has no terminal, is refused: deciding is a person's act. See
[`blowhorn approvals`](/docs/reference/cli/approvals/) for every option.

## See which AI apps can connect

Settings > Connections > **Connected AI apps** shows the MCP address AI apps
connect to, with a Copy button. Your Blowhorn account doesn't list the AI
apps connected to it, or let you disconnect one from Blowhorn, yet. To end an
app's access, disconnect Blowhorn in that app's own settings.
