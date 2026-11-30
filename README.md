# Patch stack

This branch holds no app code. It holds the changes we run on top of upstream
[agentes-chat/agentes-chat](https://github.com/agentes-chat/agentes-chat), one patch file per pull request.
The build takes upstream `main` as it is, applies the patches in order, checks the result and builds the image.
When upstream moves, a patch that no longer fits fails on its own and the others still go in.

- `series`: the patches, in the order they apply. A line starting with `#` is left out.
- `patches/`: one `git format-patch` file each. Its message says where it came from (`Source:`).
- `scripts/apply.sh <checkout>`: applies `series` to an upstream checkout, one commit per patch.
- `.github/workflows/build.yml`: runs on every push here and by hand (Actions › Build patched › Run workflow,
  with any upstream branch, tag or commit). It runs lint, typecheck and the Docker build. The image goes to
  `ghcr.io/<owner>/agentes:patched` only when every patch applied and the checks passed.

## Try it locally

```sh
git clone https://github.com/agentes-chat/agentes-chat app
scripts/apply.sh app
```

## Add a patch

From a pull request (upstream or ours), on a checkout that has its commits:

```sh
git diff $(git merge-base upstream/main <pr-head>) <pr-head> > /tmp/p.diff
```

Apply it on top of the stack (`scripts/apply.sh app`, then `git -C app apply -3 --index /tmp/p.diff`), commit
it with the pull request's title and a `Source:` line, export it with
`git -C app format-patch -1 --stdout --zero-commit --no-signature --full-index > patches/NN-name.patch` and add the file to
`series`.

## Refresh a patch that no longer applies

```sh
scripts/apply.sh app --stop      # stops at the stale patch, its conflicts left in app/
# fix the conflicts in app/, then:
git -C app add -A && git -C app am --continue
git -C app format-patch -1 --stdout --zero-commit --no-signature --full-index > patches/NN-name.patch
```

Say in its `Source:` line what you changed to make it fit.

## Left out

- agentes-chat/agentes-chat#938 (a bare "Done." counted as answered): upstream fixed it in `c14afd2d1b`. A turn
  with no words now never gets the "Done." stand-in, so the patch has nothing left to do.
