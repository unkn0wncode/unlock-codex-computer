#!/usr/bin/env bash
#
# unlock-computer-use.sh
#
# Unlocks Codex "Computer Use" by sideloading the signed plugin from Codex.app
# under your own marketplace ("own-bundled") as INSTALLED_BY_DEFAULT.
#
# Re-run any time Codex.app updates to refresh to the newest Computer Use build.

set -euo pipefail

# ---- config ----
APP_PLUGIN="/Applications/Codex.app/Contents/Resources/plugins/openai-bundled/plugins/computer-use"
CODEX_HOME="${CODEX_HOME:-$HOME/.codex}"

MARKET_NAME="own-bundled"
PLUGIN_NAME="own-computer"

MARKET_DIR="$CODEX_HOME/.tmp/marketplaces/$MARKET_NAME"
MARKET_PLUGIN_DIR="$MARKET_DIR/plugins/$PLUGIN_NAME"
MARKET_MANIFEST="$MARKET_DIR/.agents/plugins/marketplace.json"
CACHE_BASE="$CODEX_HOME/plugins/cache/$MARKET_NAME/$PLUGIN_NAME"
CONFIG_TOML="$CODEX_HOME/config.toml"

RSYNC=(rsync -a --delete --exclude '.DS_Store')

# ---- helpers ----
say() { printf '\033[1;36m==>\033[0m %s\n' "$*"; }
trash_if_exists() { [ -e "$1" ] && trash "$1" || true; }

# ---- preflight ----
[ -d "$APP_PLUGIN" ] || { echo "ERROR: Computer Use plugin not found in Codex.app: $APP_PLUGIN" >&2; exit 1; }
[ -f "$APP_PLUGIN/.codex-plugin/plugin.json" ] || { echo "ERROR: plugin.json missing in $APP_PLUGIN" >&2; exit 1; }

VERSION="$(python3 -c 'import json,sys; print(json.load(open(sys.argv[1]))["version"])' "$APP_PLUGIN/.codex-plugin/plugin.json")"
[ -n "$VERSION" ] || { echo "ERROR: could not read plugin version" >&2; exit 1; }
say "Found Computer Use $VERSION in Codex.app"

# ---- 1. marketplace source (renamed copy) ----
say "Building marketplace source: $MARKET_PLUGIN_DIR"
trash_if_exists "$MARKET_PLUGIN_DIR"
mkdir -p "$MARKET_PLUGIN_DIR" "$(dirname "$MARKET_MANIFEST")"
"${RSYNC[@]}" "$APP_PLUGIN/" "$MARKET_PLUGIN_DIR/"

# rename the plugin inside the marketplace copy so it matches the marketplace entry
python3 - "$MARKET_PLUGIN_DIR/.codex-plugin/plugin.json" "$PLUGIN_NAME" <<'PY'
import json,sys
path,name=sys.argv[1],sys.argv[2]
d=json.load(open(path))
d["name"]=name
json.dump(d,open(path,"w"),indent=2)
open(path,"a").write("\n")
PY

# ---- marketplace manifest (INSTALLED_BY_DEFAULT = the unlock) ----
say "Writing marketplace manifest: $MARKET_MANIFEST"
cat > "$MARKET_MANIFEST" <<JSON
{
  "name": "$MARKET_NAME",
  "interface": {
    "displayName": "Own Bundled"
  },
  "plugins": [
    {
      "name": "$PLUGIN_NAME",
      "source": {
        "source": "local",
        "path": "./plugins/$PLUGIN_NAME"
      },
      "policy": {
        "installation": "INSTALLED_BY_DEFAULT",
        "authentication": "ON_INSTALL"
      },
      "category": "Productivity"
    }
  ]
}
JSON

# ---- 2. plugin cache (verbatim copy, versioned) ----
CACHE_DIR="$CACHE_BASE/$VERSION"
say "Caching runnable plugin (verbatim): $CACHE_DIR"
trash_if_exists "$CACHE_BASE"          # drop all old cached versions
mkdir -p "$CACHE_DIR"
"${RSYNC[@]}" "$APP_PLUGIN/" "$CACHE_DIR/"

# ---- 3. config.toml registration (idempotent) ----
say "Enabling in config.toml"
touch "$CONFIG_TOML"

if ! grep -q "^\[plugins.\"$PLUGIN_NAME@$MARKET_NAME\"\]" "$CONFIG_TOML"; then
  say "  adding [plugins.\"$PLUGIN_NAME@$MARKET_NAME\"]"
  printf '\n[plugins."%s@%s"]\nenabled = true\n' "$PLUGIN_NAME" "$MARKET_NAME" >> "$CONFIG_TOML"
else
  say "  plugin entry already present"
fi

if ! grep -q "^\[marketplaces.$MARKET_NAME\]" "$CONFIG_TOML"; then
  say "  adding [marketplaces.$MARKET_NAME]"
  printf '\n[marketplaces.%s]\nlast_updated = "%s"\nsource_type = "local"\nsource = "%s"\n' \
    "$MARKET_NAME" "$(date -u +%Y-%m-%dT%H:%M:%SZ)" "$MARKET_DIR" >> "$CONFIG_TOML"
else
  say "  marketplace entry already present"
fi

# ---- done ----
say "Computer Use $VERSION unlocked as '$PLUGIN_NAME@$MARKET_NAME'"
echo "    marketplace : $MARKET_DIR"
echo "    cache       : $CACHE_DIR"
echo "    Restart Codex, then call it with @own-computer."
