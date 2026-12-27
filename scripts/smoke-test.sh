#!/usr/bin/env bash
# Check that a built or packaged Emacs actually works.
#
#   smoke-test.sh <emacs.exe> [clean]
#
# "clean" removes every MSYS2 directory from PATH first, which proves the tree
# is self-contained.  Exits non-zero if a core feature is missing.
set -euo pipefail
source "$(dirname "$BASH_SOURCE")/config.sh"

EXE="${1:?usage: smoke-test.sh <emacs.exe> [clean]}"
MODE="${2:-}"

[ -x "$EXE" ] || die "not executable: $EXE"

mkdir -p "$WORK"
CHECK="$WORK/smoke.el"
cat > "$CHECK" <<'ELISP'
(princ (format "version %s\n" emacs-version))
(princ (format "config %s\n" system-configuration))
(princ (format "gnutls %s\n" (if (fboundp 'gnutls-available-p) (gnutls-available-p) 'missing)))
(princ (format "tree-sitter %s\n" (if (fboundp 'treesit-available-p) (treesit-available-p) 'missing)))
(princ (format "sqlite3 %s\n" (if (fboundp 'sqlite-available-p) (sqlite-available-p) 'missing)))
(princ (format "modules %s\n" (if (fboundp 'module-load) t nil)))
(princ (format "zlib %s\n" (if (fboundp 'zlib-available-p) (zlib-available-p) 'missing)))
(princ (format "libxml2 %s\n" (if (fboundp 'libxml-available-p) (libxml-available-p) 'missing)))
(dolist (ty '(png jpeg gif svg webp xpm))
  (princ (format "image-%s %s\n" ty (image-type-available-p ty))))
ELISP

rc=0
if [ "$MODE" = "clean" ]; then
  echo "running with a clean PATH (no MSYS2)"
  OUT=$(PATH="/c/Windows/System32:/c/Windows" "$EXE" -Q --batch -l "$(cygpath -w "$CHECK")" 2>&1) || rc=$?
else
  OUT=$("$EXE" -Q --batch -l "$(cygpath -w "$CHECK")" 2>&1) || rc=$?
fi
echo "$OUT"

fail=0
if [ "$rc" -ne 0 ]; then
  echo "  FAIL: emacs exited with status $rc" >&2
  fail=1
fi
check() {
  local val
  val=$(awk -v k="$1" '$1 == k { sub(/^[^ ]+ /, ""); print; exit }' <<< "$OUT")
  if [ -z "$val" ] || [ "$val" = "nil" ] || [ "$val" = "missing" ]; then
    echo "  FAIL: $1 is ${val:-absent}" >&2
    fail=1
  fi
}
grep -q "^version $EMACS_VERSION" <<< "$OUT" || { echo "  FAIL: wrong version" >&2; fail=1; }
grep -q "^config .*aarch64-w64-mingw32" <<< "$OUT" || { echo "  FAIL: not an aarch64 build" >&2; fail=1; }
check gnutls
check tree-sitter
check sqlite3
check modules
check zlib
check libxml2
check image-png
check image-jpeg
check image-gif
check image-svg
check image-webp
check image-xpm

[ "$fail" -eq 0 ] && echo "smoke test PASSED ($MODE mode)" || die "smoke test FAILED"
