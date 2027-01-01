# Overlay plan (placeholder)

This directory is intentionally a **placeholder** during the foundation phase. It contains no HULK patches yet.

## Purpose

In Phase 2–4, HULK-specific additions will live here as a thin overlay applied on top of the pinned kernel and companion module checkouts inside CI. Upstream sources are not modified in place in this repository.

## Planned layout

| Path | Planned content | Phase |
| --- | --- | --- |
| `overlay/dts/` | HULK overlay/fragments (`ums9230-hulk-overlay.dtso` and supporting dtsi) reconstructed from stock DTBO entries 15–19 and Realme 5.15 source, plus DTBO table layout config | 2 |
| `overlay/config/` | HULK config fragment based on `arch/arm64/configs/sprd_gki_x6525_618.fragment` with minimal, documented deltas; `CONFIG_KSU_SUSFS` stays off | 2–3 |
| `overlay/modules/` | Patches or build definitions needed to build HULK-relevant companion modules against 6.18 | 3 |
| `overlay/packaging/` | Module load lists, vendor_boot/vendor_dlkm assembly inputs, DTBO table metadata | 3–4 |

## Rules

- No binaries, images, firmware, vendor blobs or secrets.
- Every file must be traceable to a pinned source or stock baseline hash.
- Keep HULK changes additive; prefer upstreamable patches over forks.
- No overlay content is added to a build until Phase 2 static compile and review pass.
- Do not add SUSFS or other root-hiding patches here during initial bring-up; see Phase 7 in `docs/PLAN.md`.
