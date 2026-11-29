# gitea-mirror (patched deploy)

This `deploy` branch is not a copy of the source. It runs
[RayLabsHQ/gitea-mirror](https://github.com/RayLabsHQ/gitea-mirror) with a few
patches that are not upstream yet. The source and the patches are on the other
branches of this fork. This branch holds the stack that runs the app, and is
checked out on the server.

| Patch branch | Upstream PR | What it does |
| --- | --- | --- |
| `feat/starred-max-size` | [#638](https://github.com/RayLabsHQ/gitea-mirror/pull/638) | Size limit for starred repositories (`STARRED_MAX_SIZE_MB`) |
| `fix/settings-autofill` | none yet | Keeps password managers from filling the login into the token and username fields |

## How it stays in sync

[`build-image.yml`](.github/workflows/build-image.yml) runs every night. You can also start it by hand from the Actions tab, and it runs when `patches.txt` or the build files change. Each run:

1. Checks out the latest upstream **release** and cherry-picks each branch in
   [`patches.txt`](patches.txt) onto it ([`scripts/prepare-source.sh`](scripts/prepare-source.sh)).
2. Builds an arm64 image and pushes it as
   `ghcr.io/eliasfloreteng/gitea-mirror:<release>-p.<patch hash>` (and `:latest`).
   A tag that already exists is not rebuilt.
3. Pins `compose.yaml` to that tag and pushes the change here. The push makes
   the deployer webhook on the server pull the branch and run
   `docker compose up -d --pull=always`.

If a patch stops applying to a new release, the run fails, GitHub sends an email, and the server stays on the last good image. To fix it, rebase the patch branch onto upstream `main` and force-push it, then start the workflow again.

## When a patch is merged upstream

Once the patch's pull request is merged and part of a release, the run skips it and leaves a notice. Remove its line from `patches.txt` then. When no patches are left, switch `compose.yaml` back to `ghcr.io/raylabshq/gitea-mirror` and drop this setup.

## Server

The stack lives in `/opt/stacks/gitea-mirror`, which is a checkout of this branch. `.env` (the secrets) and `data/` are not in git.
