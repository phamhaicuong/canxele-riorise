# C:\Users\xin chao\.gemini\antigravity\scratch\canxele_riorise\tools\pack_ipa.py
# Python 3 / pack_ipa.py / Windows / target: RioRise_A_life_simulation_game_v2.12.3_Decrypted.ipa
# Embeds canxele_loader.dylib into Payload/RioRise.app/Frameworks/, appends LC_LOAD_DYLIB
# (@rpath/canxele_loader.dylib) with Mach-O headroom validation, and strips SC_Info + _CodeSignature.

from __future__ import annotations

import argparse
import os
import struct
import sys
import zipfile
from pathlib import Path

# ============================================================================
# Configuration block
# ============================================================================
DEFAULT_IPA = Path(r"C:\Users\xin chao\Downloads\RioRise_A_life_simulation_game_v2.12.3_Decrypted.ipa")
DEFAULT_DYLIB = Path(__file__).resolve().parent.parent / "dist" / "canxele_loader.dylib"
DEFAULT_OUT = Path(r"C:\Users\xin chao\Desktop\RioRise_canxele.ipa")

APP_EXE_REL = "Payload/RioRise.app/RioRise"
DYLIB_INSTALL_NAME = "@rpath/canxele_loader.dylib"
DYLIB_DEST_REL = "Payload/RioRise.app/Frameworks/canxele_loader.dylib"

MH_MAGIC_64 = 0xFEEDFACF
CPU_TYPE_ARM64 = 0x0100000C
LC_SEGMENT_64 = 0x19
LC_LOAD_DYLIB = 0x0C
LC_CODE_SIGNATURE = 0x1D


def verify_arm64_macho(data: bytes, label: str) -> None:
    if len(data) < 32:
        raise ValueError(f"{label}: file too small ({len(data)} bytes)")
    magic, cputype = struct.unpack_from("<II", data, 0)
    if magic != MH_MAGIC_64:
        raise ValueError(f"{label}: expected thin 64-bit Mach-O (0xfeedfacf), got {hex(magic)}")
    if cputype != CPU_TYPE_ARM64:
        raise ValueError(f"{label}: expected arm64 (0x100000c), got {hex(cputype)}")


def build_lc_load_dylib(install_name: str) -> bytes:
    name_bytes = install_name.encode("utf-8") + b"\x00"
    header_size = 24  # cmd, cmdsize, name_offset, timestamp, current_version, compat_version
    raw_size = header_size + len(name_bytes)
    padded_size = (raw_size + 7) & ~7  # 8-byte alignment for 64-bit Mach-O
    pad = b"\x00" * (padded_size - raw_size)
    # timestamp=2, current_version=0x00010000 (1.0.0), compat_version=0x00010000 (1.0.0)
    return struct.pack("<IIIIII", LC_LOAD_DYLIB, padded_size, header_size, 2, 0x00010000, 0x00010000) + name_bytes + pad


def patch_macho_add_dylib(exe_bytes: bytes, install_name: str) -> bytes:
    verify_arm64_macho(exe_bytes, "RioRise")
    buf = bytearray(exe_bytes)
    ncmds, sizeofcmds = struct.unpack_from("<II", buf, 16)

    offset = 32
    min_sect_off = 1 << 60
    already_present = False

    for _ in range(ncmds):
        if offset + 8 > len(buf):
            raise ValueError("Corrupted Mach-O: load command exceeds file bounds")
        cmd, cmdsize = struct.unpack_from("<II", buf, offset)
        if cmdsize < 8 or offset + cmdsize > len(buf):
            raise ValueError(f"Corrupted Mach-O: invalid cmdsize {cmdsize} at {offset}")
        if cmd == LC_LOAD_DYLIB:
            str_off = struct.unpack_from("<I", buf, offset + 8)[0]
            existing = bytes(buf[offset + str_off : offset + cmdsize]).split(b"\x00", 1)[0].decode("utf-8", "ignore")
            if existing == install_name:
                already_present = True
        elif cmd == LC_SEGMENT_64:
            nsects = struct.unpack_from("<I", buf, offset + 64)[0]
            so = offset + 72
            for _s in range(nsects):
                sect_fileoff = struct.unpack_from("<I", buf, so + 48)[0]
                if 0 < sect_fileoff < min_sect_off:
                    min_sect_off = sect_fileoff
                so += 80
        offset += cmdsize

    if already_present:
        print(f"[=] {install_name} already present in Mach-O load commands.")
        return bytes(buf)

    lc_bytes = build_lc_load_dylib(install_name)
    end_of_cmds = 32 + sizeofcmds
    headroom = min_sect_off - end_of_cmds
    if headroom < len(lc_bytes):
        raise RuntimeError(f"Insufficient Mach-O header headroom: need {len(lc_bytes)}B, have {headroom}B")

    # Verify the padding region is zeroed before writing
    if any(b != 0 for b in buf[end_of_cmds : end_of_cmds + len(lc_bytes)]):
        raise RuntimeError("Mach-O padding region after load commands is not zeroed; aborting to avoid corruption.")

    buf[end_of_cmds : end_of_cmds + len(lc_bytes)] = lc_bytes
    struct.pack_into("<II", buf, 16, ncmds + 1, sizeofcmds + len(lc_bytes))
    print(f"[+] Appended LC_LOAD_DYLIB '{install_name}' ({len(lc_bytes)}B, remaining headroom={headroom - len(lc_bytes)}B)")
    return bytes(buf)


def should_strip(zip_member: str) -> bool:
    parts = zip_member.split("/")
    return "SC_Info" in parts or "_CodeSignature" in parts


def pack_ipa(ipa_path: Path, dylib_path: Path, out_path: Path, dry_run: bool = False) -> None:
    if not ipa_path.is_file():
        raise FileNotFoundError(f"IPA not found: {ipa_path}")

    dylib_bytes = None
    if not dry_run:
        if not dylib_path.is_file():
            raise FileNotFoundError(f"Dylib not found: {dylib_path}")
        dylib_bytes = dylib_path.read_bytes()
        verify_arm64_macho(dylib_bytes, dylib_path.name)

    with zipfile.ZipFile(ipa_path, "r") as zin:
        if APP_EXE_REL not in zin.namelist():
            raise FileNotFoundError(f"Main executable {APP_EXE_REL} not found inside IPA")

        orig_exe = zin.read(APP_EXE_REL)
        patched_exe = patch_macho_add_dylib(orig_exe, DYLIB_INSTALL_NAME)

        stripped_count = sum(1 for n in zin.namelist() if should_strip(n))
        print(f"[+] Verified Mach-O patch OK. Entries to strip (SC_Info/_CodeSignature): {stripped_count}")

        if dry_run:
            print("[=] Dry-run complete. No output IPA written.")
            return

        out_path.parent.mkdir(parents=True, exist_ok=True)
        with zipfile.ZipFile(out_path, "w", compression=zipfile.ZIP_DEFLATED, compresslevel=6) as zout:
            for item in zin.infolist():
                if should_strip(item.filename):
                    continue
                if item.filename == APP_EXE_REL:
                    zout.writestr(item, patched_exe)
                elif item.filename == DYLIB_DEST_REL:
                    continue
                else:
                    zout.writestr(item, zin.read(item.filename))

            # Add canxele_loader.dylib with executable permissions (0755)
            dinfo = zipfile.ZipInfo(DYLIB_DEST_REL)
            dinfo.compress_type = zipfile.ZIP_DEFLATED
            dinfo.external_attr = (0o100755 & 0xFFFF) << 16
            zout.writestr(dinfo, dylib_bytes)

    print(f"[+] Wrote ready-to-sign IPA: {out_path} ({out_path.stat().st_size:,} bytes)")


def main() -> int:
    parser = argparse.ArgumentParser(description="Embed canxele_loader.dylib into RioRise IPA and strip SC_Info.")
    parser.add_argument("--ipa", type=Path, default=DEFAULT_IPA, help="Input decrypted IPA path")
    parser.add_argument("--dylib", type=Path, default=DEFAULT_DYLIB, help="Compiled arm64 canxele_loader.dylib path")
    parser.add_argument("--out", type=Path, default=DEFAULT_OUT, help="Output IPA path")
    parser.add_argument("--dry-run", action="store_true", help="Verify Mach-O headroom & patch without writing IPA")
    args = parser.parse_args()

    try:
        pack_ipa(args.ipa, args.dylib, args.out, dry_run=args.dry_run)
        return 0
    except Exception as exc:
        print(f"[!] Error: {exc}", file=sys.stderr)
        return 1


if __name__ == "__main__":
    raise SystemExit(main())
