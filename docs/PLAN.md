# HULK GKI 6.18 port plan

**Status:** draft / foundation only. No phase beyond Phase 1 desk work has started. Nothing here authorizes flashing, booting or modifying a device.

> **Revision note (2027-01-01):** wildcard research found a fast, weekend-sized minimal boot/display probe path in [`WEEKEND-PLAN.md`](WEEKEND-PLAN.md). It pairs the pinned 6.18 release `Image`/vendor_boot modules with the stock HULK DTB, stock `dtbo` and stock `vendor_boot` shell, touching only `boot` + `vendor_boot` via fastbootd after Gate D. It is a narrow prototype, not a daily driver, and does not replace the full-port phases below or change any gate/safety rule. Module gaps remain follow-up work. No device action has occurred.

Target: Realme Note 50 (`RMX3834` / `RE5C9F`, board `ums9230_hulk`, Unisoc T612) on the pinned UMS9230 Linux 6.18 GKI kernel and companion modules in [`config/upstreams.env`](../config/upstreams.env).

## How to read this plan

- Phases are sequential on the critical path: **1 → 2 → 3 → 4 → 5 → [Gate D] → 6**. Phase 7 is a parallel/post-boot track; Phase 8 is a living register.
- Every phase has **tasks**, **dependencies**, **exit criteria**, **verification**, and an **approval gate**.
- "Approval" means explicit user approval recorded in the issue/PR or test log. No automated or assumed approval counts.
- **Device safety rule:** no device command, flash, reboot or probe is permitted before Gate D. After Gate D, the first test is **fastbootd-only**, slot-aware, backed up, one variable at a time, with stop conditions below.
- No release or flashable public package is produced until Phase 5 static validation passes, Phase 6 succeeds, and the user explicitly signs off.

### Phase overview

| Phase | Name | Main outcome | Gate |
| --- | --- | --- | --- |
| 1 | Baseline freeze, repo and CI foundation | Pinned facts, docs, safety rules; no fake CI | Gate A: foundation accepted |
| 2 | HULK hardware baseline and DTS/DTBO enablement | HULK DTB + DTBO sources that compile and map all hardware | Gate B1: HULK DTBO review |
| 3 | Board modules and firmware vs 6.18 modules tree | Complete 6.18-built HULK module manifest, no stock 5.15 modules | Gate B2: module + filesystem review |
| 4 | CI-only build pipeline | Pinned, repeatable CI build of kernel/modules/DTB/DTBO/boot/vendor_boot/vendor_dlkm | Gate C: CI artifact review |
| 5 | Dry-run and static validation | Header, size, AVB, module and filesystem validation report | **Gate D: explicit approval to flash** |
| 6 | Gated first device test | Fastbootd-only staged bring-up with rollback and soak | Per-stage pauses + release sign-off |
| 7 | Root / SUSFS boundary | Honest non-SUSFS baseline, watchdog tracking, separate decisions | Separate approval for any root/SUSFS change |
| 8 | Risks, open questions, non-goals, effort and ordering | Living risk/decision register | Reviewed at each gate |

---

## Phase 1 — Baseline freeze, repository and CI foundation

**Objective:** freeze verifiable facts, define the safety boundary, and publish a small, honest foundation repository. No build claims.

### Tasks

- [x] Record stock device identity, partition layout, bootconfig and prebuilt hashes in [`BASELINE.md`](BASELINE.md).
- [x] Pin kernel, companion-module and reference-release provenance (commits, URLs, artifact SHA-256) in [`UPSTREAM.md`](UPSTREAM.md) and [`config/upstreams.env`](../config/upstreams.env).
- [x] Add GPL-2.0 license, provenance notice, `.gitignore`, overlay placeholder and scripts status.
- [x] Explicitly omit `.github/workflows/` until Phase 4 inputs exist; document why in [`scripts/README.md`](../scripts/README.md).
- [x] Encode safety rules in [`README.md`](../README.md): no unapproved device actions, fastbootd-only first test, no stock 5.15 modules on 6.18, EROFS caution, no unresolved-fix claims.
- [ ] Review and merge the foundation on `main`; keep overlay/upstream changes out of this repo until their phase.
- [ ] Decide how phase approvals and test reports are recorded (PR checklists or issue templates).

### Dependencies

- Read-only stock tree and pinned upstream checkouts for verification.

### Exit criteria

- All foundation files present; upstream and stock hashes reproducible.
- `scripts/check-foundation.sh` passes; repository content remains far below 1 MiB with no binaries or secrets.
- No build workflow, no release artifact, no device script exists yet.

### Verification

- `./scripts/check-foundation.sh`.
- Manual cross-check of `config/upstreams.env` against `docs/UPSTREAM.md` and `docs/BASELINE.md`.
- Confirm the pinned release artifact's SHA-256 matches its published `SHA256SUMS.txt`.

### Approval gate — Gate A

User accepts the foundation scope, safety rules and the plan before Phase 2 begins. Approval for desk work is **not** approval for any device action.

---

## Phase 2 — HULK hardware baseline and DTS/DTBO enablement

**Objective:** produce HULK base DTB/DTBO sources in the overlay that compile against the pinned 6.18 kernel and describe every HULK subsystem, without relying on X6525 defaults.

### Tasks

- [ ] Obtain and pin the Realme Android 15 / kernel 5.15 open-source HULK DTS (`ums9230-hulk-overlay.dts` and related DTSI) with URL, release tag and file hashes; diff against the parsed stock DTBO entries. Do not vendor unverified blobs. **Update 2027-01-01:** official source exists at `https://github.com/realme-kernel-opensource/android_kernel_realme_ums9230`, branch `realme/ums9230_v_15.0`, tip `b5a613ab9f46756d5e475fbdb0a01e4f29018f3e`; it contains `ums9230-hulk-overlay.dts` variants. File-level hashes/license and delta review remain open; it is a 5.15 reference, not a 6.18 build input.
- [ ] Decompile and catalogue stock HULK DTBO entries 15–19 (`id 0x00410000`, `sprd,ums9230-hulk`, `sprd,sc-id` `ums9230 hulk 1000`) property by property.
- [ ] Resolve the stock table quirks before writing output:
  - ID `0x00410000` also appears on a `4h10` entry (index 8); confirm selection does not collide.
  - Stock bootconfig records `androidboot.dtbo_idx=0` while HULK entries are indices 15–19; confirm the bootloader selection contract and replicate the required table layout/order. **Update 2027-01-01:** runtime LK evidence shows `dtsi_name=23711`, `target_dtsino:23711`, and LK replacing `androidboot.dtbo_idx` to `22`; prebuilt stock `dtbo` entry index 17 has `dtsi 23711`. This means stock `dtbo` can be preserved for the weekend prototype ([`WEEKEND-PLAN.md`](WEEKEND-PLAN.md)); the exact index-17 vs `dtbo_idx=22` relationship and full-port table replication still need live confirmation.
- [ ] Establish the hardware variant coverage decision: all five HULK overlay variants or one targeted SKU. If the test unit's variant is needed, request explicit approval for a read-only device inventory step; never assume from DTBO ordering. **Update 2027-01-01:** runtime panel evidence `lcd_name=lcd_icnl9916c_inx_mipi_hd` and LK selection `dtsi 23711` narrow the active variant; touch IC, charger variant, sensor addresses, NFC and camera details remain open.
- [ ] Implement HULK DTS/overlay in `overlay/dts/` and a HULK config delta in `overlay/config/` (do not edit upstream checkouts in place).
- [ ] Work the subsystem checklist below and record evidence/owner per row.
- [ ] Add static property tests/diffs comparing compiled HULK DTB/DTBO against stock entries 15–19 (expected deltas only).
- [ ] Package DTBO in the Unisoc table format (magic `0xd7b7ab1e`, page size 2048) with HULK entries and required variants; keep partition/padding limits in mind (stock `dtbo.img` 2,397,623 B, partition 8 MiB).

### Hardware checklist (minimum coverage)

| Area | Stock baseline evidence | Required Phase 2 action |
| --- | --- | --- |
| Board ID vs X6525 | HULK: id `0x00410000`, `sprd,ums9230-hulk`, `ums9230 hulk 1000`; X6525 release uses IDs `0x0`/`0x1900`/`0x1100` and model `1H10` | HULK DTB/DTBO entries must identify `ums9230-hulk`; never fall back to X6525 tables. Keep stock IDs/ordering contract. |
| Panels / display | 16 panel candidates in `lcds`; HULK conditional in companion `sprd_dsi_panel.h` | Carry supported HULK panel nodes/selection, DSI timings, backlight; verify HULK panel fix compiles for 6.18. |
| Touch | `omnivision_tcm@0` with Himax/Chipone/OmniVision/Focaltech/Jadard compatibles; HULK Himax/Chipone/OmniVision code in companion tree | Bind correct touch node per variant; ensure matching HULK touch module/firmware is built and loaded. |
| Charger / battery | `charger-manager`, `battery` + `battery1`, `hl1506_cp_converter`, plus variant-specific HL7138/SGM41512/SGM41542/BQ25910 and `oplus,common-charge` | Encode variant charger nodes and battery data; identify fuel-gauge/thermal dependencies; verify OPLUS charger driver build. |
| Sensorhub | `sprd,sensor-main/sub/main2/sub2` at variant-dependent addresses; sensor drivers under `input/misc` | Match I2C addresses per variant; confirm sensorhub/userspace dependency and 6.18 module availability. |
| Fingerprint | `jiiov,fingerprint` at `fingerprint@0` (IRQ 168, reset 164, power 122) | Add DTBO node and verify Jiiov driver builds against 6.18. |
| NFC | Both `sec-nfc@27` and `nxp,pn557@28` nodes exist in stock DTBO; companion has `SN4V` | Determine active controller/variant; verify 6.18 driver support for the selected option. |
| ToF | `vl53l0@52` (`st,stmvl53l0`); companion `input/misc/vl53L0` | Add node and build matching module. |
| Flash | `flash-pwm` (`sprd,flash-pwm-sgm3785`) | Add node and build SGM3785 flash driver. |
| Audio | `audio-voice-trig` disabled; companion audio trees | Map HULK codec/PA/routing from stock/Realme source; encode nodes and required modules. |
| WCN | `sprd-marlin3` → `sc2355-sdio-wifi`, `sprd-mtty`, `sprd-fm`, `gnss`; firmware paths `/dev/block/by-name/wcnmodem`, `/vendor/firmware/gnssmodem.bin`; HULK FCC + `wifi_board_config_hulk*.ini` | Add nodes, ensure HULK WCN config is selected, list external firmware/block dependencies. |
| Cameras | Sensor I2C slots `sensor-main/sub/main2/sub2` with variant addresses; companion `common/camera` | Identify actual HULK sensors per variant/slot and power/clock sequences; add DTBO nodes; enable camera modules. |
| Storage / modem | eMMC/SDHCI baseline; SIPC/modem module stack; super metadata v10.2 virtual A/B | Keep common UMS9230 storage, USB and SIPC/modem nodes; confirm they are present in HULK overlay and compatible with stock vendor firmware. |

### Dependencies

- Phase 1 Gate A.

### Exit criteria

- HULK DTB and DTBO compile from overlay sources using the pinned 6.18 DTC/mkdtboimg tools.
- HULK table entries parse correctly, use the agreed IDs/layout, and fit the 8 MiB dtbo partition budget.
- Hardware checklist rows are all resolved with evidence (not "X6525 default").
- Diff report against stock HULK entries 15–19 reviewed; every difference intentional.

### Verification

- `dtc`/overlay compile without errors; parse output with a Unisoc table parser asserting magic, page size, entry IDs and ordering.
- Decompile compiled output and property-diff against stock HULK DTBO entries 15–19.
- Confirm no X6525/1H10-only assumptions remain and the 4H10 ID collision is handled.
- Size check vs 8 MiB `dtbo` partition.

### Approval gate — Gate B1

User reviews the HULK DTBO layout, variant coverage and hardware mapping before module adaptation and CI packaging are finalized.

---

## Phase 3 — Board modules and firmware vs 6.18 modules tree

**Objective:** define and adapt every HULK vendor module and firmware dependency so it builds against 6.18 and never relies on incompatible stock 5.15 modules.

> **Weekend shortcut (2027-01-01):** the minimal prototype in [`WEEKEND-PLAN.md`](WEEKEND-PLAN.md) keeps stock `vendor_dlkm`/`super` untouched and reuses the stock `vendor_boot` shell with the pinned 6.18 release's vendor_boot modules (starting with 98). The full module manifest/rebuild scope below remains required for the full port and W5 gap closure; stock 5.15 `.ko` files must never be packaged for 6.18.

### Tasks

- [ ] Build a complete module manifest for HULK: module name, source path in pinned companion tree, partition (`vendor_boot` vs `vendor_dlkm`), load stage, firmware dependency, owner.
- [ ] Close verified HULK module gaps (2027-01-01): the 6.18 release omits OPLUS charger (`sprd,charger-manager` / `oplus,common-charge` / `oplus,sgm41512`) and `CONFIG_OPLUS_CHG` is not wired; JIOV fingerprint, SEC NFC, LCD bias, SGM3785 flash, VL53L0 ToF and extra touch variants are also missing. Sources exist for several; track and close in W5 / Phase 3, not in the weekend probe.
- [ ] Compare stock 5.15 / reference release module lists (reference release: 98 modules in `vendor_boot`, 134 in `vendor_dlkm`) with the HULK manifest; mark added, removed and HULK-specific modules.
- [ ] Port/adapt HULK-specific module sources in `overlay/modules/` for 6.18 APIs where needed (touch, display, WCN, charger, camera, sensors).
- [ ] Confirm all modules are built from source against the pinned 6.18.70 kernel; **never** package stock 5.15 `.ko` files (KMI/vermagic/`MODVERSIONS` mismatch).
- [ ] Inventory firmware/blobs needed at runtime (WCN, GNSS, camera, audio, touch, panels): paths, source partition, redistribution terms. Do not commit blobs or firmware here.
- [ ] Define module load order and metadata (`modules.dep`, `modules.load`, recovery/charger/cali variants where applicable); verify every dependency is satisfied within the right partition/stage.
- [ ] Decide `vendor_dlkm` filesystem: EROFS vs ext4. EROFS images previously bootlooped on this device; record the risk, required verification, and fallback plan before building.
- [ ] Define ramdisk policy for `vendor_boot`/`boot`: preserve stock ramdisk (`boot` ramdisk is empty; stock `vendor_boot` is v4 single `PLATFORM` ~36 MB) or build a minimal pinned ramdisk. Explicitly ensure no stale 5.15 module directories are loaded.
- [ ] Keep root/SUSFS out of scope: `CONFIG_KSU_SUSFS` stays unset; do not add external SUSFS loader; document watchdog/`sprd_wdf` as an open issue.

### Dependencies

- Phase 2 hardware inventory (module work can start once the hardware checklist is stable).

### Exit criteria

- Manifest covers every required subsystem and is reconciled with the Phase 2 DTBO nodes.
- Every listed module builds against pinned 6.18.70; no stock 5.15 module in any payload.
- Filesystem choice, ramdisk policy and firmware dependencies are documented.
- No firmware, binary blobs or tokens enter the repository.

### Verification

- `modinfo` on every module: vermagic `6.18.70-Helix-Tweaked-v1.0`, aarch64, `MODVERSIONS`.
- Symbol/dependency checks (`modprobe --dump-modversions`, `modules.dep` consistency, no unresolved symbols).
- Manifest diff against release/stock module lists; audit of `overlay/` for no SUSFS and no binaries.
- Static check that firmware paths match stock/vendor locations and do not depend on missing files.

### Approval gate — Gate B2

User reviews the module manifest, `vendor_dlkm` filesystem decision and ramdisk policy before CI packaging is enabled.

---

## Phase 4 — CI-only build pipeline

**Objective:** build HULK artifacts only in pinned, reproducible CI from Phase 2/3 inputs; never locally ad hoc and never publish releases automatically.

> **Weekend prototype exception (2027-01-01):** the dispatch-only packaging workflow designed in [`WEEKEND-PLAN.md`](WEEKEND-PLAN.md) W1 is a narrow prototype pipeline that does not rebuild the kernel/modules; it packages the pinned release `Image` + vendor_boot modules with stock DTB/shell inputs. It is not the full Phase 4 build pipeline, does not replace Gate C, and is not added to this planning repo now.

### Tasks

- [ ] Add `.github/workflows/` only now that DTS/DTBO and module inputs exist; triggers: `workflow_dispatch` (and optionally a dedicated non-release branch). No tag/release trigger, no auto-publish.
- [ ] Pin everything: runner image, AOSP clang archive + SHA-256 (upstream expects `android17-release` / `clang-r596125`), `mkdtboimg.py` source/commit, kernel commit, modules commit, overlay commit.
- [ ] Checkout sources at pinned commit SHAs (not branch heads); apply `overlay/` patches deterministically; fail if a checkout hash differs.
- [ ] Build:
  - kernel `Image` with the HULK config delta based on `sprd_gki_x6525_618.fragment`;
  - HULK-compatible vendor modules against that kernel;
  - base DTB + HULK DTBO table (Unisoc wrapper, page size 2048, target partition padding);
  - `boot` image (Android boot v4, policy for empty ramdisk preserved/built);
  - `vendor_boot` v4 (single `PLATFORM` fragment; DTB + modules + preserved/built ramdisk, compressed as needed);
  - `vendor_dlkm` image in the Phase 3 chosen filesystem (EROFS or ext4);
  - `SHA256SUMS` and build metadata (source commits, tool versions, command lines, LTO mode).
- [ ] Run Phase 5 static validation inside CI before uploading artifacts; fail closed on any check failure.
- [ ] Upload workflow artifacts (retained, hashed) only; do **not** create GitHub Releases, sign with OEM keys or upload AnyKernel3 zips yet.
- [ ] Record build resource settings: upstream reference uses a 240-minute timeout and a 16 GiB swap file for full LTO; select and document LTO mode/runner capacity.
- [ ] First device test will use raw images from CI artifacts via fastbootd, not an AnyKernel3 zip.

### Dependencies

- Phase 2 Gate B1 and Phase 3 Gate B2.

### Exit criteria

- Clean-checkout CI run (no local build required) produces all artifacts and `SHA256SUMS`.
- All inputs are commit/hash pinned; workflow contains no secrets and no release/flash step.
- Static validation passes; artifact manifest matches Phase 3 manifest.

### Verification

- Re-run the workflow from a clean workspace; compare checksums or document any nondeterminism (timestamps/toolchain).
- Inspect artifact contents against the module manifest; confirm no 5.15 `.ko` and no SUSFS patches.
- Review logs for pin enforcement and absent secret usage.

### Approval gate — Gate C

User reviews the CI run, artifact list, build metadata and validation summary before Gate D is requested.

---

## Phase 5 — Dry-run and static validation (no device)

**Objective:** prove the candidate images are internally consistent, fit their partitions, and have an honest AVB/verity/EROFS story before touching hardware.

### Tasks

- [ ] Validate image headers:
  - `boot` v4 layout, kernel/ramdisk fields, size;
  - `vendor_boot` v4 header/fragments (single `PLATFORM`, no accidental recovery fragment without plan), DTB/ramdisk placement;
  - `dtbo` Unisoc table magic/version/page size/count/IDs; decompress/decompile FDTs and verify HULK entries.
- [ ] Validate DTBO content: diff compiled HULK entries against stock entries 15–19; confirm expected properties only.
- [ ] Validate partition budgets:
  - `boot` ≤ 64 MiB;
  - `init_boot` ≤ 8 MiB (untouched unless explicitly planned);
  - `dtbo` ≤ 8 MiB partition (record payload size/padding);
  - `vendor_boot` ≤ 100 MiB;
  - `vendor_dlkm` fits its logical partition and super free space; dry-run super metadata check with lptools offline (no device).
- [ ] Validate AVB awareness: record digest/footer/verity state; confirm OEM key mismatch is expected; verify candidate set does not silently alter `vbmeta`/verity flags; document how bootloader unlock/verity state is expected to behave and what rollback must restore.
- [ ] Validate modules: exact vermagic, `MODVERSIONS` CRCs match built kernel, no unresolved symbols, load lists and dependencies, required HULK modules present, zero stock 5.15 modules.
- [ ] Validate ramdisk/init/fstab: module load paths, firmware search paths/cmdline flags, first-stage mount of `vendor_dlkm`; no stale 5.15 paths.
- [ ] Validate filesystem: check EROFS image integrity (or ext4 `e2fsck`) against the known EROFS bootloop history; confirm kernel config supports the chosen filesystem and logical partition layout.
- [ ] Negative controls: assert HULK ID selector rejects the X6525 release dtbo; assert a stock 5.15 module fails vermagic check; verify the reference AnyKernel3 script would reject HULK.
- [ ] Write a static validation report (text + hashes, no binaries) into the repo or PR.

### Dependencies

- Phase 4 Gate C.

### Exit criteria

- All static checks pass and the validation report is reviewed.
- Any residual risk (EROFS, AVB state, fastbootd rollback access) is explicitly listed and accepted by the user before Gate D.

### Verification

- Automated validation script + independent manual spot-check of headers, table IDs, sizes and module vermagic.
- Compare candidate `SHA256SUMS` with the approved build record.

### Approval gate — Gate D (mandatory, explicit)

The user approves the **exact artifact hashes**, target slot, backup/rollback plan, fastbootd access path and stop conditions before any device action. Without this explicit approval, Phase 6 does not start.

---

## Phase 6 — Gated first device test (fastbootd only)

**Objective:** validate the candidate on the RMX3834 test unit with minimal, reversible, staged steps. The test phone must not be treated as expendable, and no testing happens without Gate D approval.

> **Weekend prototype note (2027-01-01):** the weekend probe in [`WEEKEND-PLAN.md`](WEEKEND-PLAN.md) is narrower than this full Phase 6: via fastbootd it flashes only `boot` + `vendor_boot` on the active slot, keeping stock `dtbo`, `init_boot`, `super`/`vendor_dlkm` and `vbmeta` untouched, and stops after the first probe for review. Gate D approval, fastbootd-only path, backup/rollback readiness and all stop conditions below still apply.

### Preconditions checklist

- [ ] Written Gate D approval naming artifact SHA-256s, active slot and test session.
- [ ] Resolve the rollback entry risk first: no hardware key combo for recovery/fastbootd is verified (only DOWNLOAD_MODE was observed; `adb reboot recovery` via misc BCB works while Android boots). Do not flash unless fastbootd/rollback access after a failed boot is reliably established.
- [ ] Confirm bootloader unlock/AVB/verity state and record it; no unlock/lock or vbmeta/verity flag changes are part of the initial test.
- [ ] Battery charge sufficient (recommend ≥ 50%), stable USB connection, host fastboot supports fastbootd/logical partitions.
- [ ] Full stock backup, hashed and stored off-device: `boot_a/b`, `init_boot_a/b` (if present), `dtbo_a/b`, `vendor_boot_a/b`, `vendor_dlkm`, `vbmeta`/system/vendor vbmeta, super metadata/logical partition table, plus baseline prebuilts from `docs/BASELINE.md`.
- [ ] Verify backup restore drill is understood; rollback uses fastbootd only and stock images with verified hashes.
- [ ] Confirm the candidate has no AnyKernel3 package; only raw CI artifacts flashed via fastbootd to the active slot.

### Staged test plan

No device commands are run during this planning phase. When approved, follow the stages in order and pause after each for review.

| Stage | Action / checks | Advance condition |
| --- | --- | --- |
| 0. Stock pre-flight | Boot stock Android, record build/kernel/slot, verify ability to enter fastbootd and return cleanly, verify backups/readback hashes | All access and backups confirmed |
| 1. Minimum boot set | Via fastbootd active slot only, flash matching `boot`, `dtbo`, `vendor_boot`, `vendor_dlkm`; reboot; observe boot, check logs once booted | Boots, stable, display/touch alive; otherwise stop + rollback |
| 2. Display + touch | Verify boot UI, brightness, panel/touch SKU, multi-touch, sleep/wake, no flicker/black screen | Display and touch fully functional |
| 3. Storage | Verify mounts, `/data` integrity, `vendor_dlkm` mount, super logical partitions, read/write smoke, reboot persistence | No mount errors, no EROFS/FS errors, no data loss |
| 4. Modem (+ audio call path) | SIM registration, calls/SMS/data, airplane toggle, audio playback/mic during call | Cellular and call audio work |
| 5. WCN | Wi-Fi scan/connect, Bluetooth discover/pair, GNSS, FM if hardware supports; check firmware load | All WCN functions pass |
| 6. Charger / battery / thermal | Plug/unplug, charge status/current, OTG if applicable, thermal zones/battery temperature | Normal charging and thermals, no overheating |
| 7. Sensors / fingerprint / NFC / ToF / cameras / flash / audio | Sensorhub, accelerometer/ALS/prox, fingerprint enroll/unlock, NFC read, ToF, front/rear camera photo/video, flash, audio playback/mic | Each feature passes or is documented as known limitation |
| 8. Suspend / reset soak | Screen-off idle, repeated suspend/resume cycles, at least 30 min and overnight soak as approved; monitor resets/watchdog/pstore logs | No unexpected reboots or watchdog resets; any reset is a failure to investigate |

**One variable at a time:** after the minimum boot set, change only one artifact/parameter per iteration, always with rollback ready. Compare variants/panels/chargers one at a time rather than bundling assumptions.

**Observation note:** a clean soak is evidence about this build only. Do not claim the `sprd_wdf` timer issue is fixed; see Phase 7.

### Stop conditions (immediate rollback + stop + report)

Stop testing and restore stock if any of the following occurs:

- Device fails to enumerate in fastbootd after a flash, or bootloader state is uncertain.
- No boot, black screen, bootloop, or no display after the expected boot window.
- Storage mount failure, filesystem/EROFS error, super/partition corruption, or any sign of data loss.
- Kernel panic, repeated modem crash, or IMEI/baseband abnormality.
- Unexpected watchdog/reset during idle or soak.
- Abnormal battery/thermal behavior or hardware smell/heat.
- Any need to guess about device state.

After rollback, verify stock boot and partition hashes, then report results to the user. No immediate retry without user review and a new approval.

### Approval gates

- **Gate D** before any device command.
- Pause and report after each stage; continue only after explicit user approval. Any anomaly requires user review even if the device still boots.
- No public release / AnyKernel3 package / root add-on until all stages pass, soak is clean, and the user explicitly signs off.

### Exit criteria

- All stages pass, or failures are fully diagnosed with safe rollback verified.
- Evidence logs captured per stage and summarized in a test report with hashes and build metadata.
- Rollback verified at least once.
- User sign-off recorded.

---

## Phase 7 — Root / SUSFS boundary and follow-up

**Objective:** keep root-hiding complexity out of initial bring-up and keep unresolved reset/watchdog claims honest.

### Baseline facts

- Pinned 6.18 kernel config has `CONFIG_KSU=y`, `CONFIG_KSU_MULTI_MANAGER_SUPPORT=y`, `CONFIG_KSU_TRACEPOINT_HOOK=y`, and `# CONFIG_KSU_SUSFS is not set`. The release embeds KSU/ReSukiSU provenance; SUSFS is not enabled.
- Previous 5.15 random reboots stopped after disabling the external SUSFS loader (user test, 2027-01-01). SUSFS remains **out of scope until the reset issue is understood and fixed**.
- KernelSU-Next provides an android17-6.18 LKM path; it is a candidate for later, not a bring-up requirement.
- `sprd_wdf.c` still uses `this_cpu_ptr(&sprd_wdt_hrtimer)` at lines 88/114/146/192; stock 5.15 `sprd_aphang.ko` has the same pattern. An external non-SUSFS UMS9620 fix (`480f901`) targeted this pattern but is not applied/validated here. **Do not claim the reset issue is fixed.**

### Tasks

- [ ] Keep `CONFIG_KSU_SUSFS` off and add no external SUSFS loader/patches during bring-up.
- [ ] Decide built-in KSU vs KernelSU-Next LKM only after Phase 6 baseline stability is known; record the decision and rationale.
- [ ] Track `sprd_wdf` separately: review `this_cpu_ptr` usage against the UMS9620 fix, decide whether a minimal backport is warranted, and test suspend/reset behavior in isolation before/after.
- [ ] Re-entry criteria for any SUSFS work: documented root cause of prior resets, stable non-SUSFS soak baseline, isolated patch with clean revert, dedicated regression test plan, explicit user approval.

### Dependencies

- Phase 6 for stability evidence; offline analysis can begin earlier.

### Exit criteria

- Bring-up artifacts contain no SUSFS changes; watchdog/reset status is documented honestly.
- Root manager decision is recorded or explicitly deferred.

### Verification

- Config diff confirms `CONFIG_KSU_SUSFS` remains unset; overlay audit shows no SUSFS patches.
- Test logs state observed reset behavior without extrapolating beyond evidence.

### Approval gate

Any root-manager, SUSFS or `sprd_wdf` change requires its own explicit approval and device-test plan; it must not ride along with the initial port.

---

## Phase 8 — Risks, open questions, non-goals, effort and ordering

### Risk register

| Risk | Impact | Mitigation | Phase |
| --- | --- | --- | --- |
| No HULK DTS/DTBO in 6.18; stock overlay has 5 variants | Wrong hardware mapping, no display/touch/charger | Reconstruct from stock DTBO + Realme 5.15 source (located 2027-01-01: branch `realme/ums9230_v_15.0`, tip `b5a613ab9f46756d5e475fbdb0a01e4f29018f3e`); diff-test variants; resolve SKU explicitly | 2 |
| `dtbo_idx=0` vs HULK indices 15–19; `0x00410000` collision with 4H10 | Bootloader may pick wrong overlay | Runtime LK evidence (2027-01-01): `dtsi 23711` selected, `dtbo_idx` replaced to `22`, stock entry 17 has `dtsi 23711`; stock `dtbo` preserved for weekend prototype; full-port selection contract/table layout still to verify, test only after approval | 2 |
| EROFS bootloop history | Device may bootloop when mounting `vendor_dlkm` | Static filesystem validation; consider ext4 fallback; rollback ready | 3–5 |
| OEM AVB key unavailable; unlock/verity state unknown | Modified images may fail verification or alter trust state | Record unlock/verity state; no silent vbmeta changes; define rollback | 5–6 |
| Fastbootd/recovery entry after failed boot not verified by key combo | Harder recovery from a bad flash | Resolve entry path on stock before flashing; do not flash if uncertain | 5–6 |
| Stock 5.15 modules incompatible with 6.18 | Module load failures | Rebuild all vendor modules; manifest checks; no 5.15 `.ko` | 3–5 |
| HULK camera/audio/modem/NFC integration gaps | Missing features or crash loops | Subsystem inventory in Phase 2; treat missing features as explicit limitations | 2–6 |
| `sprd_wdf` timer pattern / watchdog resets | Random reboots or soak failure | Track separately; do not claim fixed; stop on any reset | 6–7 |
| CI build resource/time (full LTO, large kernel tree) | Build failures/timeouts | Pin runner/LTO/swap per upstream reference; CI-only; cache safely | 4 |
| Large upstream tree / binary accumulation | Repo bloat or license issues | No binaries/blobs in git; pins by commit/hash; size check | all |
| SUSFS reintroducing instability | Regression | Out of scope until reset root cause addressed; separate approval | 7 |

### Open questions

- [~] Which HULK DTBO index (15–19) and panel/touch/charger/NFC/camera SKU matches the RMX3834 unit under test? **Partial update (2027-01-01):** runtime panel `lcd_name=lcd_icnl9916c_inx_mipi_hd`; runtime selection `dtsi_name=23711`; stock entry 17 has `dtsi 23711`. Remaining SKU details (touch IC, charger variant, sensor addresses, NFC, cameras) are open; live slot/selection re-check is in [`WEEKEND-PLAN.md`](WEEKEND-PLAN.md) preflight.
- [~] What exactly does `androidboot.dtbo_idx=0` select on this bootloader, and how does it interact with the 5 HULK entries and the 4H10 ID collision? **Partial update (2027-01-01):** LK runtime evidence shows it replaces `androidboot.dtbo_idx` to `22` with `target_dtsino:23711`; prebuilt stock `dtbo` entry 17 has `dtsi 23711`. Stock `dtbo` is preserved for the weekend prototype; exact index-17 vs `dtbo_idx=22` mapping and the 4H10 collision remain to verify for the full port.
- [x] What is the exact Realme 5.15 HULK overlay source? **Resolved 2027-01-01:** official `https://github.com/realme-kernel-opensource/android_kernel_realme_ums9230`, branch `realme/ums9230_v_15.0`, tip `b5a613ab9f46756d5e475fbdb0a01e4f29018f3e`; contains `ums9230-hulk-overlay.dts` variants. File-level license/hash review and delta vs stock DTBO remain open; it is a 5.15 reference, not a 6.18 build input.
- [ ] What are the bootloader unlock, AVB and verity states of the test unit, and what does the bootloader expect for modified images?
- [ ] How is fastbootd/recovery guaranteed reachable after a failed boot if the device does not boot Android?
- [ ] Must 6.18 `vendor_dlkm` be ext4 instead of EROFS to avoid the prior bootloop?
- [ ] Which modules must live in `vendor_boot` vs `vendor_dlkm` for first-stage mount and HULK hardware bring-up? Weekend prototype starts with the 98 release vendor_boot modules source-side and leaves stock `vendor_dlkm` untouched.
- [ ] What is the active NFC controller (SEC vs PN557), camera sensor set, audio codec/PA and modem firmware dependence for the test SKU?
- [ ] Is a `sprd_wdf` fix needed for soak stability, and if so what is the minimal validated backport?
- [ ] When and how should root manager / SUSFS be reconsidered after stable bring-up?

### Non-goals for this port

- No device flashing/testing in this foundation phase.
- No SUSFS integration before the reset issue is resolved; no hidden root add-ons in initial artifacts.
- No reuse of stock 5.15 vendor modules with the 6.18 kernel.
- No changes to X6525/X6528/M5A support or upstream repositories; HULK changes stay in overlay/branches.
- No proprietary blobs, firmware, OEM signing keys or vendor binaries committed to git.
- No public flashable release or AnyKernel3 package before Phase 5 validation, Phase 6 success and explicit sign-off.
- No local full-build requirement; builds are CI-only with pinned inputs.
- No promise that upstream will accept HULK patches.

### Effort and ordering

Relative desk effort (not a calendar promise; depends on source availability, hardware variants and user approvals):

| Phase | Relative effort | Notes |
| --- | --- | --- |
| 1. Foundation | S (done) | Docs/config only |
| 2. HULK DTS/DTBO | XL | Highest uncertainty: 5 variants, missing upstream DTS, bootloader selection contract, panel/touch/camera mapping |
| 3. Modules/firmware | L | Depends on Phase 2 inventory; HULK code exists in companion tree but needs 6.18 build review |
| 4. CI pipeline | M | Adapt pinned upstream build approach; no release publication |
| 5. Static validation | M | Thorough header/size/AVB/module/filesystem checks |
| 6. Device test | XL (risk-gated) | Requires explicit approval; staged fastbootd tests + soak |
| 7. Root/SUSFS/watchdog | M (separate) | Only after stability evidence; no SUSFS in bring-up |
| 8. Registers | S, living | Update at every gate |

**Critical path:** `1 → 2 → 3 → 4 → 5 → [Gate D] → 6 → release decision`.

**Optional weekend path (2027-01-01):** [`WEEKEND-PLAN.md`](WEEKEND-PLAN.md) defines a separate narrow prototype path (W0 → W4, Gate D before any device action) that can gather boot/display evidence without waiting for the full Phase 2–4 work. It does not change this critical path, gates or safety rules, and does not certify missing subsystems.

**Parallel-safe work:** watchdog/`sprd_wdf` research, documentation, provenance checks and CI skeleton drafting (not merged as a fake build) can proceed while Phase 2 source work is underway. Device access remains forbidden until Gate D.
