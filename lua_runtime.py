"""Build a private x64 Lua runtime from the verified, unmodified upstream sources."""
import hashlib
import io
import os
from pathlib import Path
import subprocess
import tarfile
import urllib.request

VERSION = "5.3.6"
ARCHIVE = f"lua-{VERSION}.tar.gz"
URL = "https://www.lua.org/ftp/" + ARCHIVE
SHA256 = "fc5fd69bb8736323f026672b1b7235da613d7177e72558893a0bdcd320466d60"
LIBRARY = "PalDuoLua53.dll"


def build_runtime(out: Path) -> Path:
    cache = out / ARCHIVE
    data = cache.read_bytes() if cache.exists() else None
    if data is None:
        with urllib.request.urlopen(URL, timeout=45) as response:
            data = response.read(2_000_000)
    if hashlib.sha256(data).hexdigest() != SHA256:
        raise SystemExit(f"Unexpected archive digest for {cache}. See https://www.lua.org/ftp/")
    if not cache.exists():
        cache.write_bytes(data)

    work = out / "lua-src"
    work.mkdir(exist_ok=True)
    sources = []
    with tarfile.open(fileobj=io.BytesIO(data), mode="r:gz") as tar:
        for entry in tar:
            name = entry.name.rsplit("/", 1)[-1]
            if not entry.isfile() or entry.name != f"lua-{VERSION}/src/{name}":
                continue
            if not name.endswith((".c", ".h")) or name in ("lua.c", "luac.c"):
                continue
            (work / name).write_bytes(tar.extractfile(entry).read())
            if name.endswith(".c"):
                sources.append(name)
    header = (work / "lua.h").read_text("ascii")
    license_text = header[header.rindex("Copyright (C)"):].split("****")[0].rstrip()
    if "Permission is hereby granted" not in license_text or "SOFTWARE" not in license_text:
        raise SystemExit("Missing upstream license")
    license_text = "\n".join(line.lstrip("* ") for line in license_text.splitlines())
    (out / "LICENSE-Lua.txt").write_text(
        f"Lua {VERSION}\n{URL}\n\n" + license_text + "\n", encoding="utf-8"
    )

    vswhere = Path(os.environ["ProgramFiles(x86)"]) / "Microsoft Visual Studio/Installer/vswhere.exe"
    vs = subprocess.check_output([
        vswhere, "-latest", "-products", "*", "-requires",
        "Microsoft.VisualStudio.Component.VC.Tools.x86.x64", "-property", "installationPath",
        "-utf8"
    ], encoding="utf-8-sig").strip()
    if not vs:
        raise SystemExit("Install Visual Studio Build Tools with MSVC x64 and Windows SDK.")
    vcvars = Path(vs) / "VC/Auxiliary/Build/vcvars64.bat"
    # Use a static C runtime so users do not need to install MSVC separately.
    cmd = work / "make-x64.cmd"
    cmd.write_text(
        '@echo off\ncall "%LUA_VCVARS%" || exit /b 1\n'
        'cl /nologo /O2 /MT /LD /DLUA_BUILD_AS_DLL /D_CRT_SECURE_NO_WARNINGS '
        + " ".join(sorted(sources)) + f' /link /OUT:..\\{LIBRARY} /MACHINE:X64 /Brepro\n'
        + 'if errorlevel 1 exit /b 1\n'
        + f'dumpbin /nologo /dependents ..\\{LIBRARY}\n', encoding="ascii")
    subprocess.run(["cmd.exe", "/d", "/c", "make-x64.cmd"], cwd=work, check=True,
                   env={**os.environ, "LUA_VCVARS": str(vcvars)})
    return out / LIBRARY
