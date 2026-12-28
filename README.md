# nate-spotify-adblock

Spotify desktop (Linux) without ads. An `LD_PRELOAD` shim that wraps
`cef_urlrequest_create` and returns null for requests whose URL matches a
denylist, so the client never fetches ad metadata or the tracker's event
endpoints. Audio streaming is untouched.

Personal fork of [abba23/spotify-adblock](https://github.com/abba23/spotify-adblock)
(a fork of abdelq's original spotify-adblock), GPL-3.0. The hook code is
upstream's; this fork changes the packaging, the install target, and the docs.

## How it works

Spotify's desktop client is CEF-based and calls `cef_urlrequest_create` through
the PLT, so a preloaded library that exports the same symbol wins resolution.
The denylist lives in `config.toml` as regexes:

```toml
denylist = [
    'https://.*-spclient\.spotify\.com/ads/.*',
    'https://.*-spclient\.spotify\.com/ad-logic/.*',
    'https://spclient\.wg\.spotify\.com/ads/.*',
    'https://spclient\.wg\.spotify\.com/ad-logic/.*',
    'https://spclient\.wg\.spotify\.com/gabo-receiver-service/.*',
]
```

Blocking `ad-logic` and `ads/v3/ads` is what kills audio ads: the URL for the
ad creative is delivered in that response, so the client never learns it. The
audio CDN itself is not touched, which is why music keeps playing.

## Build and install (no root)

Needs Rust/Cargo, make, and a distro Spotify deb (the snap package will not
work; flatpak needs the override route in the upstream README).

```bash
git clone git@github.com:Nate-br/nate-spotify-adblock.git
cd nate-spotify-adblock
make install-user
```

`install-user` installs to `$HOME/.local` and shadows the distro entry, so the
normal Spotify icon is the ad-blocked one:

| Path | What |
| --- | --- |
| `~/.local/lib/spotify-adblock.so` | the compiled shim |
| `~/.config/spotify-adblock/config.toml` | denylist |
| `~/.local/bin/spotify-adblock` | terminal launcher |
| `~/.local/share/applications/spotify.desktop` | shadows `/usr/share/applications/spotify.desktop` |

`sudo make install` (paths `/usr/local/lib`, `/etc/spotify-adblock`) still
works as in upstream.

## Usage

Click Spotify in the app menu, or run:

```bash
spotify-adblock
```

Plain `/usr/bin/spotify` still starts an unpatched client.

## Verify the block is live

```bash
LD_PRELOAD=$HOME/.local/lib/spotify-adblock.so RUST_LOG=info /usr/bin/spotify 2>&1 \
  | grep -E '\[[-+]\]' | head -30
```

Blocked requests print `[-]`, permitted ones `[+]`. A healthy start shows
`[-]` lines for `ad-logic/v3/config`, `ad-logic/prefetch`, `ads/v3/ads?slots=...`
and `gabo-receiver-service`, with `[+]` for playlists, tokens and metadata.

## Uninstall

```bash
make uninstall-user
```

Removes the four files and rebuilds the KDE menu cache. Nothing in `/usr` was
touched.

## If an ad still plays

It was cached. Quit Spotify, then:

```bash
rm -rf ~/.cache/spotify/Users
```

## Extending the denylist

Add regex lines to `~/.config/spotify-adblock/config.toml`. The shim logs
every request it sees with `RUST_LOG=info`, so the workflow is: run with
logging, watch which permitted URLs look like ads or telemetry, add a narrow
regex, then confirm playback still works before keeping it. Blocking a whole
host (e.g. `spclient.wg.spotify.com`) will break login and metadata.

Observed and left permitted on purpose: `capping-api`, `popcount/v2`,
`herodotus/*` (resumption/telemetry) and `net-fortune/v2`. They are telemetry
or playback bookkeeping, not the ad path, and they were kept enabled because
blocking them was not tested against playback.

## Changes from upstream

- Package renamed `nate-spotify-adblock`; the built artifact stays
  `libspotifyadblock.so` (`[lib] name` unchanged) so install paths match.
- New `install-user` / `uninstall-user` make targets: root-free install plus a
  user-level `spotify.desktop` that shadows the distro one.
- README rewritten around this install path; added verification steps and the
  observed-endpoint audit.

## License

GPL-3.0. Original work by abba23 and abdelq; this fork keeps the same license
and the original `src/` untouched.
