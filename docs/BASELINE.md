# Stock baseline and HULK hardware evidence

Verified on **2027-01-01** from read-only inspection of the stock device tree, its prebuilt boot artifacts, and the pinned 6.18 upstream/release. Nothing here was collected by modifying or commanding a device.

This document separates **verified facts** from **unknowns to resolve in Phase 2** (see [`PLAN.md`](PLAN.md)). If a statement is not backed by a hash, a parsed DTB/DTBO property, or a pinned upstream commit, it is marked unknown.

## 1. Device identity and stock software

| Item | Verified value |
| --- | --- |
| Marketing name | Realme Note 50 |
| Model / sales code | RMX3834 / RE5C9F |
| Board / hardware name | `ums9230_hulk` (HULK) |
| SoC | Unisoc T612 (UMS9230, qogirl6 platform) |
| Stock Android | Android 15, build `RMX3834export_15.H.05` |
| Stock kernel | `5.15.178-android13-8-g0ff3dab2ed1b-ab36` |
| Bootconfig | `androidboot.hardware=ums9230_hulk androidboot.dtbo_idx=0` |
| CPU topology (base DTB) | 6× Cortex-A55 + 2× Cortex-A75 (`arm,cortex-a55` / `arm,cortex-a75`) |
| Base DTB model / compatible | `Spreadtrum UMS9230 1H10 SoC` / `sprd,ums9230` |
| HULK DTBO identity | ID `0x00410000`, model `Spreadtrum UMS9230 HULK Board`, compatible `sprd,ums9230-hulk`, `sprd,sc-id` `ums9230 hulk 1000` |

The base DTB is a generic UMS9230 1H10 SoC tree; HULK board hardware is described by the HULK overlay entries inside stock `dtbo.img`.

## 2. Stock partition and boot layout

| Partition / property | Verified value |
| --- | --- |
| `boot` | 64 MiB; Android boot image v4; raw ARM64 kernel with empty ramdisk |
| `init_boot` | 8 MiB |
| `dtbo` | 8 MiB partition; stock `dtbo_a` payload is 2,397,623 B, padded to 8 MiB |
| `vendor_boot` | 100 MiB; v4 single `PLATFORM` fragment (~36 MB), no recovery fragment |
| `vendor_ramdisk00.lz4` | 36,105,869 B |
| `super` | 8,388,608,000 B (8,000 MiB), metadata v10.2, virtual A/B |
| Stock `dtbo_a` AVB digest | `ae5b7e13d090540a576b9189b7bb32f5246aa0ad7d5ac9fa69a27305457cda13` |
| Stock AVB top-level key SHA-1 | `30f6c776274159f5725419b959f8ff18897e1135` (private signing keys not available) |

Consequences for the port:

- The stock `boot` has no ramdisk; vendor modules live in `vendor_boot` and `vendor_dlkm`, matching the release's packaging model.
- A 6.18 candidate needs matched `boot`/`vendor_boot`/`dtbo`/`vendor_dlkm` artifacts on the active slot. Stock 5.15 vendor modules cannot be reused.
- The OEM AVB key is unavailable, so modified images cannot carry a production OEM AVB signature. The device's verified-boot/unlock state and the expected handling of AVB/verity during a test are **open questions** to settle before Phase 6.

## 3. Verified stock artifact hashes

| Artifact | Size (bytes) | SHA-256 |
| --- | --- | --- |
| `prebuilt/dtb/ums9230_hulk.dtb` | 134,558 | `44903d3728064d3953a8c41e1ad93202b28ad61896a5270b5fb1bbf6a28268bb` |
| `prebuilt/dtbo.img` | 2,397,623 | `890089e188e141477e9e2b077b70c8428ef9ee97b6447d2722f477c5f10ff0cb` |
| `prebuilt/kernel` | 49,789,440 | `4b5ada58b94859957b53ef27f26954aca4fd3d2d4f27127ee7a9d69778685382` |
| `prebuilt/vendor_ramdisk00.lz4` | 36,105,869 | `2f87cd4f82742386470f790d9f2b9a4d74c2b7221ad421d5286be9e9af58053c` |

These artifacts are not committed to this repository; the hashes identify the read-only stock baseline used for analysis.

## 4. Stock DTB/DTBO structure

- Stock `ums9230_hulk.dtb` and `dtbo.img` use the Unisoc DT table wrapper (magic `0xd7b7ab1e`, page size 2048, version 0), not a bare FDT header.
- `ums9230_hulk.dtb`: 1 table entry, 134,494-byte FDT, 873 nodes, model `Spreadtrum UMS9230 1H10 SoC`.
- `dtbo.img`: 26 table entries covering UIS7863/UIS7865, other UMS9230 boards (1H10, 4H10, 6H10, DHAKA, LATTE) and HULK.
- **HULK entries are table indices 15–19**, all ID `0x00410000`, model `Spreadtrum UMS9230 HULK Board`, compatible `sprd,ums9230-hulk`, `sprd,sc-id` `ums9230 hulk 1000`:

| Index | FDT size (bytes) | FDT nodes | Distinguishing tags observed |
| --- | --- | --- | --- |
| 15 | 94,755 | 287 | HL7138 + SGM41512 charger pair; `sensor-main@5a`, `sensor-main2@43` |
| 16 | 89,515 | 275 | BQ25910 + SGM41542 charger pair; `sensor-main@5a`, `sensor-main2@6c` |
| 17 | 85,119 | 273 | SGM41512 charger; `sensor-main@5a`, `sensor-main2@43` |
| 18 | 94,755 | 287 | HL7138 + SGM41512 charger pair; `sensor-main@5a`, `sensor-main2@43` |
| 19 | 94,965 | 286 | HL7138 + SGM41512 charger pair; `sensor-main@20`, `sensor-main2@43` |

Important caveats:

- ID `0x00410000` is **not unique** in the stock table: index 8 uses the same ID for a `sprd,ums9230-4h10` entry. Board selection cannot be assumed to depend on ID alone.
- Stock bootconfig passes `androidboot.dtbo_idx=0`, yet the HULK entries are at indices 15–19. The actual bootloader selection logic/order must be confirmed and replicated exactly when building a HULK `dtbo.img`.
- The five HULK entries show real SKU/hardware differences (charger ICs, sensor addresses, node counts). **Which of indices 15–19 matches the test RMX3834 unit is not yet known.** Do not average them into one guessed overlay.

## 5. HULK hardware inventory (from stock DTBO entries 15–19)

All rows below are extracted from the stock DTBO overlay nodes, plus HULK-specific strings found in the pinned companion module source tree. This is static evidence only; no driver binding has been tested on 6.18.

| Subsystem | Stock DTBO / baseline evidence | 6.18 / port status |
| --- | --- | --- |
| Display panels | `lcds` node lists 16 panel candidates: `lcd_icnl9916c_hjc_cd_mipi_hd`, `lcd_icnl9916c_ld_hjc_mipi_hd`, `lcd_icnl9916c_inx_mipi_hd`, `lcd_ft8057_ld_mipi_hd`, `lcd_ft8057p_ld_mipi_hd`, `lcd_ft8057p_s_ld_mipi_hd`, `lcd_hx83108a_lce_new_mipi_hd`, `lcd_hx83108a_lce_mipi_hd`, `lcd_hx83108a_boe_mipi_hd`, `lcd_td4160b_cw_boe_mipi_hd`, `lcd_td4160_cw_mipi_hd`, `lcd_td4160_cw_new_mipi_hd`, `lcd_td4160_cw_old_mipi_hd`, `lcd_g40396_truly_mipi_fhd`, `lcd_nt36672e_truly_mipi_fhd_nodsc`, `lcd_dummy_mipi_hd`. HD panels report 4 DSI lanes, work mode 1, ~71×156 mm panel size. | No HULK panel selection in 6.18; HULK display driver has a 5.15 conditional in `sprd_dsi_panel.h`. Panel list must be carried into the HULK overlay and compiled for 6.18. |
| Touch | DTBO node `omnivision_tcm@0` lists compatible drivers `omnivision_tcm-modules`, `chipone-tddi-modules`, `himax_mmi-modules`, `focaltech,fts-modules`, `jadard,jdcommon-modules`. Module tree has HULK-specific code: Himax `2.1.0.4_Hulk_04` with `HULK_LCE_{HKC_HX03,BOE_HX03,HKC_HX05,HKC_HX05K}.i`; Chipone ICNL9916C (`hulk_tp_data`); OmniVision TCM (`HULK_CW_B8_TD`). The 6.18 release contains `himax_mmi-modules.ko`, `chipone_icnl9916.ko`, `omnivision_tcm-modules.ko`, `focaltech_touch-modules.ko`, `novatek_nt36528_spi_ts.ko`. | Driver sources exist in the companion tree but HULK DTBO bindings and the actual touch IC per SKU are unconfirmed. Verify built 6.18 modules include HULK firmware/conditionals. |
| Charger / battery | `charger-manager` (`sprd,charger-manager`), two `simple-battery` nodes (`battery`, `battery1`), `oplus,common-charge`, and variant charger ICs: `halo,hl1506_cp_converter@1b` (all five), `chip,hl7138-standalone@67` + `oplus,sgm41512@6b` (indices 15, 18, 19), `oplus,sgm41512@6b` (index 17), `oplus,bq25910-charger@4b` + `oplus,sgm41542@3b` (index 16). OPLUS charger driver sources exist under `vendor/oplus/kernel/charger`. | Need HULK charger nodes and matching 6.18 OPLUS charger modules enabled; verify all five variants or the selected SKU. |
| Sensorhub / sensors | DTBO nodes `sprd,sensor-main`, `sprd,sensor-sub`, `sprd,sensor-main2`, `sprd,sensor-sub2`: `sensor-main@5a` (or `@20` in index 19), `sensor-sub@20`, `sensor-main2@43` (or `@6c` in index 16), `sensor-sub2@6e`. Companion tree has sensor drivers under `bsp/modules/kernel5.15/input/misc` (accelerometer, ALS/proximity, gyro/magnetometer families). | Need HULK sensor node addresses, sensorhub firmware/userspace dependencies and module build against 6.18; not validated. |
| Fingerprint | DTBO `fingerprint@0`, compatible `jiiov,fingerprint`, `anc,gpio_irq=168`, `anc,gpio_rst=164`, `anc,gpio_pwr=122`. Companion tree has `bsp/modules/kernel5.15/input/fingerprint/jiiov`. | Driver exists in 5.15-derived tree; 6.18 build/DTBO binding not yet verified. |
| NFC | DTBO contains both `sec-nfc@27` (`sec-nfc`) and `nxp,pn557@28` (`nxp,pn557`) nodes. Companion tree has `bsp/modules/kernel5.15/nfc/SN4V`. | Which NFC controller is populated per variant is unknown; 6.18 driver availability for both options is unconfirmed. |
| ToF | DTBO node `vl53l0@52`, compatible `st,stmvl53l0`; companion tree has `bsp/modules/kernel5.15/input/misc/vl53L0`. | 6.18 build/DTBO binding not yet verified. |
| Flash | DTBO `flash-pwm`, compatible `sprd,flash-pwm-sgm3785`; companion camera tree contains `camera/flash/sgm3785` and other flash IC drivers. | Add HULK flash node and ensure matching 6.18 flash driver is built. |
| Audio | DTBO `audio-voice-trig` is `status=disable`; companion tree has `bsp/modules/kernel5.15/audio` and `bsp/modules/common/vender/audio`. | HULK codec/PA/audio routing config not yet mapped; depends on stock vendor/Realme source in Phase 2. |
| WCN (Wi-Fi / BT / FM / GNSS) | DTBO `sprd-marlin3` (`unisoc,marlin3lite_sdio`) with `wlan` (`sprd,sc2355-sdio-wifi`), `sprd-mtty`, `sprd-fm`, `gnss`; firmware paths `/dev/block/by-name/wcnmodem` and `/vendor/firmware/gnssmodem.bin`. Companion SC2355 sources contain HULK FCC tables and `wifi_board_config_hulk.ini` / `wifi_board_config_hulkbc.ini`. | HULK WCN config exists in companion sources; DTBO bindings, firmware files and 6.18 WCN module build still need verification. |
| Cameras | DTBO I2C sensor slots: `sprd,sensor-main` @`0x5a` (or `0x20` index 19), `sprd,sensor-sub` @`0x20`, `sprd,sensor-main2` @`0x43` (or `0x6c` index 16), `sprd,sensor-sub2` @`0x6e`. Companion tree has `bsp/modules/common/camera` (sensor/CAM sys/flash). | Exact camera sensor models and HULK HAL/kernel mapping not yet established; camera bring-up is a major Phase 2/3 task. |
| Storage | eMMC baseline (SDIO/SDHCI); 6.18 release includes `sdhci-sprd.ko`, `mmc_hsq.ko`, `mmc_swcq.ko` in vendor_boot. Partition budgets: boot 64 MiB, init_boot 8 MiB, dtbo 8 MiB, vendor_boot 100 MiB, super 8,000 MiB. | Storage itself is common UMS9230, but 6.18 must mount HULK `vendor_dlkm`/super layout and survive EROFS/ext4 packaging checks. |
| Modem / USB | UMS9230 modem/SIPC stack; release module set includes `sipc-core.ko`, `sipx.ko`, `sblock_bridge.ko`, `sprd_modem_loader.ko`; DTBO includes `usb-c-connector`. | HULK modem firmware stays stock/vendor; compatibility with 6.18 SIPC/modem loader must be validated during Phase 6. |
| Suspend / reset / watchdog | 6.18 `drivers/unisoc_platform/hang_debug/sprd_wdf.c` still uses `this_cpu_ptr(&sprd_wdt_hrtimer)` at lines 88/114/146/192; `CONFIG_SPRD_APHANG=m`, `CONFIG_SPRD_WDF_FEED_TIME_MS=8000`. Stock 5.15 `sprd_aphang.ko` has the same pattern. | Unresolved; do not claim fixed. Suspend/reset soak is a required Phase 6 stage. |

## 6. Baseline 6.18 upstream and the HULK gap

- Kernel pin: `Seuj09/android_kernel_ums9230_5.15` @ `6a604fb0035d4de72df95310db9d02e57efc6160`, Linux `6.18.70`.
- Module pin: `Seuj09/android_kernel_modules_and_devicetree_realme_ums9230` @ `79e2cc9ac7844d715981d95b98e760f3ae1ba1eb`.
- Reference release: `v1.0-6.18`, asset `Helix-Tweaked-UMS9230-6.18-v1.0-AK3.zip`, SHA-256 `069500eb3fd92a47fc29350d9eec30965456ec334968d9e4b4627d6ef8158358`, vermagic `6.18.70-Helix-Tweaked-v1.0` (aarch64, `MODVERSIONS`).
- Supported boards in the pinned 6.18 kernel tree: X6525, X6528, X6528B, M5A only. There are **no HULK DTS/DTBO sources**.
- Release DTB `x6525_dtb.img`: model `Spreadtrum UMS9230 1H10 SoC` (134,813 B). Release `dtbo.img`: 21 entries with IDs `0x0`, `0x1900`, `0x1100`, none with HULK ID `0x00410000`.
- Release AnyKernel3 script accepts only X6525/X6528/X6528B/M5A and flashes active-slot `boot`, `vendor_boot`, `dtbo`, `vendor_dlkm`; it is **not** safe for RMX3834.
- Release module payload: 232 `.ko` files (98 in `vendor_boot`, 134 in `vendor_dlkm`); stock 5.15 modules cannot load against 6.18 due to KMI/vermagic/`MODVERSIONS` mismatch, so the 6.18 module set must be rebuilt for HULK.

## 7. Known hazards and prior observations

- **EROFS bootloop history:** EROFS images bootlooped on this device during previous 5.15 work. The reference 6.18 release packs `vendor_dlkm.img` as EROFS (6,676,480 B) and flashes it into `super` via lptools. Verify filesystem support/packaging statically (and consider ext4 as fallback) before any device test.
- **Fastbootd/recovery access risk:** from earlier U-Boot observation, only the DOWNLOAD_MODE key combination was verified; `adb reboot recovery` via the misc BCB works when Android boots; no verified hardware key combo exists for recovery or fastbootd. If a custom boot fails before Android starts, reaching fastbootd for rollback is therefore an **open safety risk** that must be resolved before Phase 6.
- **SUSFS / reset boundary:** previous 5.15 random reboots stopped after disabling the external SUSFS loader (user test, 2027-01-01). The 6.18 release config has `CONFIG_KSU=y`, `CONFIG_KSU_MULTI_MANAGER_SUPPORT=y`, `CONFIG_KSU_TRACEPOINT_HOOK=y`, and `# CONFIG_KSU_SUSFS is not set`. SUSFS stays out of scope until the reset issue is understood. KernelSU-Next provides an android17-6.18 LKM path, but root manager integration is also out of scope for initial bring-up.
- **`sprd_wdf` per-CPU timer:** the 6.18 `sprd_wdf.c` still contains the `this_cpu_ptr(&sprd_wdt_hrtimer)` pattern (lines 88/114/146/192). An external non-SUSFS UMS9620 fix (`480f901`) targeted this pattern, but it has not been applied or validated for HULK here. Do not represent the watchdog/reset issue as fixed.

## 8. Verified vs unknown

**Verified**

- Device identity, stock build/kernel, bootconfig and partition budgets.
- Stock artifact sizes and SHA-256 hashes.
- Stock DTB/DTBO Unisoc table structure; HULK entries at indices 15–19, ID `0x00410000`.
- HULK hardware nodes listed in Section 5 from the stock DTBO.
- 6.18 kernel/module commits, release artifact SHA-256, release supported device list, absence of HULK DTBO in the release, and release module partition split.
- HULK-specific touch/WCN/display strings in the companion module tree.
- `sprd_wdf.c` timer pattern still present in pinned kernel.

**Unknown / must be resolved in Phase 2+**

- Which HULK DTBO entry (15–19) corresponds to the RMX3834 unit under test, and the real SKU differences (panel, touch IC, charger, sensor addresses, NFC, cameras).
- How the bootloader selects a DTBO entry when bootconfig shows `dtbo_idx=0` while HULK entries are 15–19, and whether 4H10 ID collision (`0x00410000`) matters.
- Realme 5.15 HULK overlay source availability/provenance and exact delta vs stock DTBO.
- Unlock/AVB/verity state of the test phone and how unsigned/test images will be handled safely.
- A guaranteed fastbootd/recovery entry path after a failed boot.
- HULK camera sensor models, audio codec/PA configuration, modem firmware interface dependencies, NFC variant, and exact panel/touch SKU.
- Whether `vendor_dlkm` must be EROFS or ext4 for reliable boot on this device.
- Whether watchdog/reset behavior is acceptable without a `sprd_wdf` fix; root/SUSFS timing and scope.
