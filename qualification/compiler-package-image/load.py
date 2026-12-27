"""Load <library> with <folder> on the DLL search path; with "taken" its preferred address is in use.
Prints "moved" or "in place", or the error number."""

import ctypes
from ctypes import wintypes
import os
import struct
import sys

library, folder, taken = os.path.abspath(sys.argv[1]), os.path.abspath(sys.argv[2]), 'taken' in sys.argv[3:]
kernel = ctypes.WinDLL('kernel32', use_last_error=True)
kernel.VirtualAlloc.restype = ctypes.c_void_p
kernel.VirtualAlloc.argtypes = [ctypes.c_void_p, ctypes.c_size_t, wintypes.DWORD, wintypes.DWORD]
kernel.LoadLibraryExW.restype = ctypes.c_void_p
kernel.LoadLibraryExW.argtypes = [wintypes.LPCWSTR, wintypes.HANDLE, wintypes.DWORD]
kernel.SetErrorMode(1)  # no message box
os.add_dll_directory(folder)

with open(library, 'rb') as file:
    image = file.read(4096)
base = struct.unpack_from('<Q', image, struct.unpack_from('<I', image, 60)[0] + 48)[0]
if taken and kernel.VirtualAlloc(base, 0x10000, 0x2000, 1) != base:
    sys.exit('the address was not free')
handle = kernel.LoadLibraryExW(library, None, 0x1000)
print('error %d' % ctypes.get_last_error() if not handle else 'in place' if handle == base else 'moved')
