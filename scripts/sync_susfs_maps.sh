#!/system/bin/sh
# sync_susfs_maps.sh — register every active module library into sus_map in one command.
#
# Target setup: Redmi 15C (dew) / GKI android15-6.6 — stock kernel + susfs_guard_lkm
# (susfs4ksu-for-lkm v2.4.0) + Zygisk Next / LSPosed / PIF / COPG module libraries.
#
# WHAT IT DOES
#   Scans /data/adb/modules for every .so library that a Zygisk-based module injects
#   into app processes, then registers each one via:
#       ksu_susfs config sus_map add <path>
#   so susfs hides the module's real file from /proc/<pid>/maps, smaps, smaps_rollup,
#   map_files and pagemap (by inode). Existing entries are kept; nothing is duplicated.
#
# WHY (forensic background)
#   open_redirect alone spoofs what openat() returns, but a detector that mmaps the
#   library still sees the ORIGINAL path in /proc/self/maps (a "maps-only module"
#   anomaly that dl_iterate_phdr does not report but strict scanners do). Pairing
#   open_redirect with sus_map on the same file removes that anomaly completely.
#
# WARNING — DO NOT use sus_path on /data/app or /data/data paths!
#   sus_path on installed app directories makes system_server's PackageManager
#   cross-check (stat/openat against its own cache) hit a hidden inode -> INSTANT
#   KERNEL PANIC / reboot when a scanner enumerates installed apps. Use sus_map
#   (inode-based, no VFS deny) for module libraries. This script only uses sus_map.
#
# USAGE (root shell on the device)
#   su
#   sh /path/to/sync_susfs_maps.sh            # register everything found
#   sh /path/to/sync_susfs_maps.sh --dry-run  # show what would be registered
#   sh /path/to/sync_susfs_maps.sh --list     # print the current sus_map table
#
# NOTES
#   - Persistent: rules are stored in /data/adb/ksu/.susfs.json and re-applied at boot
#     by the susfs_guard_lkm loader. No reboot needed; rules apply to new processes.
#   - libtricky_store.so is EXCLUDED by default: TrickyStore runs inside keystore2
#     (uid < 10000), it is not injected into app processes and does not need sus_map.
#   - Safe to re-run at any time; existing entries are skipped.

KSU_SUSFS="${KSU_SUSFS:-/data/adb/ksu/bin/ksu_susfs}"
MODULES_DIR="/data/adb/modules"

# Libraries that must NOT be registered (comma-separated, matched on file name).
# libtricky_store.so runs in keystore2 (uid<10000), not in app processes.
EXCLUDE="libtricky_store.so"

DRY_RUN=0
LIST_ONLY=0
case "$1" in
  --dry-run) DRY_RUN=1 ;;
  --list)    LIST_ONLY=1 ;;
esac

# mksh on-device has 32-bit arithmetic — never do math on sizes here.
die() { echo "[!] $1"; exit 1; }
info() { echo "[*] $1"; }
skip() { echo "[-] skip: $1"; }

[ -n "$(id -u 2>/dev/null)" ] || die "id not available"
[ "$(id -u)" = "0" ] || die "must run as root (su first)"

if [ "$LIST_ONLY" = "1" ]; then
  "$KSU_SUSFS" config sus_map list
  exit $?
fi

[ -x "$KSU_SUSFS" ] || { command -v ksu_susfs >/dev/null 2>&1 || die "ksu_susfs not found at $KSU_SUSFS and not in PATH"; KSU_SUSFS="ksu_susfs"; }
[ -d "$MODULES_DIR" ] || die "$MODULES_DIR not found (is the root installed?)"

# already-registered entries, so re-runs never duplicate
CURRENT="$($KSU_SUSFS config sus_map list 2>/dev/null)"

info "scanning $MODULES_DIR for module libraries..."
ADDED=0
KEPT=0

# module layout: /data/adb/modules/<id>/(zygisk|system/**|)/lib*/**.so — a plain find is
# the most portable across HyperOS builds; disabled/remove/update trees are skipped.
for LIB in $(find "$MODULES_DIR" -type f -name '*.so' 2>/dev/null | sort); do
  case "$LIB" in
    */remove/*|*/disable/*|*/update/*|*/modules_update/*) continue ;;
  esac

  NAME=$(basename "$LIB")
  MATCHED=0
  for EX in $(echo "$EXCLUDE" | tr ',' ' '); do
    [ "$NAME" = "$EX" ] && MATCHED=1
  done
  [ "$MATCHED" = "1" ] && { skip "$LIB (excluded: runs outside app processes)"; continue; }

  # keep the on-device file (zygisk mounts/copies it into app processes at this path)
  case "$CURRENT" in
    *"$LIB"*) KEPT=$((KEPT + 1)); skip "$LIB (already registered)"; continue ;;
  esac

  if [ "$DRY_RUN" = "1" ]; then
    echo "[dry] would add: $LIB"
    ADDED=$((ADDED + 1))
  else
    if "$KSU_SUSFS" config sus_map add "$LIB" >/dev/null 2>&1; then
      echo "[+] added: $LIB"
      ADDED=$((ADDED + 1))
    else
      skip "$LIB (add failed — check ksu_susfs output manually)"
    fi
  fi
done

echo
if [ "$DRY_RUN" = "1" ]; then
  info "dry-run finished: $ADDED file(s) would be registered. Re-run without --dry-run to apply."
else
  info "done: $ADDED added, $KEPT already present."
  info "current sus_map table:"
  "$KSU_SUSFS" config sus_map list
fi
