import importlib.metadata
import platform
import shutil
import subprocess

print(platform.platform(), "Python", platform.python_version())
for package in ("numpy", "torch", "pytest", "pyserial"):
    try:
        print(f"{package} {importlib.metadata.version(package)}")
    except importlib.metadata.PackageNotFoundError:
        print(f"{package}: missing")
for tool, flag in (
    ("git", "--version"), ("make", "--version"), ("g++", "--version"),
    ("verilator", "--version"), ("yosys", "-V"),
    ("nextpnr-himbaechel", "--version"), ("gowin_pack", "--help"),
    ("openFPGALoader", "-V"),
):
    if shutil.which(tool):
        result = subprocess.run([tool, flag], text=True, capture_output=True, timeout=10)
        lines = (result.stdout or result.stderr).strip().splitlines()
        print(lines[0] if lines else tool)
    else:
        print(f"{tool}: missing")
