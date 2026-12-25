#!/usr/bin/env bash
# Bundle the Node shims and patches into web/dist/bundle.js.
set -euo pipefail
cd "$(dirname "$0")/../web"
# The lockfile fixes every version, and no package runs an install script.
[ -d node_modules ] || npx --yes pnpm@10.8.0 install --frozen-lockfile --ignore-scripts
node build.mjs
