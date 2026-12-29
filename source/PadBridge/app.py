#!/usr/bin/python3
import sys
from pathlib import Path

if sys.platform == 'win32':
    # The Windows GUI executable is built without a console subsystem. CLI
    # commands still attach to an invoking terminal when one exists, but a
    # normal Explorer launch never creates a black console window.
    if getattr(sys, 'frozen', False) and not (len(sys.argv) > 1 and sys.argv[1] == 'ui'):
        if sys.stdout is None or sys.stderr is None:
            import ctypes
            if ctypes.windll.kernel32.AttachConsole(-1):
                for name in ('stdout', 'stderr'):
                    if getattr(sys, name) is None:
                        setattr(sys, name, open('CONOUT$', 'w', encoding='utf-8', errors='replace', buffering=1))
    for stream in (sys.stdout, sys.stderr):
        if stream is not None and hasattr(stream, 'reconfigure'):
            stream.reconfigure(encoding='utf-8', errors='replace')

# Source checkouts work from any shell, without a POSIX launcher/PYTHONPATH.
sys.path.insert(0, str(Path(__file__).resolve().parent / 'vendor' / 'opendisplay-x11'))
from padbridge_app.cli import entrypoint

if __name__ == "__main__":
    raise SystemExit(entrypoint())
