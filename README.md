# kernel-cachyos + platform keyring patch

Temporary, unofficial builds of the CachyOS kernel for Fedora 45, plus the patch Fedora carries to accept modules signed with a key enrolled in the UEFI db. See https://github.com/CachyOS/copr-linux-cachyos/issues/101

- `check.sh` runs every 3 hours on GitHub Actions and asks COPR for a build when CachyOS has a new version.
- `prepare.sh` runs on COPR: it takes the current CachyOS spec, adds the patch and makes the SRPM.

Both stop with an error once CachyOS ships the patch.
