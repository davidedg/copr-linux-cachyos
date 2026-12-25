#!/usr/bin/env bash
# Take the current CachyOS spec, add the patch and build the SRPM in <outdir>.
# Called by .copr/Makefile (COPR "make_srpm" method).
set -euo pipefail
here="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "$here/common.sh"
outdir="${1:?usage: prepare.sh <outdir>}"

work="$(mktemp -d)"
trap 'rm -rf "$work"' EXIT
git clone -q --depth 1 --branch master "$UPSTREAM" "$work/upstream"
echo "CachyOS commit: $(git -C "$work/upstream" log -1 --format='%H %cs %s')"

mkdir "$work/src"
spec="$work/src/kernel-cachyos.spec"
cp "$work/upstream/$SPEC_PATH" "$spec"
cp "$here/$PATCH" "$work/src/"
check_spec "$spec"

sed -i -E \
  -e "s/^(Release:.*\.cachyos[0-9]+)%/\1.$SUFFIX%/" \
  -e "/^Patch0:/a Patch2:         $PATCH" "$spec"
diff -u "$work/upstream/$SPEC_PATH" "$spec" || true

spectool -g -C "$work/src" "$spec"
# No dist tag in the SRPM: the binary packages still get theirs, and check.sh compares this version.
rpmbuild -bs --nodeps --define "dist %{nil}" --define "_sourcedir $work/src" --define "_srcrpmdir $outdir" "$spec"
