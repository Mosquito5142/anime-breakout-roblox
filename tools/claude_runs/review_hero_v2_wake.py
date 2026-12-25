import ctypes
def wake_studio():
    try:
        u32 = ctypes.windll.user32
        k32 = ctypes.windll.kernel32
        k32.SetThreadExecutionState(ctypes.c_uint(0x80000003))
        u32.mouse_event(0x0001, 1, 0, 0, 0)
        u32.mouse_event(0x0001, -1, 0, 0, 0)
        EnumWindowsProc = ctypes.WINFUNCTYPE(ctypes.c_bool, ctypes.c_void_p, ctypes.c_void_p)
        buf = ctypes.create_unicode_buffer(256)
        def cb(hwnd, lparam):
            if u32.IsWindowVisible(hwnd):
                u32.GetWindowTextW(hwnd, buf, 256)
                if "Roblox Studio" in buf.value:
                    u32.ShowWindow(hwnd, 9)
                    u32.SetForegroundWindow(hwnd)
                    return False
            return True
        u32.EnumWindows(EnumWindowsProc(cb), 0)
    except Exception as ex:
        print("WAKE_WARN:", ex, flush=True)

