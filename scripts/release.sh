#!/bin/sh
# Readies a release: sets theme.json's version and updatedAt (Sine looks at
# updatedAt to tell whether a mod has changed, so it moves with every
# release), names the changelog's Unreleased section, and rebuilds.
#   scripts/release.sh 2.85.1
set -eu
cd "$(dirname "$0")/.."

version="${1:?usage: scripts/release.sh X.Y.Z}"
grep -q '^## \[Unreleased\]' CHANGELOG.md || { echo "CHANGELOG.md has no [Unreleased] section" >&2; exit 1; }
jq -e --arg next "$version" '
  def parts: split(".") | map(tonumber);
  ($next | test("^(0|[1-9][0-9]*)[.](0|[1-9][0-9]*)[.](0|[1-9][0-9]*)$"))
  and (($next | parts) > (.version | parts))
' theme.json >/dev/null || { echo "Expected X.Y.Z newer than the current version" >&2; exit 1; }
if git show-ref --verify --quiet "refs/tags/v$version"; then
  echo "Tag v$version already exists" >&2
  exit 1
fi

now="$(date -u +%Y-%m-%dT%H:%M:%SZ)"
today="$(date -u +%Y-%m-%d)"

sed -i.bak \
  -e "s/\"version\": \"[^\"]*\"/\"version\": \"$version\"/" \
  -e "s/\"updatedAt\": \"[^\"]*\"/\"updatedAt\": \"$now\"/" \
  theme.json
rm theme.json.bak

sed -i.bak "s/^## \[Unreleased\].*/## [$version] — $today/" CHANGELOG.md
rm CHANGELOG.md.bak

scripts/build.sh
echo "Zia $version, updated $now"
