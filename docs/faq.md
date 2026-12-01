# FAQ

[← Back to the README](../README.md)

---

### Does Lanes touch my existing Claude?

No. Your main Claude keeps its own data in
`~/Library/Application Support/Claude`, and Lanes never writes there. It
only reads that folder's session to show the main install's usage. In
Lanes, that install is the **Default** lane.

### Does Lanes touch my existing ChatGPT?

No. Your main ChatGPT keeps `~/Library/Application Support/Codex` and
`~/.codex`, and Lanes doesn't read or write either. ChatGPT profiles are
always extra lanes; the **Default** lane is Claude's.

### Does it work with ChatGPT?

Yes. With the [ChatGPT app](https://chatgpt.com/download) installed, **New
Profile** asks which app the lane is for. From the Terminal:
`lanes add research --provider chatgpt`. A ChatGPT lane gets its own clone,
sign-in, chats, connectors and Codex home, a launcher called "ChatGPT
Research", and its own usage meters.

### Can a Claude lane and a ChatGPT lane have the same name?

Yes. A name only has to be unique within one app, so the same person can
have a **Work** on Claude and a **Work** on ChatGPT, in the same color if
they like. Each row shows its app's icon, and wherever the app isn't shown,
such as a notification, it reads "Work · ChatGPT". In the Terminal,
`lanes launch work` asks which one you mean: `lanes launch chatgpt:work`.

### Is this against Anthropic's or OpenAI's terms?

Lanes runs the same apps: byte-identical APFS clones with their signature
intact, launched with a documented Chromium flag (plus, for ChatGPT, the
app's own data-folder variables), signed in to accounts you own. Nothing is
patched, injected or intercepted. Usage is read the same way each app's own
usage page reads it, with your own session.

### How much disk do the clones take?

A fresh clone is close to free, thanks to APFS copy-on-write. A clone
becomes a full copy (about 750 MB) once it **updates itself**, because the
update rewrites the bundle and breaks the sharing. That's temporary: as soon
as your main Claude reaches the same version, the profile's next launch
clones it again and the sharing comes back.

### How do I update ChatGPT?

Update your installed ChatGPT as usual. ChatGPT profiles never update
themselves (a self-update would come back on the wrong account), so each one
catches up from your installed ChatGPT the next time it launches.

### A ChatGPT lane says "Sign-in expired"

ChatGPT renews its sign-in while it runs. Lanes only reads it and never
renews it, because two programs renewing the same sign-in would log the
profile out. Open the lane once and its usage comes back.

### How do I update Claude?

You don't have to do anything. Each profile installs Claude's updates by
itself, into its own clone, on its own schedule. If a profile says "Update
available", let it restart as usual. The watchdog makes sure it comes back
on the right account. A profile whose clone falls behind your main Claude
catches up the next time it launches, and the window's footer tells you
when that's the case.

### Claude updated while I was using it, and came back on the wrong account

That's the update's relaunch landing on the default data folder. The
watchdog notices within about three seconds, quits that instance and
relaunches the profile properly, which also restores its color. If it
didn't, check `lanes watchdog status`.

### The sign-in link opened in the wrong Claude

Make sure **Send claude:// links to the right profile** (with ChatGPT
installed: **claude:// and codex://**) is on in Settings and that Lanes is
running. Without it, macOS hands the link to whichever
Claude is running, so quit the others (<kbd>⌘Q</kbd>) before a profile's
first sign-in. If a token ever lands in the wrong place, no data is lost:
sign that instance back in to its own account.

### macOS keeps asking for "Claude Safe Storage"

That's the Keychain key Lanes needs to read a profile's session cookie, and
it's the same key for every profile. Choose **Always Allow** and it won't
ask again. If you'd rather not grant it, profiles still work; you just
won't see their usage.

### What is the line on each meter?

The pace marker: how much of that window has already passed. With 38
minutes left of a 5-hour window, the marker sits near 87%. A bar that ends
before its marker means you're using the limit more slowly than time is
passing.

The fainter stretch past the end of a bar is the forecast: where usage
will be when the limit resets, at the rate of the last hour (the last day,
for the weekly meter).

### Where does "most room" come from?

The profile with the lowest usage in its first limit (Claude's 5-hour one),
with the second limit breaking ties. A profile whose second limit is used up
only wins if every profile's is. Profiles are only compared with others of
the same app, and the callout appears once at least two of them report
numbers. With both apps, each gets its own; <kbd>⌥⌘B</kbd> opens Claude's.

### Can it do this for Claude Code and Codex in the terminal?

Yes, on a profile's own account: `lanes claude work` runs Claude Code on
the Work profile's config, and `lanes codex research` runs Codex on the
Research profile's Codex home. They share the sign-in, settings and history
of the app's own Code tab. See the [command line guide](cli.md#claude-code-in-the-terminal).

### iPhone or Android?

Not solvable from the outside: the mobile apps keep one session and offer
no way around it. On a phone, the app plus claude.ai or chatgpt.com in the
browser is the only two-account setup.

### Curl or DMG?

Either installs the same app. The command

```sh
curl -fsSL https://lanes.pego.tech/install | sh
```

is quicker: macOS only asks "Open Anyway" about files a browser downloads,
and curl isn't one. The [DMG](https://github.com/pego/lanes/releases/latest/download/Lanes.dmg)
works the usual way, but because Lanes isn't notarized by Apple (that takes
a paid developer account), its first launch needs **System Settings →
Privacy & Security → Open Anyway**. The [install script](../site/install) is
short; read it before you run it if you like. It checks the app's signature
before installing.

### How do I update Lanes?

You don't have to. Lanes checks GitHub every few hours, installs a new
version and reopens, without the Open Anyway step. To be asked first, turn
off **Settings → Updates → Install updates automatically**: the menu bar
panel then shows an **Update** button. From the Terminal: `lanes update`
(or `lanes update --check` to just look). Running the curl command again
also installs the latest version. Profiles, logins and colors are never
touched by an update.

Versions before 0.8.0 can't update themselves: run the curl command once.

### I don't have the Xcode tools. Does that matter?

Not for the curl install or the DMG. They ship everything prebuilt,
including the small helper that tints icons and focuses windows. Only
building from source needs them.

### How do I remove Lanes completely?

1. In the window, remove each profile and choose **Delete Everything**
   (or run `lanes remove <name> --delete-data`).
2. Run `lanes watchdog uninstall`.
3. Delete Lanes from Applications, and
   `~/Library/Application Support/Lanes` if anything is left.
4. If you installed with curl, also delete the `lanes` command it linked:
   `rm "$(command -v lanes)"`.
