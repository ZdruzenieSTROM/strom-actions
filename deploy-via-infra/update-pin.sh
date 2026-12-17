#!/usr/bin/env bash
set -euo pipefail

component=$1
version=$2

sh scripts/bump-version.sh "$component" "$version"
git add -- "apps/$component/.env"
if git diff --cached --quiet; then
    exit 0
fi

git config user.name 'github-actions[bot]'
git config user.email '41898282+github-actions[bot]@users.noreply.github.com'
git commit -m "Deploy $component $version"

# Another component can advance master while this job is updating its pin.
for attempt in 1 2; do
    if git push origin HEAD:master; then
        exit 0
    fi
    git pull --rebase origin master
done
git push origin HEAD:master
