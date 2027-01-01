# License and provenance notice

## This repository

The original documentation, configuration and scripts in this repository are provided under the **GNU General Public License version 2** (`GPL-2.0`). The full license text is in [`LICENSE`](LICENSE), copied from the pinned Linux kernel's `LICENSES/preferred/GPL-2.0`.

This repository contains **no upstream kernel or module source code**, no device images, no kernel modules, no firmware and no proprietary vendor blobs. Upstream kernel and module sources are not vendored here; they are referenced by pinned repository URL and commit in [`config/upstreams.env`](config/upstreams.env) and [`docs/UPSTREAM.md`](docs/UPSTREAM.md).

## Upstream components

- The Linux kernel is licensed under `GPL-2.0 WITH Linux-syscall-note` (with other licenses applying to specific files). See the pinned kernel repository's `COPYING` and `LICENSES/`.
- The companion modules repository and any Realme/Unisoc BSP code retain their own licenses and notices. Do not redistribute vendor blobs or firmware without checking their terms.
- The reference AnyKernel3 release artifact is **not** included in this repository; only its filename, size and SHA-256 are recorded for provenance.

## Trademarks and affiliation

Realme, Unisoc, Android and other names are trademarks of their respective owners. This project is an independent community effort and is not affiliated with or endorsed by Realme, Unisoc or Google.

## Verification date

Baseline hashes and upstream pins were verified on 2027-01-01 from local read-only checkouts and the public upstream release. See [`docs/UPSTREAM.md`](docs/UPSTREAM.md) for the method.
