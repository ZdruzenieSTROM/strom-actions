#!/bin/sh
set -eu

component=$1
version=$2

sh scripts/bump-version.sh "$component" "$version"

pin="apps/$component/.env"
git add -- "$pin"
if git diff --cached --quiet -- "$pin"; then
    exit 0
fi

git config user.name 'github-actions[bot]'
git config user.email '41898282+github-actions[bot]@users.noreply.github.com'
git commit -m "Deploy $component $version" -- "$pin"

git push origin HEAD:master
