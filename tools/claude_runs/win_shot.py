"""pictures of the Studio windows of a multi-client test (their own window contents only)"""
import ctypes,ctypes.wintypes as W,re
from PIL import Image
U,G=ctypes.windll.user32,ctypes.windll.gdi32
U.GetWindowDC.restype=G.CreateCompatibleDC.restype=G.CreateCompatibleBitmap.restype=G.SelectObject.restype=ctypes.c_void_p
def windows():
    out=[]
    def cb(h,_):
        n=ctypes.create_unicode_buffer(300); U.GetWindowTextW(h,n,300)
        if U.IsWindowVisible(h) and "Roblox Studio" in n.value: out.append((h,n.value))
        return True
    U.EnumWindows(ctypes.WINFUNCTYPE(ctypes.c_bool,W.HWND,W.LPARAM)(cb),0); return out
def grab(base):
    for i,(h,t) in enumerate(windows()):
        if not t.startswith("Place1"): continue
        r=W.RECT(); U.GetWindowRect(W.HWND(h),ctypes.byref(r)); w,k=r.right-r.left,r.bottom-r.top
        if w<200 or k<200: continue
        d=U.GetWindowDC(W.HWND(h)); c=G.CreateCompatibleDC(ctypes.c_void_p(d)); b=G.CreateCompatibleBitmap(ctypes.c_void_p(d),w,k); G.SelectObject(ctypes.c_void_p(c),ctypes.c_void_p(b))
        U.PrintWindow(W.HWND(h),ctypes.c_void_p(c),2); buf=ctypes.create_string_buffer(w*k*4)
        class H(ctypes.Structure): _fields_=[("a",W.DWORD),("w",W.LONG),("h",W.LONG),("p",W.WORD),("bc",W.WORD),("c",W.DWORD),("s",W.DWORD),("x",W.LONG),("y",W.LONG),("u",W.DWORD),("i",W.DWORD)]
        q=H(40,w,-k,1,32,0,0,0,0,0,0); G.GetDIBits(ctypes.c_void_p(c),ctypes.c_void_p(b),0,k,buf,ctypes.byref(q),0)
        Image.frombuffer("RGB",(w,k),buf,"raw","BGRX",0,1).save(f"{base}_{i}.jpg",quality=88)
        G.DeleteObject(ctypes.c_void_p(b)); G.DeleteDC(ctypes.c_void_p(c)); U.ReleaseDC(W.HWND(h),ctypes.c_void_p(d))
if __name__=="__main__": print(windows())
