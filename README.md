# unlock-codex-computer

Unlock OpenAI Codex **Computer Use** on macOS.

The Computer Use plugin already ships inside `Codex.app`, but it lives in the
`openai-bundled` marketplace with installation policy `AVAILABLE`. OpenAI can
gate that off by account, region or rollout, so it may never show up as
installable for you.

`unlock-computer-use.sh` takes that same signed plugin and sideloads it under a
marketplace you control (`own-bundled`, plugin `own-computer`) with policy
`INSTALLED_BY_DEFAULT`, so it gets force-enabled no matter the gating. It copies
the latest build out of `Codex.app`, so just re-run it whenever Codex updates.

Nothing here is patched or cracked. It's the original OpenAI plugin, just
registered through a marketplace you own so the gating stops hiding it.

## Usage

```bash
chmod +x unlock-computer-use.sh   # only needed if you downloaded the ZIP/raw file
./unlock-computer-use.sh
```

Then restart Codex and call it with `@own-computer`. Re-run it any time
`Codex.app` updates.

## What it writes

| Piece | Path | Contents |
|---|---|---|
| Your marketplace | `~/.codex/.tmp/marketplaces/own-bundled/` | `marketplace.json` (declares `own-computer` as `INSTALLED_BY_DEFAULT`) plus `plugins/own-computer/`, a renamed copy where `plugin.json` name becomes `own-computer` |
| Plugin cache | `~/.codex/plugins/cache/own-bundled/own-computer/<version>/` | a verbatim copy of the app plugin (keeps the name `computer-use`; this is the copy that actually runs) |
| Config | `~/.codex/config.toml` | adds `[marketplaces.own-bundled]` and `[plugins."own-computer@own-bundled"]`, only if they're missing |

The cache version folder tracks the app version, so re-running after an update
refreshes Computer Use to the newest build.

Other notes:

- It's idempotent, safe to run again.
- Old cache versions and the stale marketplace dir go to the Trash (not `rm`),
  then get rebuilt fresh.
- `CODEX_HOME` is honored if set, defaults to `~/.codex`.

## Permissions

There's no extra Codex setup beyond what the script writes (`enabled = true`
plus the marketplace registration). There's no hidden install or auth token to
recreate.

macOS Accessibility and Screen Recording are keyed by the Computer Use helper's
code-signing identity (`com.openai.sky.CUAService`), which stays the same across
versions, so re-caching to a new version folder keeps the existing grants. If
macOS ever re-prompts after a swap, just approve it once in System Settings,
Privacy & Security.

## Requirements

macOS, `Codex.app` at `/Applications/Codex.app`, plus `rsync`, `python3` and
`trash` (`brew install trash`).
