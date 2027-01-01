# Scripts and CI status

## Current status

- There is **no CI workflow** in this repository yet.
- There is **no build, packaging, flashing or device script** yet.
- The only script is [`check-foundation.sh`](check-foundation.sh), which statically validates this small documentation/configuration foundation.

A build workflow is deliberately deferred to Phase 4 of [`docs/PLAN.md`](../docs/PLAN.md). Committing a workflow before HULK DTS/DTBO sources, module patch plan and packaging inputs exist would produce a fake or unbuildable pipeline.

## Planned scripts (Phase 4–5)

| Planned script / workflow | Purpose | Gate |
| --- | --- | --- |
| CI build workflow | Pinned kernel + modules checkouts, apply `overlay/`, build Image, modules, HULK DTB/DTBO, assemble `boot`, `vendor_boot`, `dtbo`, `vendor_dlkm` artifacts and `SHA256SUMS`; preserve/rebuild ramdisk policy; no release publishing | Phase 4 exit criteria |
| `validate-images.sh` | Static checks: boot/vendor_boot headers, Unisoc DTB/DTBO table IDs/ordering, partition size fit, AVB footer awareness, module vermagic/`MODVERSIONS`/dependency checks, firmware path audit, EROFS/ext4 packaging checks | Phase 5, no device needed |
| `check-foundation.sh` (present) | Verify required files exist, size/binary budget, pins present, no token patterns | Foundation only |

## Device-safety boundary

No script in this repository may flash, reboot, unlock or otherwise command a phone. Phase 6 device testing is manual, fastbootd-only, and only after explicit user approval and verified backups. See `docs/PLAN.md`.
