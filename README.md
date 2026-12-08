# Patch stack

This branch holds no app code. It holds the changes we run on top of upstream
[agentes-chat/agentes-chat](https://github.com/agentes-chat/agentes-chat), one patch file per pull request.
The build takes upstream at the commit in `UPSTREAM` (the one the stack was last checked on), applies the patches in order, checks the result and builds the image.
When upstream moves, a patch that no longer fits fails on its own and the others still go in.

- `series`: the patches, in the order they apply. A line starting with `#` is left out.
- `UPSTREAM`: the upstream commit the stack was last refreshed and checked on. Every patch applies cleanly there.
  A push here builds the image on it, and the phone script builds on it too, so both match. Update it with each refresh.
- `patches/`: one `git format-patch` file each. Its message says where it came from (`Source:`).
- `scripts/apply.sh <checkout>`: applies `series` to an upstream checkout, one commit per patch.
- `.github/workflows/build.yml`: runs on every push here and by hand (Actions › Build patched › Run workflow,
  with any upstream branch, tag or commit). It runs lint, typecheck and the Docker build. The image goes to
  `ghcr.io/<owner>/agentes:patched` only when every patch applied and the checks passed.
- `.github/workflows/ios.yml`: by hand only (Actions › iOS build › Run workflow, branch `patches`: GitHub lists the
  workflow from main's file of the same name and runs this branch's). Builds the patched iPhone app
  and sends it to TestFlight, or keeps the `.ipa` as the run's artifact. Every patch must apply. The app's bundle id,
  name and signing come from this repository's secrets, read only by the build steps that need them: `APPLE_TEAM_ID`,
  `APP_ID`, `APP_DISPLAY_NAME` (optional), `ASC_API_KEY_ID`, `ASC_API_ISSUER_ID`, `ASC_API_KEY_P8`, and
  `IOS_DEV_CERT_P12` with `IOS_DEV_CERT_PASSWORD` (optional). Variables (optional): `CI_RUNNER_MACOS` (a macOS runner
  with Xcode 27) and `IOS_BUILD_NUMBER_BASE`.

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
- agentes-chat/agentes-chat#645 (browser downloads in the agent's folder): upstream did it in `2c01fe816e` (#1966),
  where `prepareProfile` sets Chrome's download folder to the agent's `downloads`.
- agentes-chat/agentes-chat#1605 (a session Chrome dropped without a detach left the password guard unready): upstream
  took it in `b6dcfc5380` (#2150), which carries its commit and also remakes a dropped DevTools connection.
