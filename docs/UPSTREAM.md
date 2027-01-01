# Upstream pins and provenance

All references are pinned by commit and/or SHA-256. Machine-readable values live in [`config/upstreams.env`](../config/upstreams.env). Baseline stock hashes are in [`BASELINE.md`](BASELINE.md).

Verified on **2027-01-01** from local read-only checkouts and the public release metadata. Only these pins are authoritative for this repository; moving branch heads and "latest" links are not pins.

## Pinned upstreams

| Component | Repository / artifact | Pin | Notes |
| --- | --- | --- | --- |
| Kernel | `https://github.com/Seuj09/android_kernel_ums9230_5.15.git` branch `x6525-6.18` | commit `6a604fb0035d4de72df95310db9d02e57efc6160` | Linux `6.18.70`; UMS9230 GKI 6.18 fork |
| Companion modules | `https://github.com/Seuj09/android_kernel_modules_and_devicetree_realme_ums9230.git` branch `x6525-6.18` | commit `79e2cc9ac7844d715981d95b98e760f3ae1ba1eb` | Vendor module sources and board data for the 6.18 kernel |
| Reference release | `https://github.com/Seuj09/android_kernel_ums9230_5.15/releases/tag/v1.0-6.18` | tag `v1.0-6.18` | Reference only; supports X6525/X6528/X6528B/M5A, **not HULK** |
| Release artifact | `Helix-Tweaked-UMS9230-6.18-v1.0-AK3.zip` | SHA-256 `069500eb3fd92a47fc29350d9eec30965456ec334968d9e4b4627d6ef8158358` | 32,838,252 bytes; matches published `SHA256SUMS.txt` |

Artifact URLs:

- Release: `https://github.com/Seuj09/android_kernel_ums9230_5.15/releases/tag/v1.0-6.18`
- Asset: `https://github.com/Seuj09/android_kernel_ums9230_5.15/releases/download/v1.0-6.18/Helix-Tweaked-UMS9230-6.18-v1.0-AK3.zip`
- Published checksums: `https://github.com/Seuj09/android_kernel_ums9230_5.15/releases/download/v1.0-6.18/SHA256SUMS.txt`

## Kernel pin details

- `Makefile` reports Linux `6.18.70`.
- Config fragment: `arch/arm64/configs/sprd_gki_x6525_618.fragment` (`CONFIG_LOCALVERSION="-Helix-Tweaked-v1.0"`).
- Root/DSU-related symbols observed in that fragment:
  - `CONFIG_KSU=y`
  - `CONFIG_KSU_MULTI_MANAGER_SUPPORT=y`
  - `CONFIG_KSU_TRACEPOINT_HOOK=y`
  - `# CONFIG_KSU_SUSFS is not set`
- Watchdog/hang symbols observed: `CONFIG_SPRD_HANG_DEBUG=y`, `CONFIG_SPRD_APHANG=m`, `CONFIG_SPRD_WDF_FEED_TIME_MS=8000`.
- `drivers/unisoc_platform/hang_debug/sprd_wdf.c` still uses `this_cpu_ptr(&sprd_wdt_hrtimer)` (lines 88, 114, 146, 192). The reset/watchdog behavior is treated as unresolved; see Phase 7 in [`PLAN.md`](PLAN.md).
- Device support in-tree: X6525, X6528, X6528B, M5A DTS/DTBO. There is no HULK (`ums9230_hulk`) DTS or DTBO in the pinned kernel tree.

## Companion modules pin details

- Branch `x6525-6.18`, commit `79e2cc9ac7844d715981d95b98e760f3ae1ba1eb`, about 156 MB and 5,406 files.
- Layout includes `bsp/modules/kernel5.15/` (display, touch, WCN, NFC, fingerprint, sensors, audio, video), `bsp/modules/common/camera`, `vendor/oplus/kernel/charger`.
- Only two `.dtsi` files exist in the tree; there are **no HULK or X6525 DTS/DTBO sources** here. The directory name `kernel5.15` is kept by the companion Kbuild for BSP layout compatibility even when building against 6.18; it does not mean the modules are ABI-compatible with a 5.15 kernel.
- HULK-related material already present in module sources (starting points, not proof of correctness):
  - Himax touch: `HIMAX_DRIVER_VER "2.1.0.4_Hulk_04"`, `HULK_LCE_HKC_HX03.i`, `HULK_LCE_BOE_HX03.i`, `HULK_LCE_HKC_HX05.i`, `HULK_LCE_HKC_HX05K.i`.
  - Chipone touch: `chipone_icnl__9916c` with `hulk_tp_data` / `get_ishulk_10w()`.
  - OmniVision touch: firmware marker `HULK_CW_B8_TD` and `get_ishulk_10w()`.
  - Display: HULK conditional in `sprd_dsi_panel.h` ("fixed 51 value at fixed low brightness").
  - WCN: SC2355 HULK FCC tables and `wifi_board_config_hulk.ini` / `wifi_board_config_hulkbc.ini`.
  - Charger: `vendor/oplus/kernel/charger`.
- These are 5.15-derived sources being built against 6.18; every HULK-relevant module still needs a Phase 3 build/ABI review.

## Reference release artifact provenance

Verified local copy matches the published checksum file:

```text
069500eb3fd92a47fc29350d9eec30965456ec334968d9e4b4627d6ef8158358  Helix-Tweaked-UMS9230-6.18-v1.0-AK3.zip
```

Observed archive facts (for comparison only, not a HULK base):

- Vermagic: `6.18.70-Helix-Tweaked-v1.0`, aarch64, `MODVERSIONS`.
- 232 kernel modules: 98 under `x6525_modules/vendor_boot`, 134 under `x6525_modules/vendor_dlkm`; metadata includes `modules.dep`, `modules.load`, `modules.load.recovery`, `modules.load.charger`, `modules.load.cali`.
- Images: `Image` 41,091,584 B; `dtbo.img` 8,388,608 B; `x6525_dtb.img` 134,813 B; `vendor_dlkm.img` 6,676,480 B.
- `x6525_dtb.img` is a single Unisoc table entry with model `Spreadtrum UMS9230 1H10 SoC`. `dtbo.img` has 21 entries (IDs `0x0`, `0x1900`, `0x1100`) and **no** HULK `0x00410000` entry.
- AnyKernel3 script supports only X6525/X6528/X6528B/M5A; it flashes active-slot `boot`, `vendor_boot`, `dtbo` and `vendor_dlkm`, preserves the ROM ramdisk/inactive slot, and replaces dtbo with an 8 MiB AVB footer image. It is **not** a HULK package and must not be flashed to RMX3834.
- Its `vendor_dlkm.img` is EROFS. EROFS images bootlooped on this device during earlier 5.15 work; treat the filesystem choice as a validation gate (Phase 5), not an assumption.

## Related sources (not pinned / not build inputs)

- **Official Realme HULK 5.15 source** (Android 15 / kernel 5.15): `https://github.com/realme-kernel-opensource/android_kernel_realme_ums9230`, branch `realme/ums9230_v_15.0`, tip `b5a613ab9f46756d5e475fbdb0a01e4f29018f3e`. Contains `ums9230-hulk-overlay.dts` variants. **Not a 6.18 build input**; 5.15 reference for HULK board DTS and gap-closure work only (file-level hashes/delta review still pending).
- **Seuj09 HULK 5.15.178 clean release**: `https://github.com/Seuj09/android_kernel_ums9230_5.15/releases/tag/hulk-5.15.178-clean` — `hulk` 5.15.178 reference artifacts. **Not 6.18 and not a build input**; 5.15 reference only.
- The local stock device-tree checkout used for baseline hashes is a read-only reference and has no remote configured; its artifacts are identified by SHA-256 in [`BASELINE.md`](BASELINE.md).
- Other community forks (for example Kyros70's `x6525-6.18` fork) are watched only. They are not build inputs and must not be substituted without updating pins and re-running review.

The weekend prototype in [`WEEKEND-PLAN.md`](WEEKEND-PLAN.md) uses only the pinned 6.18 release `Image` and vendor_boot modules under [Pinned upstreams](#pinned-upstreams) plus stock HULK baseline inputs; the Realme and Seuj09 HULK 5.15 references above are not prototype inputs.

## Update policy

1. Pins are immutable; never follow a branch head or `latest` in a build.
2. Any upstream bump must be a dedicated PR that updates `config/upstreams.env`, this file and `docs/BASELINE.md` together, with the reason and date.
3. Re-verify the artifact SHA-256 against the upstream `SHA256SUMS.txt`; if it differs, stop and do not build.
4. Re-check the config fragment and release package for device support, root/SUSFS changes and watchdog/hang changes; record deltas.
5. Pin the AOSP clang toolchain archive and checksum in Phase 4 before the first build workflow is merged.
6. Any upstream update that changes the kernel ABI, packaging layout or root integration requires re-running Phase 5 static validation and a fresh explicit approval gate before any device test.
7. Never commit upstream tarballs, images, `.ko` files, firmware or tokens to this repository.
