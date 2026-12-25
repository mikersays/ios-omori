#!/usr/bin/env bash
# Save your Apple team ID, and optionally a bundle ID prefix, for every game.
# Usage: scripts/configure.sh [<team ID> [<bundle ID prefix>]]
# Without arguments, the script lists the teams of your development certificates.
set -euo pipefail
cd "$(dirname "$0")/.."

if [ $# -eq 0 ]; then
  echo "Teams with an Apple Development certificate on this Mac:"
  dir="$(mktemp -d)"
  security find-certificate -a -c "Apple Development" -p 2>/dev/null |
    awk -v dir="$dir" '/BEGIN CERT/ { n++ } { print > (dir "/" n ".pem") }'
  for cert in "$dir"/*.pem; do
    [ -f "$cert" ] || continue
    openssl x509 -in "$cert" -noout -subject -nameopt multiline |
      awk -F' = ' '/organizationalUnitName/ { team = $2 } /organizationName/ { name = $2 } END { print "  " team "  " name }'
  done | sort -u
  rm -r "$dir"
  echo "If the list is empty, add your Apple ID in Xcode > Settings > Accounts,"
  echo "and then create an Apple Development certificate under Manage Certificates."
  echo "Then run: scripts/configure.sh <team ID>"
  exit 0
fi

if ! [[ "$1" =~ ^[A-Z0-9]{10}$ ]]; then
  echo "A team ID has 10 capital letters and digits." >&2
  exit 1
fi
if [ $# -gt 1 ] && ! [[ "$2" =~ ^[A-Za-z0-9-]+(\.[A-Za-z0-9-]+)+$ ]]; then
  echo "A bundle ID prefix looks like com.example." >&2
  exit 1
fi
{
  echo "DEVELOPMENT_TEAM = $1"
  if [ $# -gt 1 ]; then echo "BUNDLE_ID_PREFIX = $2"; fi
} > Signing.local.xcconfig
echo "Saved Signing.local.xcconfig. Git ignores this file."
