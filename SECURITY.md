# Security policy

Lanes holds the keys to your AI accounts: it reads each profile's session
to show its usage, keeps a Keychain item, clones apps and signs its own launchers, and
updates itself from GitHub releases. Security reports are taken seriously
and handled before anything else.

## Reporting a vulnerability

**Please don't open a public issue.** Report it privately through GitHub:
[**Report a vulnerability**](https://github.com/pego/lanes/security/advisories/new).

Include what you can of:

- what an attacker could do, and what they need first (local access,
  a malicious website, control of a network, …);
- steps to reproduce, or a proof of concept;
- the Lanes version (`lanes version`) and your macOS version.

You'll get an answer within a few days. Once the issue is confirmed, a fix
ships as a regular release, which every installed Lanes picks up within six
hours with automatic updates on (the default), and the advisory is published with credit to you (unless you'd
rather stay anonymous).

## Supported versions

Only the latest release gets security fixes. Lanes updates itself, so
staying on the latest version is the default.

## What's in scope

- reading, leaking or misusing session tokens, cookies or the Keychain item;
- one profile reaching another profile's data;
- the update and install path (`lanes update`, the curl installer);
- anything that runs code from a profile folder, a download or a website.

Bugs in Claude Desktop, ChatGPT, claude.ai or chatgpt.com themselves belong
with Anthropic and OpenAI.
