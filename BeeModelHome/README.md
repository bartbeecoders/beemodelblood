# BeeModelHome: the BeeModel website

The site at **https://beemodel.hideterms.com**: what BeeModel in Blood does today, a tour with
screenshots, renders, how to build it, the license, and a page of versions with an Atom feed.
Plain HTML, CSS and a little JavaScript, put together by one Python script.

```
BeeModelHome/
  src/            page templates (index.html, releases.html, partials/), CSS, JS, logo
  site/           the built site (committed: the image needs nothing else)
  tools/
    capture.py    screenshots, renders and films, made by BeeModel itself without a window
    scenes/       scenes for those that BeeModel doesn't come with
    build.py      site/: pages, numbers counted from the sources, versions, web-sized pictures
  media/          what capture.py made (git-ignored)
  Dockerfile      nginx (unprivileged, :8080) with site/
  nginx.conf      caching, CSP, /healthz
  deploy/k3s/     namespace, deployment, NodePort service 32111, kustomization
  scripts/deploy-k3s.sh
```

It moved here from beemodelrt, which has its history until version 0.9.0 of BeeModel in Blood.

## Deploying

From the root of the repository, on `main` and up to date:

```
./BeeModelHome/scripts/deploy-k3s.sh run     # optional: look at it first, on http://localhost:8110 (Ctrl+C stops)
./BeeModelHome/scripts/deploy-k3s.sh         # pages, image, push, deploy, and a check that the new version is served
```

It needs podman, git, python3, curl and ssh. The first time on a computer, log in once with `podman login
beecodersregistry.azurecr.io` (or set `REGISTRY_USER` and `REGISTRY_PASSWORD`), and have an ssh key on the VPS:
`ssh bart@212.47.77.32` has to work.

To go back: `APP_VERSION=<an older tag> ./BeeModelHome/scripts/deploy-k3s.sh deploy`. `status` and `logs` show how it runs, and
the script's top has its other words.

## A new version

1. The number in `BeeModel/app/src/version.blood`, and an entry `## [x.y.z] - yyyy-mm-dd` at the top of `CHANGELOG.md`. `build.py` stops
   if the two differ.
2. The text in `src/index.html` is written by hand: change it when something was added.
3. New pictures, if things look different: `./run.sh build`, then `python3 BeeModelHome/tools/capture.py` (or some: `capture.py cad mill`;
   `--quick` for a grainy try). They need a Vulkan driver, Pillow and ffmpeg.
4. `python3 BeeModelHome/tools/build.py` (`--no-media`: pages only), commit, and deploy.

If the repository has a GitHub release `vx.y.z` with files, the pages show those as downloads. Without one they show how to build it.
Serving `site/` with any static file server is a preview too; `?static` after the URL shows every section at once.

## Hosting

`deploy-k3s.sh` builds the image with podman, pushes it to `beecodersregistry.azurecr.io/beemodel-home:<version>-<sha>-<time>` (and
`:latest`), and applies `deploy/k3s` on the VPS over ssh: namespace `beemodel-home`, NodePort **32111**, with the `acr-secret` pull secret
copied from another namespace if it isn't there.

The Cloudflare Tunnel sends https://beemodel.hideterms.com to `http://localhost:32111` (`deploy-k3s.sh tunnel` prints the rule).
