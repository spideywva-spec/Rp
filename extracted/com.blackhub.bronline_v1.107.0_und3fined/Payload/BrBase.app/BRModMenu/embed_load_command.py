#!/usr/bin/env python3
"""Add an LC_LOAD_DYLIB command to a thin ARM64 Mach-O executable."""

import argparse
import os
import struct
import tempfile

MH_MAGIC_64 = 0xFEEDFACF
CPU_TYPE_ARM64 = 0x0100000C
MH_EXECUTE = 2
LC_LOAD_DYLIB = 0x0C
LC_LOAD_WEAK_DYLIB = 0x80000018
LC_REEXPORT_DYLIB = 0x8000001F
LC_LOAD_UPWARD_DYLIB = 0x80000023
LC_CODE_SIGNATURE = 0x1D
LC_SEGMENT_64 = 0x19
LC_ENCRYPTION_INFO_64 = 0x2C
DYLIB_COMMANDS = {
    LC_LOAD_DYLIB,
    LC_LOAD_WEAK_DYLIB,
    LC_REEXPORT_DYLIB,
    LC_LOAD_UPWARD_DYLIB,
}


def fail(message):
    raise SystemExit(f"ERROR: {message}")


def add_load_command(path, library_path):
    with open(path, "rb") as source:
        image = bytearray(source.read())

    if len(image) < 32:
        fail("input is too small to contain a Mach-O 64-bit header")

    magic, cpu_type, _, file_type, command_count, command_bytes, _, _ = (
        struct.unpack_from("<IiiIIIII", image, 0)
    )
    if magic != MH_MAGIC_64:
        fail("expected a little-endian 64-bit Mach-O executable")
    if cpu_type != CPU_TYPE_ARM64 or file_type != MH_EXECUTE:
        fail("expected an ARM64 app executable")

    commands_end = 32 + command_bytes
    if commands_end > len(image):
        fail("Mach-O load-command table extends past end of executable")

    commands = []
    offset = 32
    min_section_offset = len(image)
    encrypted = False
    for _ in range(command_count):
        if offset + 8 > commands_end:
            fail("truncated Mach-O load command")
        command, size = struct.unpack_from("<II", image, offset)
        if size < 8 or offset + size > commands_end:
            fail("invalid Mach-O load command size")
        commands.append(bytes(image[offset : offset + size]))

        if command in DYLIB_COMMANDS:
            _, _, name_offset, *_ = struct.unpack_from("<IIIIII", image, offset)
            end = image.find(b"\0", offset + name_offset, offset + size)
            if end < 0:
                fail("unterminated dylib install name")
            current_name = image[offset + name_offset : end].decode("utf-8")
            if current_name == library_path:
                print(f"Load command already present: {library_path}")
                return

        elif command == LC_SEGMENT_64:
            if size < 72:
                fail("truncated LC_SEGMENT_64 command")
            section_count = struct.unpack_from("<I", image, offset + 64)[0]
            expected_size = 72 + section_count * 80
            if expected_size > size:
                fail("invalid section table in LC_SEGMENT_64")
            for index in range(section_count):
                section = offset + 72 + index * 80
                section_size = struct.unpack_from("<Q", image, section + 40)[0]
                section_offset = struct.unpack_from("<I", image, section + 48)[0]
                section_flags = struct.unpack_from("<I", image, section + 64)[0]
                section_type = section_flags & 0xFF
                if section_size and section_offset and section_type not in (1, 0x0C, 0x12):
                    min_section_offset = min(min_section_offset, section_offset)

        elif command == LC_ENCRYPTION_INFO_64:
            if size < 24:
                fail("truncated LC_ENCRYPTION_INFO_64 command")
            encrypted |= struct.unpack_from("<I", image, offset + 16)[0] != 0

        offset += size

    if offset != commands_end:
        fail("load-command sizes do not match sizeofcmds")
    if encrypted:
        fail("FairPlay-encrypted executables cannot be modified by this build")

    encoded_path = library_path.encode("utf-8") + b"\0"
    command_size = (24 + len(encoded_path) + 7) & ~7
    new_command = bytearray(command_size)
    struct.pack_into(
        "<IIIIII",
        new_command,
        0,
        LC_LOAD_DYLIB,
        command_size,
        24,
        0,
        0,
        0,
    )
    new_command[24 : 24 + len(encoded_path)] = encoded_path

    insertion_index = next(
        (i for i, command in enumerate(commands)
         if struct.unpack_from("<I", command, 0)[0] == LC_CODE_SIGNATURE),
        len(commands),
    )
    commands.insert(insertion_index, bytes(new_command))
    new_command_bytes = sum(len(command) for command in commands)
    new_end = 32 + new_command_bytes
    if new_end > min_section_offset:
        fail(
            "insufficient Mach-O header padding for the new load command "
            f"(needs end offset {new_end}, first section starts at {min_section_offset})"
        )
    if any(image[commands_end:new_end]):
        fail("Mach-O header padding is not empty; refusing to overwrite data")

    image[32:new_end] = b"".join(commands)
    struct.pack_into("<I", image, 16, command_count + 1)
    struct.pack_into("<I", image, 20, new_command_bytes)

    directory = os.path.dirname(os.path.abspath(path))
    fd, temporary_path = tempfile.mkstemp(prefix=".macho-", dir=directory)
    try:
        with os.fdopen(fd, "wb") as target:
            target.write(image)
        os.chmod(temporary_path, os.stat(path).st_mode)
        os.replace(temporary_path, path)
    except BaseException:
        try:
            os.unlink(temporary_path)
        except FileNotFoundError:
            pass
        raise

    print(f"Added LC_LOAD_DYLIB: {library_path}")


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("executable")
    parser.add_argument("library_path")
    args = parser.parse_args()
    add_load_command(args.executable, args.library_path)


if __name__ == "__main__":
    main()
