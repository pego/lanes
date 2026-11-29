# How Lanes works

Claude Desktop and the ChatGPT app each support one signed-in account.
Lanes gets around that without patching anything. This page explains how,
from the single flag it all rests on to the small fixes that make the result
feel like a native Mac app. Most of it is the same for both apps; what's
different about ChatGPT has [its own section](#chatgpt).

[← Back to the README](../README.md)

---

### One flag

Claude Desktop is an Electron app, and Electron honors Chromium's
`--user-data-dir` flag. Point it at a different folder and Claude starts
with a different everything: login, chats, settings, projects, MCP
connectors. That folder is a profile. The rest of Lanes is about making
"launch Claude with this flag" behave like a real app.

### A profile is a folder

```
~/Library/Application Support/Lanes/
├── profiles/
│   ├── Work/                 ← Claude's data for the Work profile
│   │   ├── .lanes-color      ← "blue"
│   │   └── claude-config/    ← its own Claude Code config
│   ├── Work (ChatGPT)/       ← a ChatGPT profile also called Work
│   │   ├── .lanes-provider   ← "chatgpt"
│   │   ├── .lanes-name       ← "Work"
│   │   └── codex-home/       ← its own Codex home (CODEX_HOME)
│   └── Personal/
├── apps/                     ← per-profile clones of Claude.app and ChatGPT.app
├── usage.json · usage.tsv    ← the latest usage, for the widget and CLI
└── usage-history.json        ← 30 days of readings, for the chart
```

There's no registry, database or state file. The window, the menu bar, the
widget and the CLI all discover profiles by listing `profiles/` when they
need to. The color lives inside the profile folder, so it travels with it.

### Names, and the same name on two apps

A profile's folder is its identity, and it never moves: its data, its
Claude Code config (whose Keychain item is named after the config folder's
path) and its usage history all hang off it. Its name is the folder's
name, unless a `.lanes-name` file in it says otherwise.

A name is unique within one app, not across them, so "Work" can be a
Claude profile and a ChatGPT one. The first gets the folder `Work`; the
second gets `Work (ChatGPT)`, with `.lanes-name` saying "Work". Renaming
(`lanes rename`) only rewrites `.lanes-name` and renames the profile's
clone and launcher, which go by name ("Claude Work", "ChatGPT Work"), so
nothing else moves. Profiles from before 1.0 have no `.lanes-name` and
need no change.

Wherever its app isn't shown, a shared name comes with it: a
notification says "Work · ChatGPT is at 90%", and only when there are
two Works. On the command line, a name on two apps is never guessed:
`lanes launch work` lists `claude:work` and `chatgpt:work` to pick from.
`lanes claude` and `lanes codex` already say which app they mean.

### Clones, not copies

Every profile runs from its own copy of Claude.app in `apps/`, made with
`cp -c`. That's an APFS copy-on-write clone: it takes about half a second
and almost no disk, because the clone shares its blocks with the original
until one of them changes.

A clone per profile is what makes each profile a separate app to macOS,
with its own Dock tile, its own window list and its own color. The clones
live outside Spotlight's index, so nobody can open one by accident without
its `--user-data-dir`.

### Color without breaking the signature

Changing a signed app's icon file breaks its code signature. Keychain then
stops handing over "Claude Safe Storage", and the profile is logged out.

Lanes doesn't edit the bundle. It sets a **Finder custom icon**
(`NSWorkspace.setIcon`): the app's icon with its plate repainted in the
lane's color and its glyph left as it is. Every app's icon is a plate in
one color with a glyph in another (Claude's a coral plate with a white
glyph, ChatGPT's a white plate with a dark one), so one recolor serves
them all: each pixel is placed on the line between the icon's plate color
and its glyph color, and redrawn at the same point between the lane color
and the glyph color. The plate comes out the lane color exactly, and edges
and shading stay clean. A Finder icon is metadata outside the code seal,
so `codesign --verify` still passes and logins survive. The Dock honors it
too. The window draws its lane icons with the same code, so what you see in
Lanes is exactly what you'll find in the Dock.

**A clone is never changed after it's launched.** macOS App Management
(System Settings → Privacy & Security → App Management) stops an app from
modifying another developer's app once that app has run, and a Finder icon
counts: setting one on a launched clone is refused, and so is clearing its
Finder flag. A refused attempt can leave the bundle marked as having a
custom icon with no icon file, which Finder and the Dock draw as a blue
folder. Lanes is ad-hoc signed, so a permission granted to it wouldn't
survive its next update, and Lanes doesn't ask for one. A copy that has
never run can still be changed, and a launched bundle can still be moved
or deleted. So when a clone's icon has to change, Lanes makes a fresh APFS
copy beside it (from the installed app, or from the clone itself if it
updated past it), icons the copy, checks that the icon took, and swaps it
in. A copy whose icon didn't take is left without the custom-icon mark, so
it shows the app's own icon, never a folder. None of this happens while
the clone is running: a new color waits for its next launch. Launchers are
Lanes' own applets and are rebuilt from scratch, so they don't have this
problem.

Beside each clone, a small stamp records how its icon was drawn. When that
changes (a new color, or a new way of drawing icons, as in 1.0), or the
icon is missing, the clone gets a fresh, re-iconed copy on its next launch.
Launchers are redrawn when a new version of Lanes first opens. The Default
profile is your own install, and Lanes never touches its icon.

### Launching

Everything ends up calling `lanes launch <name>`: the window, the menu bar,
the Spotlight launchers and the widget. If the profile is already running,
Lanes brings its process forward with `NSRunningApplication` instead of
launching again. Claude's second-instance handler would otherwise open a new
window on every click.

If it isn't running, Lanes starts the clone directly, not through `open`.
It passes `--user-data-dir` and a clean, launchd-like environment that
includes `CLAUDE_CONFIG_DIR=<profile>/claude-config`.

That last variable matters more than it looks. `--user-data-dir` only
scopes Electron's own data. The Claude Code that Desktop embeds for its
Code and Cowork tabs would otherwise share `~/.claude`, `~/.claude.json` and
the CLI's Keychain item with every other profile, and with the `claude` in
your terminal. Without the variable, one profile's account can show up in
unrelated CLI sessions.

Lanes finds running profiles by reading each Claude process's
`--user-data-dir` from `ps`. All the instances share one binary, so the flag
is the only thing that tells them apart.

### Strays and the watchdog

Claude's self-update relaunches the app through Squirrel's ShipIt, by
bundle path, with no arguments and no environment. A clone relaunched that
way comes back on the *default* data folder. That means the default account
and the default orange icon, in a window still titled "Claude Work".
Reopening a clone from the Dock's recent items does the same.

`lanes add` installs a LaunchAgent that runs `lanes watch` every three
seconds. It quits any clone running without its `--user-data-dir` and
relaunches it on its own profile, so an update's restart lands on the right
account within moments. `lanes launch` does the same sweep first, and
`lanes watchdog status` shows both the agent and any strays.

### Updates only move forward

Each profile updates itself. Squirrel installs the update into that
profile's own clone, so profiles stay current on their own schedule,
independent of your main Claude and of each other.

On launch, `lanes` only ever moves a clone **forward**:

- **Missing, or older than `/Applications/Claude.app`:** clone it again
  from the original.
- **Newer than the original (it updated itself):** leave it alone. Cloning
  again from an older original would undo the update and trap the app
  downloading it forever. An early version of this tool did exactly that.
- **Same version as the original again** (your main Claude caught up):
  clone it again once. This restores APFS block sharing and the profile
  color, which an update wipes.
- **A new icon** (a new color, or a lost one): a fresh copy, from the
  original when it's the same version and from the clone itself when it's
  newer, as described [above](#color-without-breaking-the-signature).

### Links find their way home

Claude's sign-in hands its token back to the app over a `claude://` link,
and "open in the desktop app" links use the same scheme. Every clone shares
Claude's bundle identifier, so macOS would deliver those links to whichever
Claude it sees first.

The Lanes menu bar app registers itself as the handler for `claude://`
instead. Claude claims the scheme back every time it starts, so a two-second
check claims it again. Each link is then forwarded with
`NSWorkspace.open(_:withApplicationAt:)`, pointed at one profile's clone.
LaunchServices delivers it to the running process of exactly that bundle.

A link is only sent to a clone that is already running on its profile.
Opening a link with a stopped clone would start it bare, on the default
account. So a stopped profile is started through `lanes launch` first, and
the link follows once the profile is up. Link contents are never logged or
shown, because a sign-in link carries its token in the query.

### Reading usage

The numbers are the same ones as Claude's *Settings → Usage*. The menu bar
app reads each profile's claude.ai session cookie from its cookie jar. It
copies the SQLite file first, because Claude keeps the live one locked, and
decrypts the cookie with the "Claude Safe Storage" Keychain key. macOS asks
for that key once. Lanes then calls claude.ai's usage endpoint for each of
the account's organizations until one reports limits.

That endpoint is undocumented and could change without notice. The cookies
are only read: never stored, and never sent anywhere but claude.ai.

After every check, the app writes `usage.json` and `usage.tsv` and asks
WidgetKit to redraw. The widget, `lanes usage` and `lanes launch --best`
only read those files, so they cost no network calls and need no Keychain
access. The widget is a sandboxed extension whose only file access is
read-only access to that one folder.

When a check fails for any reason other than a signed-out session (no
network, claude.ai having a bad minute), the lane keeps the previous numbers
for up to an hour, marked *As of 11:20*, rather than going blank. If every
profile fails in a way that suggests the endpoint itself changed (a 404, a
reply Lanes can't parse, no organization answering), the window and the
panel say so and offer to check for a Lanes update.

The same reply can carry weekly limits for a single model family, such as
`seven_day_opus`. Lanes reads any `seven_day_*` limit that has a value and
shows it in the lane's drawer, so a new one appears without an update.

Every ten minutes or so, a reading also goes into `usage-history.json`,
which keeps 30 days of them. That file drives the chart in each lane's
drawer.

### Forecasts

The forecast is a straight line through two points: the latest reading,
and the oldest one from the last hour (the last day, for the weekly limit),
counting only readings since the current window began, so the drop at the
last reset never counts. It needs a reading at least 15 minutes old (3 hours
for the weekly limit) before it says anything. Extended to the reset time,
that line gives the faint part of each meter; where it crosses 100% before
the reset, it gives *Used up ~15:40 at this pace*, `fiveHourRunsOut` in
`usage.json`, and the pace alert. That alert fires once per window, when
the 5-hour limit will run out within 45 minutes with at least 15 to spare,
or the weekly one within a day with at least 6 hours to spare.

### Spotlight launchers

The "Claude Work" you find in Spotlight is a tiny `osacompile` applet in
`~/Applications` that runs `lanes launch claude:Work`. Each one gets:

- a unique `CFBundleIdentifier`, made from the profile's folder
  (`…profile.work`, `…profile.work-chatgpt`), or LaunchServices treats
  every applet as the same app;
- a tinted icon, with the applet's bundled `Assets.car` removed, because it
  would otherwise override the icon of the running app;
- a fresh ad-hoc signature after these edits.

### Installing and updating Lanes itself

Lanes is ad-hoc signed, not notarized: notarization needs a paid Apple
developer account. Gatekeeper only stops apps that carry the
`com.apple.quarantine` attribute, which browsers add to what they download
and curl doesn't. So:

- **The DMG**, downloaded in a browser, is quarantined, and its first launch
  needs Open Anyway.
- **The curl installer** (`site/install`, served at lanes.pego.tech/install)
  downloads `Lanes.zip` from the latest GitHub release, checks the bundle id
  and that `codesign --verify --deep --strict` passes, then moves the app
  into Applications. Nothing is quarantined, so there's no prompt.
- **Updates** work the same way. The app asks GitHub where
  `releases/latest` redirects (`…/tag/v0.8.0`) shortly after launch and
  every six hours. When there's a newer version, it runs its bundled
  `lanes update`, detached and logging to `~/Library/Caches/Lanes/update.log`.
  That downloads and checks the zip, quits Lanes, moves the old bundle aside
  (putting it back if the swap fails), runs the new version's `lanes setup`
  to repoint launchers and the watchdog, and reopens it.

The check sends nothing but the request for that one URL.

### ChatGPT

The ChatGPT app is an Electron app too, so a ChatGPT profile is the same
idea: a folder, a copy-on-write clone of ChatGPT.app, a launcher and a
color. A `.lanes-provider` file in the folder says `chatgpt`; without one, a
profile is Claude's. The differences:

**Three ways to keep it apart.** ChatGPT's own code takes its data folder
from `CODEX_ELECTRON_USER_DATA_PATH`. Lanes sets that *and* passes
`--user-data-dir`, as OpenAI's own demo launcher does, so a profile stays
separate whichever one a later version honors. The flag is also what `ps`
shows, so it's how Lanes tells running profiles apart. The third is
`CODEX_HOME=<profile>/codex-home`: the Codex home that holds the sign-in
(`auth.json`), sessions and `config.toml`, which would otherwise be the
shared `~/.codex`.

**Updates follow your ChatGPT, forward only.** ChatGPT updates itself with
Sparkle, and a Sparkle relaunch would bring a clone back without its flags,
on the default account. So clones start with `CODEX_SPARKLE_ENABLED=false`
and never update themselves. When your installed ChatGPT updates, each
profile's clone is cloned again on its next launch. The same rules as
[above](#updates-only-move-forward) apply: a clone only ever moves forward.

**Its icon, in the lane's color.** ChatGPT's white plate takes the lane's
color and its dark glyph stays dark, [the same way](#color-without-breaking-the-signature)
as Claude's, set as a Finder custom icon so the signature stays intact.

**Reading usage.** The numbers are the ones ChatGPT shows for Codex. Lanes
reads the access token from the profile's `codex-home/auth.json` and calls
`chatgpt.com/backend-api/wham/usage` with it. Plus reports a 5-hour and a
weekly window, Free one 30-day window. The token is only read: Lanes never
refreshes it, because two programs renewing the same rotating token would
sign the profile out. The app renews it while it runs, so a profile that
hasn't been opened for a while shows *Sign-in expired* until you open it.
The token is never stored, and never sent anywhere but chatgpt.com. No
Keychain access is involved.

When chatgpt.com can't be reached, Lanes falls back to the last limits the
app wrote into its own session logs (`codex-home/sessions/…/*.jsonl`), with
their reset times, marked *As of …* like any older reading.

**Links.** ChatGPT's sign-in returns to the instance that started it through
a local callback, so it needs no help. Its `codex://` links do: connecting
an app finishes with `codex://connector/oauth_callback`, and "open in app"
links use the same scheme. With ChatGPT installed, Lanes claims `codex://`
next to `claude://` and routes each link to a ChatGPT profile, exactly as
described [above](#links-find-their-way-home).

**In the terminal.** `lanes codex <name>` runs the Codex CLI with the
profile's `CODEX_HOME`, so it shares the app's sign-in and sessions. Without
a `codex` on the PATH, it uses the one inside ChatGPT.app.

### What's never touched

Your main Claude keeps using `~/Library/Application Support/Claude`. Lanes
reads that folder only to show the default profile's usage, and never
writes to it. Your main ChatGPT keeps `~/Library/Application Support/Codex`
and `~/.codex`, which Lanes doesn't read or write (`lanes codex default`
runs your plain Codex there, as `codex` would). Profiles start empty and never copy credentials: each one
signs in on its own.
