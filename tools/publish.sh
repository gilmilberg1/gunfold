#!/bin/bash
# publish.sh APK VERSION NOTES_FILE : puts a signed APK, with the countries that are fetched (APK's .packs folder), on the downloads branch as its only
# commit; CI there makes the release. The countries go into a release of their own, "packs", where every file keeps its name for good.
set -e
R=$(cd "$(dirname "$0")/.." && pwd); T=$(mktemp -d)
git -C "$R" remote get-url origin > "$T.url"
cd "$T"; git init -q -b downloads; mkdir -p .github/workflows
mkdir packs; cp "${1%.apk}.packs/"*.pck.gz packs/
cp "$1" Gunfold.apk; sha256sum Gunfold.apk > Gunfold.apk.sha256; echo "$2" > VERSION; cp "$3" NOTES.md
cp "$R/tools/publish_release.yml" .github/workflows/publish.yml
git add -A; git -c user.name="$(git -C "$R" config user.name)" -c user.email="$(git -C "$R" config user.email)" commit -qm "Gunfold $2

Co-Authored-By: Claude Opus 5.6 <noreply@anthropic.com>"
git push -q --force "$(cat "$T.url")" downloads
