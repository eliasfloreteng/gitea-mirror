# gitea-mirror (deploy)

This `deploy` branch is not a copy of the source. It holds the stack that runs
[RayLabsHQ/gitea-mirror](https://github.com/RayLabsHQ/gitea-mirror) on the
server, using the upstream image pinned in [`compose.yaml`](compose.yaml).

Pushing a change here makes the deployer webhook on the server pull the branch
and run `docker compose up -d --pull=always`.

## Patches

Until 2026-12-01 this branch built a patched image: a nightly workflow applied
the branches listed in `patches.txt` on top of the latest upstream release and
pinned `compose.yaml` to the result. Both patches went upstream (or were
dropped), so the stack now runs the upstream image. The workflow, script and
patch list are in the git history if a patch is ever needed again.

| Branch | Upstream PR | Status |
| --- | --- | --- |
| `feat/starred-max-size` | [#638](https://github.com/RayLabsHQ/gitea-mirror/pull/638) | Merged, in v3.62.0 |
| `fix/settings-autofill` | [#645](https://github.com/RayLabsHQ/gitea-mirror/pull/645) | Open; not running until released |

## Server

The stack lives in `/opt/stacks/gitea-mirror`, which is a checkout of this
branch. `.env` (the secrets) and `data/` are not in git.
