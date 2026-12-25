# shellcheck shell=bash disable=SC2034
# Shared by prepare.sh (runs on COPR) and check.sh (runs on GitHub Actions).
UPSTREAM=https://github.com/CachyOS/copr-linux-cachyos
SPEC_PATH=sources/kernel-cachyos-bore/kernel-cachyos.spec
PATCH=0001-KEYS-Make-use-of-platform-keyring-for-module-signatu.patch
SUFFIX=platform1

die() { echo "ERROR: $*" >&2; exit 1; }

macro() { # macro <name> <spec>
  local v
  v="$(sed -nE "s/^%define[[:space:]]+$1[[:space:]]+([^[:space:]]+).*/\1/p" "$2")"
  [[ "$v" =~ ^[0-9.]+$ ]] || die "cannot read $1 from the spec (got: '$v')"
  printf '%s\n' "$v"
}

# Stop if CachyOS already ships the patch, or the spec changed in a way we don't expect.
check_spec() { # check_spec <spec>
  if grep -qi 'platform-keyring' "$1"; then
    die "the CachyOS spec already carries the patch: go back to the official COPR"
  fi
  if grep -qE '^Patch2:' "$1"; then die "Patch2 is already used in the CachyOS spec"; fi
  [ "$(grep -cE '^Release:.*\.cachyos[0-9]+%' "$1")" -eq 1 ] || die "unexpected Release line in the CachyOS spec"
  [ "$(grep -cE '^Patch0:' "$1")" -eq 1 ] || die "unexpected Patch0 line in the CachyOS spec"
}
