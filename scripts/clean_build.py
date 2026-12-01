import shutil
import sys
from pathlib import Path

root = Path(sys.argv[1]).resolve()
for name in ("fpga", "generated", "micro-kernel", "uart"):
    directory = root / name
    if directory.is_dir() and not directory.is_symlink() and directory.resolve().parent == root:
        shutil.rmtree(directory)
