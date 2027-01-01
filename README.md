# hulk-gki-6.18

> **Status: foundation + weekend prototype plan.**
> There is **no flashable build**, **no CI build workflow**, and **no device has been modified or tested** for this target. The weekend minimal boot/display prototype plan is in [`docs/WEEKEND-PLAN.md`](docs/WEEKEND-PLAN.md); it is a plan only and requires explicit Gate D approval before any device action. Nothing in this repository should be flashed to a phone.

Foundation and plan for porting the verified public UMS9230 GKI **Linux 6.18** kernel to the **Realme Note 50** (`RMX3834` / `RE5C9F`, board codename **`ums9230_hulk`**, Unisoc T612 / UMS9230).

The verified 6.18 upstream supports only Infinix Smart 8 (`X6525`), Infinix Hot 40i (`X6528` / `X6528B`) and FreeYond M5A. It contains **no HULK / RMX3834 DTS or DTBO sources** and its release package does not list HULK as a supported device. This repository exists to close that gap safely, in gated phases, without pretending a port already exists.

## Target device

| Item | Value |
| --- | --- |
| Device | Realme Note 50 |
| Model / sales code | RMX3834 / RE5C9F |
| Board / hardware name | `ums9230_hulk` (HULK) |
| SoC | Unisoc T612 (UMS9230 / qogirl6) |
| Stock baseline | Android 15 `RMX3834export_15.H.05` |
| Stock kernel | `5.15.178-android13-8-g0ff3dab2ed1b-ab36` |
| Bootconfig hardware | Stock-recorded `androidboot.hardware=ums9230_hulk androidboot.dtbo_idx=0`; runtime LK replaces `androidboot.dtbo_idx` to `22` (see `docs/BASELINE.md`) |
| Stock DTBO HULK entries | ID `0x00410000`, model `Spreadtrum UMS9230 HULK Board`, compatible `sprd,ums9230-hulk`, `sprd,sc-id` `ums9230 hulk 1000` (table indices 15–19) |

Full verified stock facts, hashes and hardware inventory: [`docs/BASELINE.md`](docs/BASELINE.md).

## Pinned upstreams

| Component | Source | Pin |
| --- | --- | --- |
| Kernel | `Seuj09/android_kernel_ums9230_5.15` branch `x6525-6.18` | `6a604fb0035d4de72df95310db9d02e57efc6160` (Linux 6.18.70) |
| Companion modules | `Seuj09/android_kernel_modules_and_devicetree_realme_ums9230` branch `x6525-6.18` | `79e2cc9ac7844d715981d95b98e760f3ae1ba1eb` |
| Reference release | `v1.0-6.18` → `Helix-Tweaked-UMS9230-6.18-v1.0-AK3.zip` | SHA-256 `069500eb3fd92a47fc29350d9eec30965456ec334968d9e4b4627d6ef8158358` (32,838,252 B) |

Machine-readable pins and update policy: [`config/upstreams.env`](config/upstreams.env), [`docs/UPSTREAM.md`](docs/UPSTREAM.md).

## Repository layout

| Path | Purpose |
| --- | --- |
| `README.md` | Scope, status, safety rules and map |
| `docs/PLAN.md` | 8-phase port plan with tasks, dependencies, exit criteria, verification and approval gates |
| `docs/WEEKEND-PLAN.md` | Weekend minimal boot/display prototype execution plan, gates, timeline, risks and W5 backlog |
| `docs/BASELINE.md` | Verified stock device, partition, DTB/DTBO and hardware baseline; runtime LK/panel evidence; known unknowns |
| `docs/UPSTREAM.md` | Pinned upstream provenance, verification method and update policy |
| `config/upstreams.env` | Shell-readable upstream pins and artifact hash |
| `overlay/README.md` | Planned layout for HULK DTS/DTBO/config/module patches (placeholder only) |
| `scripts/README.md` | Planned validation/build scripts and honest CI status |
| `scripts/check-foundation.sh` | Local static check for this foundation repo only |
| `LICENSE` | GNU GPL v2.0 text |
| `NOTICE.md` | License/provenance boundaries |

There is deliberately **no `.github/workflows/` directory yet**. The weekend plan designs a dispatch-only packaging workflow to be added during execution (W1), not now; the full port build workflow remains Phase 4 of `docs/PLAN.md`.

## Safety rules for this project

1. **No device actions without explicit user approval.** Never flash, boot, reboot, unlock/lock, wipe or modify the test phone (or run device-side probing commands) unless the user has explicitly approved that exact step.
2. **Foundation/planning changes stay off-device.** Documentation, CI configuration and static analysis only until Phase 6.
3. **First device test is fastbootd-only, slot-aware, backed up and reversible.** No EDL/SPD tools, no "just try it" flashing, no mixing stock and 6.18 modules.
4. **One variable at a time.** Minimum boot set first; then one change or subsystem validation per step, with rollback ready before every flash.
5. **Never use stock 5.15 vendor modules with a 6.18 kernel.** KMI, vermagic and `MODVERSIONS` mismatch. Rebuild the vendor modules against the 6.18 kernel.
6. **Do not use the X6525 release package on HULK.** It has no HULK DTB/DTBO, its AnyKernel3 device list omits HULK, and its boot/DTBO/vendor_dlkm payloads are built for other boards.
7. **Respect the EROFS caution.** EROFS images previously bootlooped on this device during 5.15 work. Any 6.18 `vendor_dlkm` packaging must validate this explicitly before a device test.
8. **Do not claim unresolved issues are fixed.** The `sprd_wdf` per-CPU timer pattern is still present in the 6.18 kernel, and SUSFS is out of scope until the reset issue is understood. See Phase 7 in the plan.
9. **No secrets, binaries or proprietary blobs in git.** No tokens, no kernel/module tarballs, no images, no vendor firmware. Pin by commit and hash.
10. **Do not modify upstream sources in place.** HULK changes belong in the overlay layer / dedicated branches once Phase 2 starts.

## Docs

- [`docs/WEEKEND-PLAN.md`](docs/WEEKEND-PLAN.md) — ready-to-review weekend boot/display prototype plan
- [`docs/PLAN.md`](docs/PLAN.md) — phased full-port plan, gates and stop conditions
- [`docs/BASELINE.md`](docs/BASELINE.md) — stock baseline, runtime LK/panel evidence and HULK hardware gaps
- [`docs/UPSTREAM.md`](docs/UPSTREAM.md) — upstream pins and provenance
- [`overlay/README.md`](overlay/README.md) — overlay plan
- [`scripts/README.md`](scripts/README.md) — script/CI status

## Local check

```bash
./scripts/check-foundation.sh
```

This only checks the small documentation/configuration foundation. It builds nothing and touches no device.
