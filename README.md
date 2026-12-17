# Deploy via strom-infra

`deploy-via-infra` updates the component's `IMAGE_VERSION` on `strom-infra`'s `master` and dispatches `deploy-<component>.yml`. The source run links to the deployment in its job summary and exposes the URL as `run-url`. The action waits for that exact run with GitHub CLI and succeeds only when its conclusion is `success`. Use the organization's `strom-infra-deploy` GitHub App client ID and private key. The app needs Contents and Actions write on `strom-infra` to update the pin, dispatch the workflow, and read its status.

The action runs its pin script from the infra checkout and uses infra's `scripts/bump-version.sh` to edit the version file. Git rejects the push if another commit advances `master` before the pin is pushed. The source run then stops before dispatch.

Use GitHub CLI 2.87.0 or later so `gh workflow run` returns the dispatched run's URL. [GitHub CLI run details](https://github.blog/changelog/2026-02-19-workflow-dispatch-api-now-returns-run-ids/)

Use Docker GitHub Builder to publish `sha-<full-source-commit-sha>` to GHCR in the source repository. Keep `needs: build` on the deployment job so that every image, including a build matrix, is published before deployment. Restrict deployment to the source repository's release branch and pin workflow and action references to full commit SHAs. Set the deployment job timeout to 55 minutes to allow for time spent queued and running in infra within the GitHub App token's one-hour lifetime. If the source job times out, use its link to check the infra run. [Docker GitHub Builder](https://docs.docker.com/build/ci/github-actions/build-workflow/)

```yaml
jobs:
  build:
    if: github.ref == 'refs/heads/master'
    uses: docker/github-builder/.github/workflows/build.yml@484676bccc2a2e573625b1b506d935e1224ee334 # v1.21.0
    permissions:
      contents: read
      packages: write
    with:
      output: image
      push: true
      platforms: linux/amd64
      sign: 'false'
      meta-images: ghcr.io/zdruzeniestrom/kos
      meta-tags: |
        type=ref,event=branch
        type=sha,format=long
      set-meta-labels: true
    secrets:
      registry-auths: |
        - registry: ghcr.io
          username: ${{ github.actor }}
          password: ${{ secrets.GITHUB_TOKEN }}
  deploy:
    needs: build
    runs-on: ubuntu-latest
    timeout-minutes: 55
    permissions:
      contents: read
    steps:
      - uses: ZdruzenieSTROM/strom-actions/deploy-via-infra@COMMIT_SHA
        with:
          component: kos
          app-client-id: ${{ vars.STROM_INFRA_DEPLOY_APP_CLIENT_ID }}
          app-private-key: ${{ secrets.STROM_INFRA_DEPLOY_APP_PRIVATE_KEY }}
```
