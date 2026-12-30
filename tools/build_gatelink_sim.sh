#!/usr/bin/env bash
# Builds the GateLink simulator from the latest sources and puts it into the site:
#   KidCe/GateLink $GATELINK_REF (default main; sim/) + the Assembly Explorer of this site (gate models)
#   + kidce/tinywhoop-led-gate default branch (fallback meshes, three/esbuild location)
#   -> docs/assets/tinywhoopgate/gatelink-sim/ of the checkout this script lives in
# Run locally with the intended GATELINK_REF and verify the resulting VERSION before committing the assets
# to wiki dev. The deploy workflow publishes committed snapshots only. Needs git, node >= 20, npm.
set -euo pipefail
site="$(cd "$(dirname "$0")/.." && pwd)"
work="${GATELINK_WORK:-$(mktemp -d)}"
out="$site/docs/assets/tinywhoopgate/gatelink-sim"
# KidCe/GateLink is private: GATELINK_TOKEN (fine-grained PAT, Contents read-only) unlocks the clones
gh="https://github.com"
[ -n "${GATELINK_TOKEN:-}" ] && gh="https://x-access-token:${GATELINK_TOKEN}@github.com"

ref="${GATELINK_REF:-main}"
git ls-remote --exit-code -q "$gh/KidCe/GateLink" "refs/heads/$ref" >/dev/null 2>&1 || ref=main
git clone -q --depth 1 --branch "$ref" "$gh/KidCe/GateLink" "$work/GateLink"
git clone -q --depth 1 --filter=blob:none --sparse "$gh/kidce/tinywhoop-led-gate" "$work/TinywhoopGate"
git -C "$work/TinywhoopGate" sparse-checkout set --no-cone /sources/assembly_viewer/scene.json /outputs/assembly-guide/v01_2026-10-25/data/
mods="$work/TinywhoopGate/tools/assembly_viewer"
mkdir -p "$mods"
(cd "$mods" && npm init -y >/dev/null && npm install --silent --no-audit --no-fund esbuild@0.24.0 three@0.169.0)

# gate models: the Assembly Explorer published in this same site (newest parts; the page also reloads them live)
node "$work/GateLink/sim/tools/build.mjs" --tinywhoop "$work/TinywhoopGate" --viewer "$site/docs/assets/tinywhoopgate/viewer/index.html"
mkdir -p "$out"
cp "$work/GateLink/sim/dist/gatelink-sim.html" "$out/index.html"
sha="$(git -C "$work/GateLink" rev-parse HEAD)"
printf '%s\n' "$sha" > "$out/VERSION"
echo "GateLink simulator $ref $sha -> $out"
