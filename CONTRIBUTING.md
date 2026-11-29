# Contributing to Lanes

Thanks for helping. Bug reports, fixes, docs and ideas are all welcome.

## Before you start

- **Bugs**: [open an issue](https://github.com/pego/lanes/issues/new/choose)
  with the bug report form. The output of `lanes doctor` saves a lot of
  back and forth.
- **Small fixes** (typos, docs, an obvious bug): send a pull request
  straight away.
- **Features and bigger changes**: open an issue or a
  [discussion](https://github.com/pego/lanes/discussions) first, so we can
  agree on the approach before you spend time on it. Lanes tries to stay
  small and quiet, and not every good idea fits.
- **Security problems**: don't open an issue; see [SECURITY.md](SECURITY.md).

Looking for something to work on? Try the issues labeled
[`good first issue`](https://github.com/pego/lanes/labels/good%20first%20issue)
or [`help wanted`](https://github.com/pego/lanes/labels/help%20wanted).

## Setting up

You need a Mac with macOS 13 or later and the Xcode Command Line Tools
(`xcode-select --install`). There's no Xcode project: Lanes builds with
plain `swiftc`.

```sh
git clone https://github.com/pego/lanes.git
cd lanes
./install.sh          # builds the app into ~/Applications, links `lanes`
```

[docs/development.md](docs/development.md) explains the layout: `bin/lanes`
is the engine (profiles, clones, launchers, CLI), and the Swift app in
`app/` is a front end that shells out to it. A change in behavior usually
belongs in `bin/lanes`.

## Testing

```sh
scripts/unit-tests.sh   # fast: the app's logic against tests/fixtures
scripts/test.sh         # everything: build, bundle, setup, installer, update
```

`scripts/test.sh` works in a throwaway `HOME`, so it never touches your
real profiles, `~/Applications` or watchdog. CI runs it on every pull
request, and a pull request needs it green to merge.

If you change how Lanes reads a provider's replies, add the reply (with
anything personal removed) to `tests/fixtures` and a test for it. If you
change something visible, run `scripts/snapshots.sh` to re-render the
README's screenshots, and attach a before and after to the pull request.

## Pull requests

- Keep each pull request to one change, and explain *why* in the
  description, not only what.
- Match the style of the code around you. Comments say why something is
  done, not what the next line does.
- Don't edit `CHANGELOG.md` or `LANES_VERSION`: the maintainer writes the
  release notes. Say in the pull request what a user would notice.
- Never commit real account data: tokens, cookies, emails, organization
  IDs or screenshots of real accounts.

## Privacy

Lanes only talks to the providers' own sites and to GitHub for updates, and
sends nothing about the Mac it runs on. Changes that add analytics,
telemetry or new network destinations won't be accepted.

## Code of conduct

Everyone taking part is expected to follow the
[code of conduct](CODE_OF_CONDUCT.md).

## License

By contributing, you agree that your contributions are licensed under the
[MIT License](LICENSE), like the rest of Lanes.
