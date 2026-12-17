#!/bin/bash
# AX1800 emulation harness — three modes, same -M x1600 machine.
#
# fidelity  : the dongle's own SPL from mtd0 drives the whole boot, exactly
#             like silicon. For confidence a change won't brick: build or
#             change what you want, drop it into the flash image, boot it
#             here first. The vendor cmdline has "quiet", so the early
#             kernel prints wait until userspace brings up the console.
#
# dev       : skip the SPL. QEMU loads the vendor kernel (or yours) with
#             -kernel, and you own the cmdline. earlyprintk hits stdio at
#             [0.000000]. The flash image is still there so mtd/rootfs
#             work — this is the fast iteration mode.
#
# dev-bare  : -kernel with no flash image. Panics at mount, but you see
#             every printk. Use for probing kernel changes that fail
#             before userspace.

set -euo pipefail

HERE="$(cd "$(dirname "$0")" && pwd)"
QEMU="$HERE/qemu-src/build/qemu-system-mipsel"
# Default 128 MiB image assembled from the dongle's mtd dumps; override with FLASH=.
FLASH="${FLASH:-$HERE/artifacts/flash_ax1800.bin}"
# Default kernels for dev/dev-bare; override with KERNEL_SLOT_A / KERNEL_SLOT_B.
KERNEL_SLOT_A="${KERNEL_SLOT_A:-$HERE/../dongle-fw-dump/mtd1_kernel.bin}"
KERNEL_SLOT_B="${KERNEL_SLOT_B:-$HERE/../dongle-fw-dump/redump-2026-12-07/mtd3.bin}"

MODE="${1:-dev}"
KERNEL="${2:-$KERNEL_SLOT_A}"
EXTRA_APPEND="${EXTRA_APPEND:-}"

APPEND_BASE="console=ttyS2,115200n8 earlyprintk=serial,ttyS2,115200 ignore_loglevel debug mem=64M@0 8250.nr_uarts=4"
APPEND_WITH_FS="$APPEND_BASE init=/linuxrc root=/dev/mtdblock_bbt_ro2 rootfstype=squashfs ro"
APPEND_BARE="$APPEND_BASE init=/bin/sh"

case "$MODE" in
  fidelity)
    [ -f "$FLASH" ] || { echo "no flash image at $FLASH; set FLASH="; exit 2; }
    exec "$QEMU" -M x1600,flash-file="$FLASH",flash-type=gd5f1gq4ub-d8 -m 64M \
      -display none -serial null -serial null -serial stdio ;;
  dev)
    [ -f "$FLASH" ] || { echo "no flash image at $FLASH; set FLASH="; exit 2; }
    exec "$QEMU" -M x1600,flash-file="$FLASH",flash-type=gd5f1gq4ub-d8 -m 64M \
      -display none -serial null -serial null -serial stdio \
      -kernel "$KERNEL" -append "$APPEND_WITH_FS $EXTRA_APPEND" ;;
  dev-bare)
    exec "$QEMU" -M x1600 -m 64M \
      -display none -serial null -serial null -serial stdio \
      -kernel "$KERNEL" -append "$APPEND_BARE $EXTRA_APPEND" ;;
  *)
    echo "usage: $0 {fidelity|dev|dev-bare} [kernel-uImage]"
    echo "  env: FLASH=<path> EXTRA_APPEND=<kv> KERNEL_SLOT_A=<path> KERNEL_SLOT_B=<path>"
    exit 2 ;;
esac
