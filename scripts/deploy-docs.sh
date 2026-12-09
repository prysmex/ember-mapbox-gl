#!/bin/sh
# Builds the docs site and publishes it to Vercel from this machine (no GitHub Pages, no CI):
#
#   pnpm docs:deploy
#
# The first run asks you to log in to Vercel and to pick or create the project (name it
# ember-mapbox-gl, so it is served at https://ember-mapbox-gl.vercel.app). The project link is kept
# in .vercel/ at the repo root (git-ignored) and reused by the next runs.
set -eu
cd "$(dirname "$0")/.."
dist=docs/.vitepress/dist

pnpm docs:build

# The build empties dist: put the project link back before deploying from there.
if [ -d .vercel ]; then cp -R .vercel "$dist/"; fi

# A static folder: Vercel uploads it as is (docs/public/vercel.json sets clean URLs).
pnpm dlx vercel deploy --prod --cwd "$dist"

# Keep the link the first run created.
if [ ! -d .vercel ] && [ -d "$dist/.vercel" ]; then cp -R "$dist/.vercel" .; fi
