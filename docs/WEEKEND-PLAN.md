# Weekend prototype plan — HULK GKI 6.18 boot/display probe

**Status:** ready for review — planning only. **No device action has occurred.** No build, CI dispatch, flash, reboot or device command was run to produce this plan, and none is authorized by it.

**Date:** 2027-01-01
**Target:** Realme Note 50 (`RMX3834` / `RE5C9F`, board `ums9230_hulk`, Unisoc T612)
**Companion documents:** [`PLAN.md`](PLAN.md) (full port plan and gates), [`BASELINE.md`](BASELINE.md) (stock facts), [`UPSTREAM.md`](UPSTREAM.md) (pins)

This is a narrow, weekend-sized probe path. It does **not** replace the full port in [`PLAN.md`](PLAN.md) and does not relax any safety rule. The first device action still requires explicit **Gate D** approval of exact artifact hashes, slot, backups and rollback path. First device path is **fastbootd only**; `fastboot boot` is not used.

## 1. Goal and success criteria

### Goal

Assemble a minimal two-image prototype that pairs the pinned 6.18 kernel `Image` and its 6.18 vendor_boot modules with the **stock HULK DTB** and the **stock vendor_boot init/fstab/firmware shell**, while leaving stock `dtbo`, `init_boot`, `super`/`vendor_dlkm` and bootloader selection untouched. The purpose is a first boot/display evidence probe, not a usable phone.

### Success criteria

All of the following must be evidenced from the approved probe:

- [ ] W2 static validation passes for the exact candidate `boot` and `vendor_boot` images, and Gate D explicitly approves their SHA-256s.
- [ ] The 6.18 kernel boots on the HULK device (kernel version/vermagic evidence: `6.18.70-Helix-Tweaked-v1.0`).
- [ ] The device reaches Android userspace/init far enough to collect boot/init/kernel logs.
- [ ] LK still selects the HULK target: `dtsi_name=23711`, `target_dtsino:23711`, and runtime `androidboot.dtbo_idx` becomes `22`; the stock HULK DTB/hardware identity is still in use.
- [ ] Display evidence: panel probe reports `lcd_name=lcd_icnl9916c_inx_mipi_hd` and backlight probe has evidence (driver probe logs and/or visible screen output).
- [ ] Basic storage, USB and serial/console evidence is usable (enumeration/log collection, not full storage feature certification).
- [ ] Rollback, if triggered, succeeds with stock images and verified hashes; otherwise the probe is paused and reported for review.

**Explicitly not success criteria / not certified:** daily-driver usability, charging, WCN, audio, camera, fingerprint, touch, NFC, ToF, flash, long soak stability, root/SUSFS, or a public flashable release. Those are not tested or certified by this weekend probe.

## 2. Scope decisions and exclusions

| Area | Weekend decision | Reason / note |
| --- | --- | --- |
| `dtbo` | **Keep stock, untouched.** Do not build, flash or modify `dtbo`. | Runtime LK evidence selects `dtsi 23711` / `dtbo_idx=22`; stock prebuilt `dtbo` entry index 17 has `dtsi 23711`. Preserve the working board selection for the prototype. |
| `init_boot` | **Keep stock, untouched.** | Not needed for the minimal boot probe. |
| `super` / `vendor_dlkm` | **Keep stock, untouched** for the first probe. No `vendor_dlkm` image, no filesystem change. | Avoids EROFS/AVB/super changes. Stock 5.15 vendor_dlkm modules will fail in the background against 6.18; expected and out of scope this weekend. |
| Root / SUSFS | **No root or SUSFS changes.** `CONFIG_KSU_SUSFS` stays off; no external SUSFS loader. | Keeps reset/SUSFS boundary separate; `sprd_wdf` remains unresolved and is not claimed fixed. |
| Modules | **No stock 5.15 `.ko` files on 6.18.** Remove every 5.15 `.ko` from the candidate `vendor_boot` ramdisk. Use only the pinned 6.18 release's vendor_boot modules (start with 98). | KMI/vermagic/`MODVERSIONS` mismatch. Stock `vendor_dlkm` stays on the device but is untouched and unsupported this weekend. |
| Kernel build | **No kernel rebuild needed for first probe.** Use the release `Image` (41,091,584 B) and its modules. | Pinned release already has the matching 6.18.70 vermagic; source pins are recorded for provenance/W5. |
| Release packaging | **No release, no AnyKernel3, no auto-flash.** Do not flash the release zip; extract `Image` and vendor_boot modules only. | Release AK3 targets X6525/X6528/M5A, not HULK, and flashes partitions not in scope. |
| CI | W1 designs a dispatch-only packaging workflow **to be added during execution, not in this planning change**. No workflow, script or binary is added to the repo now. | Keeps the planning repo static and safe. |
| Packaging inputs | Stock `boot`/`vendor_boot` are proprietary and are **never committed**. | Handled at runtime in CI via an input mechanism; see W1 and open decision D1. |
| Device path | **fastbootd only; no `fastboot boot`; slot-aware; only `boot` + `vendor_boot` flashed after Gate D.** | Every iteration is a flash; minimize iterations and stop on any uncertainty. |
| Module gaps | Separate follow-up plan (W5, next weekend), not this one. | Charger, fingerprint, touch variants, NFC, LCD bias, flash, ToF and vendor_dlkm delivery need dedicated work. |

## 3. Verified inputs and pins

All values below are verified from the pinned upstream/release metadata, stock baseline or local runtime logs. Nothing in this table was produced by a new device action.

| Input / fact | Verified value | Use / caveat |
| --- | --- | --- |
| 6.18 kernel pin | `Seuj09/android_kernel_ums9230_5.15` branch `x6525-6.18`, commit `6a604fb0035d4de72df95310db9d02e57efc6160` (Linux `6.18.70`) | Source provenance for the release `Image`/modules; no rebuild needed first probe. |
| Companion modules pin | `Seuj09/android_kernel_modules_and_devicetree_realme_ums9230` branch `x6525-6.18`, commit `79e2cc9ac7844d715981d95b98e760f3ae1ba1eb` | HULK source/reference for W5; not a 6.18 build input this weekend. |
| Release artifact | `v1.0-6.18` / `Helix-Tweaked-UMS9230-6.18-v1.0-AK3.zip`, 32,838,252 B, SHA-256 `069500eb3fd92a47fc29350d9eec30965456ec334968d9e4b4627d6ef8158358` | **Do not flash the zip.** Extract `Image` and modules only; verify hash first. |
| Release `Image` | 41,091,584 B | Goes into candidate `boot` with stock v4 header/empty ramdisk. |
| Release modules | 232 `.ko`, vermagic `6.18.70-Helix-Tweaked-v1.0` (aarch64, `MODVERSIONS`): 98 in `vendor_boot`, 134 in `vendor_dlkm` | Use the 98 `vendor_boot` modules as the starting set. Do **not** use the 134 `vendor_dlkm` modules this weekend. |
| Stock `boot` | 64 MiB partition; Android boot image v4; raw ARM64 kernel with empty ramdisk; stock kernel 49,789,440 B | Candidate must fit 64 MiB and preserve stock header fields. |
| Stock `vendor_boot` | 100 MiB partition; v4 single `PLATFORM` fragment (~36 MB), no recovery fragment; `vendor_ramdisk00.lz4` 36,105,869 B, SHA-256 `2f87cd4f82742386470f790d9f2b9a4d74c2b7221ad421d5286be9e9af58053c` | Provides the stock init/fstab/firmware shell to reuse; candidate must fit 100 MiB. |
| Stock HULK DTB | `prebuilt/dtb/ums9230_hulk.dtb`, 134,558 B, SHA-256 `44903d3728064d3953a8c41e1ad93202b28ad61896a5270b5fb1bbf6a28268bb` (single Unisoc table entry, 134,494-byte FDT) | Insert unchanged into candidate `vendor_boot`. |
| Stock `dtbo` | `prebuilt/dtbo.img`, 2,397,623 B, SHA-256 `890089e188e141477e9e2b077b70c8428ef9ee97b6447d2722f477c5f10ff0cb`; 8 MiB partition; HULK entries at table indices 15–19 | Preserved untouched; no candidate dtbo is produced or flashed. |
| Stock baseline other facts | `init_boot` 8 MiB; `super` 8,000 MiB; stock `dtbo` AVB digest `ae5b7e13d090540a576b9189b7bb32f5246aa0ad7d5ac9fa69a27305457cda13`; AVB top-level key SHA-1 `30f6c776274159f5725419b959f8ff18897e1135` | Full hashes/partition table in [`BASELINE.md`](BASELINE.md). |
| Runtime LK selection evidence | `dtsi_name=23711`; `target_dtsino:23711`; LK replaces `androidboot.dtbo_idx` to `22`. Prebuilt stock `dtbo` entry index 17 has `dtsi 23711`. | Verified in local runtime logs. Exact relationship between entry index 17 and runtime `dtbo_idx=22` still to recheck live; verify on candidate. |
| Panel evidence | Runtime `lcd_name=lcd_icnl9916c_inx_mipi_hd` (one of the 16 stock `lcds` candidates) | Active panel identity verified; probe/backlight behavior still to be validated on candidate. |
| Active slot | Slot **B** observed in local runtime logs | **To verify in preflight** before approving/flashing; never assume. |
| Official Realme HULK source | `https://github.com/realme-kernel-opensource/android_kernel_realme_ums9230`, branch `realme/ums9230_v_15.0`, tip `b5a613ab9f46756d5e475fbdb0a01e4f29018f3e`; contains `ums9230-hulk-overlay.dts` variants | 5.15 reference only, **not** a 6.18 build input. |
| Seuj09 HULK 5.15.178 clean release | `https://github.com/Seuj09/android_kernel_ums9230_5.15/releases/tag/hulk-5.15.178-clean` | `hulk` 5.15.178 reference artifacts only, **not** 6.18 and not a weekend input. |

## 4. Work breakdown and timeboxes

| Work item | Timebox | Output | Gate / exit |
| --- | --- | --- | --- |
| W0 Preflight / evidence freeze | 1.5 h (Friday) | Frozen input hashes, backup/restore inventory, recorded slot expectation | Desk-only evidence ready; no device changes |
| W1 CI-only packaging pipeline design | 3.0 h (Friday–Saturday) | Dispatch-only workflow design/draft (added during execution), candidate `boot` + `vendor_boot` build | Artifacts + manifest + SHA-256s produced in CI |
| W2 Static validation | 2.5 h (Saturday) | Validation checklist/script and report on exact candidates | All checks pass or stop |
| W3 Gate D approval + rollback readiness | 1.0 h (Saturday) + user review | Gate D packet, rollback plan, explicit user approval | **Gate D: explicit approval before any device action** |
| W4 Approved first probe | 2.0 h (Sunday) | One fastbootd flash of `boot` + `vendor_boot`, logs, evidence, pause/report or rollback | Post-probe pause and report; no retry without review |
| W5 Triage / gap closure backlog | Next weekend | Separate backlog plan | **Not this weekend** |

### W0 — Preflight / evidence freeze and gate setup (1.5 h, Friday)

- Freeze and record the exact release hash, `Image` size, module count/vermagic and stock baseline hashes from [`BASELINE.md`](BASELINE.md) and [`UPSTREAM.md`](UPSTREAM.md).
- Confirm stock restore images exist off-device with recorded SHA-256s, including at least active-slot stock `boot` and `vendor_boot`, and the full backup list required by [`PLAN.md`](PLAN.md) Phase 6. Verify the rollback procedure is written and restores the untouched partitions.
- Record the observed active slot (B in local runtime logs) and treat it as **unconfirmed** until live preflight. Record runtime LK evidence (`dtsi_name=23711`, `target_dtsino:23711`, `dtbo_idx` replaced to `22`) and panel evidence (`lcd_name=lcd_icnl9916c_inx_mipi_hd`) as the expected values for the probe checks.
- Check disk headroom (workspace is tight, ~2.9 GB free); plan to keep stock inputs/build artifacts out of the repo and clean temporary files. No binaries or stock images enter git.
- **No device changes and no device commands are run in W0.** Any live read-only device check (active slot, unlock/verity state, backup readback, fastbootd access) requires explicit user approval for that exact step; by default it is performed only in the Gate D-approved probe session. No flash/reboot before Gate D under any circumstances.
- Exit: evidence-freeze checklist complete; open questions listed for Gate D.

### W1 — CI-only packaging pipeline design (3.0 h, Friday–Saturday)

Deliver a **dispatch-only** GitHub Actions workflow (to be added during execution, **not now**; no workflows/scripts/binaries in this planning change) that:

- Triggers only on `workflow_dispatch` (no push/tag/release trigger). Pins the kernel/module commits, release tag and release SHA-256 from [`config/upstreams.env`](../config/upstreams.env); verifies the release zip hash before extracting. Uploads workflow artifacts with manifest and SHA-256 sums only; no GitHub Release, no AnyKernel3, no auto-flash.
- **Stock-image input problem (must be explicit):** stock `boot` and `vendor_boot` are proprietary and are not in this repository. Concrete handling option: `workflow_dispatch` inputs give HTTPS URLs + exact SHA-256s for the stock `boot` and `vendor_boot` images; the workflow fetches them at runtime into a temporary directory using an authentication token from a repository/environment secret (or a self-hosted runner with pre-staged files outside the checkout), verifies hashes, uses them only in the job workspace, never commits or uploads them back to the repo. Derived artifacts containing stock vendor content must stay private/restricted and short-retention. **Chosen mechanism is a small execution decision (D1).**
- **Assemble candidate `boot`:** use the stock v4 boot header and empty ramdisk as the template; insert the pinned 6.18 `Image` (41,091,584 B), preserve stock header fields, and fail if the result exceeds the 64 MiB `boot` partition. No ramdisk modules; no dtbo/vendor_dlkm content.
- **Assemble candidate `vendor_boot`:** Android boot v4, single `PLATFORM` fragment only (no recovery fragment), preserving stock cmdline/bootconfig. Include the stock HULK DTB (134,558 B, SHA-256 `44903d37…`) and reuse the stock vendor_boot ramdisk's init/fstab/firmware shell. Replace **all** `/lib/modules` 5.15 `.ko` files with the release's 6.18 vendor_boot modules (start with all 98) and regenerate `modules.dep`, `modules.load`, `modules.alias` and `modules.softdep`. Preserve the stock fstab `avb=` lines; remove every 5.15 `.ko`; include no `dtbo` and no `vendor_dlkm` content; fail if the result exceeds the 100 MiB `vendor_boot` partition.
- Produce an artifact manifest (source commits, release hash, stock input hashes, Image hash/size, DTB hash, module list/count, load metadata hashes) plus `SHA256SUMS`. No release page, no flash step, no OEM signing claim.
- Exit: candidate `boot` + `vendor_boot` and manifest produced in CI (or a reproducible dry-run design if CI execution is deferred until Gate D).

### W2 — Static validation script / checklist (2.5 h, Saturday)

Static only, no device. Script lives in the execution workflow/CI, not in this planning repo.

- [ ] `boot`: Android boot v4 header fields match the stock template except the replaced kernel payload/size; kernel equals release `Image` (41,091,584 B); ramdisk is empty; total ≤ 64 MiB.
- [ ] `vendor_boot`: v4 header valid; single `PLATFORM` fragment; no recovery fragment; total ≤ 100 MiB; stock cmdline/bootconfig preserved.
- [ ] DTB: stock HULK DTB present exactly once, 134,558 B, SHA-256 `44903d3728064d3953a8c41e1ad93202b28ad61896a5270b5fb1bbf6a28268bb`.
- [ ] Ramdisk shell: stock init/fstab/firmware shell from stock `vendor_boot` retained; stock fstab `avb=` lines retained verbatim; no fstab/super/vbmeta edits.
- [ ] Modules: every `.ko` in candidate is from the pinned release with vermagic `6.18.70-Helix-Tweaked-v1.0`; **zero** 5.15 `.ko`/vermagic entries; all module dependencies resolved within the candidate module set; `modules.dep`, `modules.load`, `modules.alias`, `modules.softdep` regenerated and consistent with the 98-module starting set.
- [ ] No `dtbo` and no `vendor_dlkm` payload in the candidate artifact set; no `init_boot` build; no partition other than `boot` + `vendor_boot` targeted.
- [ ] Negative checks: candidate builder rejects AnyKernel3/release zip as a flash payload and the release AK3 device list rejects HULK; a stock 5.15 `.ko` fails the vermagic gate; any leftover 5.15 module fails validation; release `dtbo`/`vendor_dlkm` are not accepted as inputs.
- [ ] Manifest/SHA-256 sums match the exact candidate artifacts; secret/token scan clean; total repo content stays well under 1 MiB and no binaries are committed.
- [ ] Record validation report and unresolved risks for Gate D (AVB/verity unchanged, stock vendor_dlkm 5.15 module background failures expected, rollback/key-combo risk).

### W3 — Gate D approval + rollback readiness (1.0 h, Saturday + user review)

Prepare the Gate D packet and obtain **explicit user approval** before any flash, reboot or device command:

- Exact SHA-256s of candidate `boot` and `vendor_boot`, and the exact active slot (expected B from logs; live-check and stop if it differs).
- Backup hashes and off-device storage location; stock restore images and hashes ready for active-slot `boot` and `vendor_boot` (plus the full Phase 6 backup set).
- Fastbootd-only path: no `fastboot boot`; flash only `boot` and `vendor_boot` on the active slot; do not touch `dtbo`, `init_boot`, `super`/`vendor_dlkm` or `vbmeta`.
- Resolve the hardware key-combo / recovery access risk **before the first flash**: only DOWNLOAD_MODE was previously observed; `adb reboot recovery` works only while Android boots; no verified hardware key combo for recovery/fastbootd is established. Do not flash if rollback access after a failed boot is uncertain.
- Record unlock/AVB/verity state and confirm no unlock/lock/vbmeta/verity changes are part of the probe. Candidate images are not signed with the unavailable OEM AVB key.
- Battery sufficiently charged (charging is unsupported by this prototype; do not rely on it), stable USB, host fastboot supports fastbootd/logical partitions.
- **Stop if rollback is uncertain, hashes differ, slot differs, or approval is not explicit.**

### W4 — Approved first probe (2.0 h, Sunday, only after Gate D)

- Confirm Gate D approval matches the exact artifact SHA-256s and active slot; confirm live active slot and backup/rollback readiness. If anything differs, stop.
- Via **fastbootd only**, flash **only** candidate `boot` and `vendor_boot` to the approved active slot. Do not use `fastboot boot`. Do not flash/touch `dtbo`, `init_boot`, `super`/`vendor_dlkm` or `vbmeta`.
- Reboot the approved slot and capture LK/boot/init/kernel logs. Check:
  - LK selection: `dtsi_name=23711`, `target_dtsino:23711`, runtime `androidboot.dtbo_idx=22`, HULK DTB identity;
  - kernel version `6.18.70` / vermagic evidence;
  - panel/backlight probe: `lcd_name=lcd_icnl9916c_inx_mipi_hd` and backlight probe evidence;
  - 6.18 modules loading from the candidate ramdisk; no unexpected 5.15 module claims (stock vendor_dlkm 5.15 background failures are expected noise, but a filesystem error or panic is a stop);
  - basic storage, USB and serial/console/log collection usable.
- **Stop conditions — immediate rollback to stock `boot` + `vendor_boot` via fastbootd, then report and do not retry without review:**
  - device does not enumerate / fastbootd becomes unreachable or state is uncertain;
  - no boot or no boot logs;
  - black screen / no display after the expected boot window;
  - filesystem/EROFS/mount error, partition corruption or data-loss sign;
  - kernel panic, modem/IMEI abnormality, or unexpected watchdog/reset;
  - thermal/battery anomaly or hardware heat/smell;
  - LK no longer reports `dtsi 23711` / `dtbo_idx=22` or selected hardware differs;
  - any uncertainty about device state or rollback.
- **Pause and report after the probe.** No second iteration, feature test or retry without explicit review and a new approval. If rollback is needed and fastbootd is unreachable, stop and report rather than guessing.

### W5 — Triage / gap closure backlog (next weekend, not this one)

These are explicitly **not** weekend prototype scope. They belong to follow-up phases (see [`PLAN.md`](PLAN.md) Phases 2–3 and 7) and should be planned separately once the probe evidence is reviewed:

| Gap | Verified current state | Follow-up action |
| --- | --- | --- |
| OPLUS charger integration | Release omits HULK OPLUS charger drivers (`sprd,charger-manager` / `oplus,common-charge` / `oplus,sgm41512`); `CONFIG_OPLUS_CHG` is not wired. Sources exist under companion `vendor/oplus/kernel/charger`. | Wire `CONFIG_OPLUS_CHG` and MTK6789S include/config work; build/load matching 6.18 charger modules. **Charging is unsupported and unsafe to assume this weekend.** |
| Fingerprint | JIOV fingerprint (`jiiov,fingerprint`) source exists in companion `bsp/modules/kernel5.15/input/fingerprint/jiiov`, but is missing from the 6.18 release. | Build/enable JIOV for 6.18; verify DTBO binding and GPIOs. |
| Touch variants | Actual touch IC per SKU unconfirmed (Himax/Chipone/Jadard vs Omnivision/Focaltech); some extra touch variants are missing from the release; HULK touch code exists in companion sources. | Identify the panel/touch SKU pairing (`lcd_icnl9916c_inx_mipi_hd` known) and build the matching touch driver/firmware. |
| LCD bias | LCD bias support is missing from the 6.18 release. | Locate/adapt HULK LCD bias source; validate with panel probe. |
| NFC | SEC NFC is missing from the 6.18 release; stock DTBO has both `sec-nfc@27` and `nxp,pn557@28`; active controller (SEC vs PN557) is open. | Determine populated controller and enable corresponding 6.18 driver. |
| Flash / ToF | SGM3785 flash and VL53L0 ToF are missing from the 6.18 release; companion sources exist (`camera/flash/sgm3785`, `input/misc/vl53L0`). | Build/enable both against 6.18 and validate DTBO nodes. |
| `vendor_dlkm` module delivery | Stock `vendor_dlkm` is untouched this weekend; stock 5.15 modules will fail against 6.18. EROFS previously bootlooped on this device. | Choose delivery strategy: EROFS vs ext4 vs all modules in `vendor_boot`, with static validation and rollback before any flash. |
| Root / SUSFS | Out of scope; `CONFIG_KSU_SUSFS` remains unset; `sprd_wdf` timer pattern remains unresolved and is not claimed fixed. | Only after stable non-SUSFS bring-up and separate explicit approval. |
| Reference material | Official Realme HULK 5.15 source and Seuj09 `hulk-5.15.178-clean` release exist. | Use only as 5.15 references, not 6.18 build inputs; record file hashes/diffs in a reviewed update. |

## 5. Weekend timeline

| Block | Time | Work | Gate / pause |
| --- | --- | --- | --- |
| Friday evening | 19:00–20:30 (1.5 h) | W0 evidence freeze, backup/rollback inventory, hash checks | Desk-only; no device changes |
| Friday evening | 20:30–22:00 (1.5 h) | W1 start: workflow design, input handling decision, boot/vendor_boot assembly logic | Candidate build design ready |
| Saturday morning | 10:00–11:30 (1.5 h) | W1 finish: dispatch-only packaging workflow draft/execution; produce candidate artifacts + manifest | Candidate SHA-256s frozen |
| Saturday midday | 11:30–14:00 (2.5 h) | W2 static validation against exact candidates | All W2 checks pass or stop |
| Saturday afternoon | 14:00–15:00 (1.0 h) | W3 Gate D packet, rollback readiness, key-combo/recovery risk resolution | **Gate D: wait for explicit user approval** |
| Saturday afternoon onward | After 15:00 | User reviews hashes, slot, backups, rollback plan | No device action until explicit approval; if not approved, weekend ends at W3 |
| Sunday morning | 10:00–11:00 (1.0 h) | Gate D approval confirmation + approved live preflight (slot/rollback check) | Stop on any mismatch |
| Sunday late morning | 11:00–12:30 (1.5 h) | W4 approved first probe (fastbootd `boot` + `vendor_boot` only), log capture, evidence checks | Stop conditions apply immediately |
| Sunday midday | 12:30–13:00 (0.5 h) | Report results and pause; rollback if required | Post-probe pause; no retry without review |

If Gate D is not explicitly given, **W4 does not run**. Only the documented artifact hashes are approved; any rebuild or hash change requires a new Gate D review.

## 6. Risk register

| Risk | Impact | Mitigation |
| --- | --- | --- |
| Fastbootd / rollback unknown after failed boot (no verified key combo) | Could leave device unable to restore stock | Resolve key-combo/recovery access on stock before first flash; write and verify rollback path; keep stock restore images + hashes off-device; stop if uncertain. |
| Stock `vendor_dlkm` 5.15 modules will fail against 6.18 in the background | Module load errors/noise; possible instability | Expected and out of scope: leave `vendor_dlkm`/`super` untouched; distinguish expected module errors from filesystem error/panic; stop on FS error/panic; W5 delivery strategy. |
| Charging unsupported (OPLUS charger omitted / `CONFIG_OPLUS_CHG` not wired) | Battery may not charge under 6.18; thermal/battery risk | Start sufficiently charged; do not rely on charging; monitor battery/thermal; stop on anomaly; not charging-certified. |
| EROFS / AVB unchanged but bootloader trust state uncertain | Candidate unsigned images may fail boot/verification; EROFS history remains risky | Untouched stock `dtbo`/`super`/`vendor_dlkm`/`vbmeta`; record unlock/verity state; no EROFS changes; Gate D accepts residual risk. |
| No `fastboot boot` — every iteration is a flash | Each test risks device state and time | One narrow probe only; freeze hashes; pause/report after probe; no retry without review. |
| Disk pressure (~2.9 GB free locally) | CI artifacts/stock images could exhaust workspace | Keep repo small; do not commit binaries; fetch/assemble in CI temp, clean up; upload only hashed artifacts; keep total repo content well under 1 MiB. |
| Stock images are proprietary and not in repo | CI cannot assemble without inputs; leakage risk | Runtime input via workflow_dispatch URL + SHA-256 with private auth/secret or self-hosted pre-staged path; never commit; restrict artifact access/retention (decision D1). |
| Active slot or LK selection differs from recorded evidence | Flashing/checking wrong slot or wrong DTBO assumption | Active slot B and `dtsi 23711`/`dtbo_idx=22` are recorded evidence, not assumptions; verify live before flash and after boot; stop on mismatch. |
| Wrong/incompatible module set or leftover 5.15 `.ko` | Module failure or kernel instability | Use only pinned release 98 vendor_boot modules; W2 zero-5.15/vermagic/dependency checks; negative controls. |
| Stock vendor_boot shell reuse incompatibility | Init/fstab behavior may differ or fail | Static W2 validation of fstab `avb=`/init/module metadata; first probe stops on mount/FS panic or no init logs; W5 plan if needed. |
| `sprd_wdf` watchdog/reset pattern unresolved | Unexpected resets could confuse probe evidence | Not claimed fixed; any reset is a stop condition; soak/stability is not part of weekend scope. |

## 7. Decision and approval checklist

### Gate D — explicit user approval before any device action

- [ ] I approve candidate `boot` SHA-256: `______________________________` (exact CI artifact hash)
- [ ] I approve candidate `vendor_boot` SHA-256: `______________________________` (exact CI artifact hash)
- [ ] I approve the target active slot: expected **B** from runtime logs, confirmed live before flashing; stop if different.
- [ ] I approve the backup set, backup SHA-256s and stock restore images (off-device, verified).
- [ ] I approve **fastbootd-only** flashing of only `boot` + `vendor_boot`; no `fastboot boot`; no changes to `dtbo`, `init_boot`, `super`/`vendor_dlkm` or `vbmeta`.
- [ ] The hardware key-combo/recovery access risk has been resolved, or I explicitly accept the documented rollback-stop rule; stop if rollback is uncertain.
- [ ] I accept the stop conditions: no enumeration, no boot, black screen, filesystem/EROFS error, panic, thermal/battery anomaly, LK selection mismatch, or any uncertainty → immediate rollback + report + no retry without review.
- [ ] I confirm no release, AnyKernel3 or root/SUSFS changes are part of this probe.
- [ ] I understand this probe is **not** a daily driver and does **not** certify charging, WCN, audio, camera, fingerprint or touch.

### Open execution decisions

- [ ] **D1 — Stock-image CI input mechanism:** choose between `workflow_dispatch` URLs + SHA-256 with private auth secret, private artifact storage, or self-hosted pre-staged stock images outside the checkout. Must never commit or publicly upload stock/proprietary images; decide artifact retention/access.
- [ ] **D2 — Exact module subset / load order:** start with all 98 release vendor_boot modules or a smaller subset; confirm load order and regenerated `modules.dep`/`load`/`alias`/`softdep` before freezing artifact hashes.
- [ ] **D3 — Whether to attempt a boot probe at all:** Gate D can be declined; the plan and CI artifacts can be kept as desk-only evidence, with no device action. If approved, the single W4 probe is the only device action planned this weekend.
- [ ] **D4 — Live read-only preflight coverage:** confirm whether Gate D approval includes the read-only live checks (slot, unlock/verity state, backup readback, fastbootd entry) required before flashing; no device command runs without explicit approval.

**No device action has occurred.** Nothing in this plan authorizes flashing, rebooting or commanding the phone until Gate D is explicitly approved.
