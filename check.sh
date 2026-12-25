#!/usr/bin/env bash
# Ask COPR for a build when CachyOS has a kernel version we haven't built yet.
# Needs COPR_WEBHOOK (custom webhook URL of the COPR project). FORCE=true skips the checks on
# previous builds. DRY_RUN=true only prints what it would do.
set -euo pipefail
here="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "$here/common.sh"
OWNER=davidedg
PROJECT=kernel-cachyos-platform-keyring

work="$(mktemp -d)"
trap 'rm -rf "$work"' EXIT
get() { curl -fsSL --retry 3 --max-time 60 "$1" -o "$2"; }

get "https://raw.githubusercontent.com/CachyOS/copr-linux-cachyos/master/$SPEC_PATH" "$work/spec"
check_spec "$work/spec"
kver="$(macro _basekver "$work/spec").$(macro _stablekver "$work/spec")"
krel="$(macro _cachyos_release "$work/spec")"
pkgrel="$(sed -nE 's/^Release:.*\.(cachyos[0-9]+)%.*/\1/p' "$work/spec")"
want="$kver-$krel.$pkgrel.$SUFFIX"

get "https://raw.githubusercontent.com/CachyOS/linux/cachyos-$kver-$krel/kernel/module/signing.c" "$work/signing.c"
if grep -q VERIFY_USE_PLATFORM_KEYRING "$work/signing.c"; then
  die "cachyos-$kver-$krel already contains the patch: go back to the official COPR"
fi

get "https://copr.fedorainfracloud.org/api_3/build/list?ownername=$OWNER&projectname=$PROJECT&limit=100&order=id&order_type=DESC" "$work/builds"
status="$(python3 - "$work/builds" "$want" <<'PY'
import json, re, sys
builds = json.load(open(sys.argv[1]))["items"]
final = {"succeeded", "failed", "canceled", "skipped", "forked"}
if any(b["state"] not in final for b in builds):
    print("running")
else:
    same = [b["state"] for b in builds if re.sub(r"\.(fc|el)\d+$", "", (b["source_package"] or {}).get("version") or "") == sys.argv[2]]
    print("succeeded" if "succeeded" in same else same[0] if same else "missing")
PY
)"
echo "CachyOS: $want - our build: $status"

if [ "${FORCE:-false}" != true ]; then
  case "$status" in
    succeeded|running) exit 0 ;;
    missing) ;;
    *) die "the build of $want is '$status': check it on COPR, then run this workflow with force" ;;
  esac
fi
if [ "${DRY_RUN:-false}" = true ]; then echo "dry run: would ask COPR to build $want"; exit 0; fi
[ -n "${COPR_WEBHOOK:-}" ] || die "the COPR_WEBHOOK secret is not set"
# The URL is a secret: don't let curl print it on errors.
code="$(curl -sS -o /dev/null -w '%{http_code}' --max-time 60 -X POST "${COPR_WEBHOOK%/}/" 2>/dev/null || true)"
[[ "$code" == 2* ]] || die "the COPR webhook answered HTTP $code"
echo "Build of $want requested"
