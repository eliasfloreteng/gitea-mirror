#!/usr/bin/env bash
# Check out the latest upstream release into <src-dir> and cherry-pick every
# branch listed in patches.txt on top of it.
#
# Usage: scripts/prepare-source.sh <patches-file> <src-dir>
#
# Writes tag, version and image_tag to $GITHUB_OUTPUT when it is set, and
# prints them either way. Needs gh (authenticated) and git.
set -euo pipefail

patches_file=$(realpath "$1")
src=$2
upstream=${UPSTREAM:-RayLabsHQ/gitea-mirror}
fork=${FORK:-eliasfloreteng/gitea-mirror}

tag=$(gh api "repos/$upstream/releases/latest" --jq .tag_name)
echo "Latest upstream release: $tag"

git clone --quiet --filter=blob:none "https://github.com/$upstream.git" "$src"
cd "$src"
git -c advice.detachedHead=false checkout --quiet "$tag"
git config user.name "github-actions[bot]"
git config user.email "41898282+github-actions[bot]@users.noreply.github.com"
git remote add fork "https://github.com/$fork.git"

applied=()
while read -r branch pr _; do
  [[ -z "${branch:-}" || "$branch" == \#* ]] && continue

  # A patch whose pull request is merged and part of this release is done.
  if [[ -n "${pr:-}" ]]; then
    merge_sha=$(gh pr view "$pr" -R "$upstream" --json state,mergeCommit \
      --jq 'select(.state == "MERGED") | .mergeCommit.oid')
    if [[ -n "$merge_sha" ]] && git merge-base --is-ancestor "$merge_sha" HEAD 2>/dev/null; then
      echo "::notice::$branch (#$pr) is part of $tag: remove it from patches.txt"
      continue
    fi
  fi

  git fetch --quiet fork "refs/heads/$branch:refs/patches/$branch"
  base=$(git merge-base "refs/patches/$branch" origin/main)
  echo "Applying $branch ($(git rev-list --count "$base..refs/patches/$branch") commits)"
  if ! git cherry-pick "$base..refs/patches/$branch" >/dev/null; then
    git cherry-pick --abort || true
    echo "::error::$branch does not apply to $tag: rebase it onto upstream main"
    exit 1
  fi
  applied+=("$(git rev-parse --short=7 "refs/patches/$branch")")
done < "$patches_file"

if [[ ${#applied[@]} -eq 0 ]]; then
  suffix=upstream
  echo "::notice::No patches left to apply: the upstream image can be used again"
else
  suffix="p.$(printf '%s\n' "${applied[@]}" | sha1sum | cut -c1-7)"
fi

version=${tag#v}
image_tag="$tag-$suffix"
echo "tag=$tag version=$version image_tag=$image_tag"
if [[ -n "${GITHUB_OUTPUT:-}" ]]; then
  {
    echo "tag=$tag"
    echo "version=$version"
    echo "image_tag=$image_tag"
  } >> "$GITHUB_OUTPUT"
fi
