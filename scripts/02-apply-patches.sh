#!/usr/bin/env bash
# Verify and apply the ARM64 patches, then regenerate configure.
set -euo pipefail
source "$(dirname "$BASH_SOURCE")/config.sh"
require_msys2

[ -d "$SRC/.git" ] || die "no source tree at $SRC; run 01-fetch-source.sh first"

cd "$SRC"
PATCH_STAMP="$(sha256sum "$PATCHES/SHA256SUMS" | awk '{print $1}')"
if [ -f nt/emacs-ARM64.manifest ] || [ -f .patches-applied-sha256 ]; then
  if [ -f .patches-applied-sha256 ] && [ "$(cat .patches-applied-sha256)" = "$PATCH_STAMP" ]; then
    echo "patches already applied and up to date; skipping"
    exit 0
  fi
  die "$SRC appears to have been patched with a different patch set.
  Reset it before re-applying patches:

      git -C '$SRC' reset --hard && git -C '$SRC' clean -fdx

  or remove it and re-run 01-fetch-source.sh:

      rm -rf '$SRC'"
fi

echo "verifying patch checksums"
( cd "$PATCHES" && sha256sum -c SHA256SUMS ) || die "patch checksum verification FAILED"

for p in 001-clang-fixes.patch 002-aarch64-fixes.patch 003-libtree-sitter-0.27.patch 004-fix-open-fortify.patch; do
  echo "applying $p"
  patch -Np1 -i "$PATCHES/$p"
done
cp "$PATCHES/emacs-ARM64.manifest" nt/

echo "regenerating configure with autoconf only"
./autogen.sh autoconf
echo "$PATCH_STAMP" > .patches-applied-sha256
echo "patches applied and configure regenerated"
