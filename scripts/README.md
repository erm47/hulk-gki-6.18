# Scripts and CI status

## Current status

- There is **no CI workflow** in this repository yet.
- There is **no build, packaging, flashing or device script** yet.
- The only script is [`check-foundation.sh`](check-foundation.sh), which statically validates this small documentation/configuration foundation.

A full build workflow is deliberately deferred to Phase 4 of [`docs/PLAN.md`](../docs/PLAN.md). The weekend plan designs a separate narrow, dispatch-only packaging workflow (no kernel rebuild; pinned release `Image`/modules + stock inputs; to be added during execution, not now) in [`docs/WEEKEND-PLAN.md`](../docs/WEEKEND-PLAN.md) W1. Committing a workflow now would exceed this planning change.

## Planned scripts (Phase 4–5)

| Planned script / workflow | Purpose | Gate |
| --- | --- | --- |
| Weekend packaging workflow (W1, planned only) | `workflow_dispatch` only; pinned release `Image` + vendor_boot modules, stock DTB/shell/boot; assemble minimal `boot` + `vendor_boot`, manifest and SHA-256s; no release, no flash; stock inputs never committed | Weekend plan W1–W2 then Gate D |
| CI build workflow | Pinned kernel + modules checkouts, apply `overlay/`, build Image, modules, HULK DTB/DTBO, assemble `boot`, `vendor_boot`, `dtbo`, `vendor_dlkm` artifacts and `SHA256SUMS`; preserve/rebuild ramdisk policy; no release publishing | Phase 4 exit criteria |
| `validate-images.sh` | Static checks: boot/vendor_boot headers, Unisoc DTB/DTBO table IDs/ordering, partition size fit, AVB footer awareness, module vermagic/`MODVERSIONS`/dependency checks, firmware path audit, EROFS/ext4 packaging checks | Phase 5, no device needed |
| `check-foundation.sh` (present) | Verify required files exist, size/binary budget, pins present, no token patterns | Foundation only |

## Device-safety boundary

No script in this repository may flash, reboot, unlock or otherwise command a phone. Phase 6 device testing is manual, fastbootd-only, and only after explicit user approval and verified backups. See `docs/PLAN.md`.
