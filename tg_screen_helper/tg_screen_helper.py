import ctypes
import ctypes.wintypes as wt
import http.server
import json
import os
import struct
import threading
import time
import urllib.error
import urllib.parse
import urllib.request
import uuid
import zlib

HOST = "127.0.0.1"
PORT = 17890

user32 = ctypes.windll.user32
gdi32 = ctypes.windll.gdi32

user32.GetDC.argtypes = [wt.HWND]
user32.GetDC.restype = wt.HDC
user32.ReleaseDC.argtypes = [wt.HWND, wt.HDC]
user32.ReleaseDC.restype = ctypes.c_int
user32.GetSystemMetrics.argtypes = [ctypes.c_int]
user32.GetSystemMetrics.restype = ctypes.c_int
user32.FindWindowW.argtypes = [wt.LPCWSTR, wt.LPCWSTR]
user32.FindWindowW.restype = wt.HWND
user32.IsWindowVisible.argtypes = [wt.HWND]
user32.IsWindowVisible.restype = wt.BOOL
user32.IsIconic.argtypes = [wt.HWND]
user32.IsIconic.restype = wt.BOOL
user32.GetClientRect.argtypes = [wt.HWND, ctypes.POINTER(wt.RECT)]
user32.GetClientRect.restype = wt.BOOL
user32.ClientToScreen.argtypes = [wt.HWND, ctypes.POINTER(wt.POINT)]
user32.ClientToScreen.restype = wt.BOOL
user32.PrintWindow.argtypes = [wt.HWND, wt.HDC, wt.UINT]
user32.PrintWindow.restype = wt.BOOL
user32.GetWindowTextW.argtypes = [wt.HWND, wt.LPWSTR, ctypes.c_int]
user32.GetWindowTextW.restype = ctypes.c_int
ENUM_CB = ctypes.WINFUNCTYPE(wt.BOOL, wt.HWND, wt.LPARAM)
user32.EnumWindows.argtypes = [ENUM_CB, wt.LPARAM]
user32.EnumWindows.restype = wt.BOOL

gdi32.CreateCompatibleDC.argtypes = [wt.HDC]
gdi32.CreateCompatibleDC.restype = wt.HDC
gdi32.CreateCompatibleBitmap.argtypes = [wt.HDC, ctypes.c_int, ctypes.c_int]
gdi32.CreateCompatibleBitmap.restype = wt.HBITMAP
gdi32.SelectObject.argtypes = [wt.HDC, wt.HGDIOBJ]
gdi32.SelectObject.restype = wt.HGDIOBJ
gdi32.DeleteObject.argtypes = [wt.HGDIOBJ]
gdi32.DeleteObject.restype = wt.BOOL
gdi32.DeleteDC.argtypes = [wt.HDC]
gdi32.DeleteDC.restype = wt.BOOL
gdi32.BitBlt.argtypes = [wt.HDC, ctypes.c_int, ctypes.c_int, ctypes.c_int, ctypes.c_int, wt.HDC, ctypes.c_int, ctypes.c_int, wt.DWORD]
gdi32.BitBlt.restype = wt.BOOL
gdi32.GetDIBits.argtypes = [wt.HDC, wt.HBITMAP, wt.UINT, wt.UINT, ctypes.c_void_p, ctypes.c_void_p, wt.UINT]
gdi32.GetDIBits.restype = ctypes.c_int

try:
    user32.SetProcessDPIAware()
except Exception:
    pass


class BITMAPINFOHEADER(ctypes.Structure):
    _fields_ = [
        ("biSize", wt.DWORD),
        ("biWidth", wt.LONG),
        ("biHeight", wt.LONG),
        ("biPlanes", wt.WORD),
        ("biBitCount", wt.WORD),
        ("biCompression", wt.DWORD),
        ("biSizeImage", wt.DWORD),
        ("biXPelsPerMeter", wt.LONG),
        ("biYPelsPerMeter", wt.LONG),
        ("biClrUsed", wt.DWORD),
        ("biClrImportant", wt.DWORD),
    ]


class BITMAPINFO(ctypes.Structure):
    _fields_ = [
        ("bmiHeader", BITMAPINFOHEADER),
        ("bmiColors", wt.DWORD * 3),
    ]


def _png_chunk(tag: bytes, data: bytes) -> bytes:
    crc = zlib.crc32(tag + data) & 0xFFFFFFFF
    return struct.pack(">I", len(data)) + tag + data + struct.pack(">I", crc)


def find_roblox_hwnd() -> int:
    hwnd = user32.FindWindowW(None, "Roblox")
    if hwnd and user32.IsWindowVisible(hwnd):
        return hwnd
    found = []

    def _cb(h, _):
        if user32.IsWindowVisible(h):
            buf = ctypes.create_unicode_buffer(256)
            user32.GetWindowTextW(h, buf, 256)
            if "roblox" in buf.value.lower():
                found.append(h)
                return False
        return True

    user32.EnumWindows(ENUM_CB(_cb), 0)
    return found[0] if found else 0


def capture_screen_png() -> bytes:
    hwnd = find_roblox_hwnd()
    if not hwnd:
        raise RuntimeError("Roblox window not found")
    if user32.IsIconic(hwnd):
        raise RuntimeError("Roblox window is minimized")

    rect = wt.RECT()
    if not user32.GetClientRect(hwnd, ctypes.byref(rect)):
        raise RuntimeError("GetClientRect failed")
    width = rect.right - rect.left
    height = rect.bottom - rect.top
    if width <= 0 or height <= 0:
        raise RuntimeError(f"Invalid Roblox client dimensions: {width}x{height}")

    pt = wt.POINT(0, 0)
    user32.ClientToScreen(hwnd, ctypes.byref(pt))

    hdc_screen = user32.GetDC(0)
    hdc_mem = gdi32.CreateCompatibleDC(hdc_screen)
    hbmp = gdi32.CreateCompatibleBitmap(hdc_screen, width, height)
    old_bmp = gdi32.SelectObject(hdc_mem, hbmp)

    try:
        # PW_CLIENTONLY (1) | PW_RENDERFULLCONTENT (2) = 3 captures Roblox D3D11 client area even behind other windows
        ok_cap = bool(user32.PrintWindow(hwnd, hdc_mem, 3))
        if not ok_cap:
            SRCCOPY = 0x00CC0020
            CAPTUREBLT = 0x40000000
            ok_cap = bool(gdi32.BitBlt(hdc_mem, 0, 0, width, height, hdc_screen, pt.x, pt.y, SRCCOPY | CAPTUREBLT))
            if not ok_cap:
                ok_cap = bool(gdi32.BitBlt(hdc_mem, 0, 0, width, height, hdc_screen, pt.x, pt.y, SRCCOPY))
        if not ok_cap:
            raise RuntimeError("Roblox capture failed (PrintWindow/BitBlt)")

        bmi = BITMAPINFO()
        bmi.bmiHeader.biSize = ctypes.sizeof(BITMAPINFOHEADER)
        bmi.bmiHeader.biWidth = width
        bmi.bmiHeader.biHeight = -height  # top-down DIB
        bmi.bmiHeader.biPlanes = 1
        bmi.bmiHeader.biBitCount = 32
        bmi.bmiHeader.biCompression = 0  # BI_RGB

        buf_size = width * height * 4
        buf = (ctypes.c_ubyte * buf_size)()
        lines = gdi32.GetDIBits(hdc_mem, hbmp, 0, height, ctypes.byref(buf), ctypes.byref(bmi), 0)
        if lines == 0:
            raise RuntimeError("GetDIBits failed")

        raw = bytes(buf)
        # Convert BGRA -> RGB per scanline with filter byte 0
        stride = width * 4
        rows = bytearray()
        for y in range(height):
            row_start = y * stride
            row = raw[row_start : row_start + stride]
            rows.append(0)
            # Slice B, G, R -> R, G, B
            rgb = bytearray(width * 3)
            rgb[0::3] = row[2::4]
            rgb[1::3] = row[1::4]
            rgb[2::3] = row[0::4]
            rows.extend(rgb)

        ihdr = struct.pack(">IIBBBBB", width, height, 8, 2, 0, 0, 0)
        idat = zlib.compress(bytes(rows), level=6)
        return (
            b"\x89PNG\r\n\x1a\n"
            + _png_chunk(b"IHDR", ihdr)
            + _png_chunk(b"IDAT", idat)
            + _png_chunk(b"IEND", b"")
        )
    finally:
        gdi32.SelectObject(hdc_mem, old_bmp)
        gdi32.DeleteObject(hbmp)
        gdi32.DeleteDC(hdc_mem)
        user32.ReleaseDC(0, hdc_screen)


def send_telegram_photo(token: str, chat_id: str, png_bytes: bytes, caption: str = "", reply_markup=None) -> dict:
    boundary = "----c4boundary" + uuid.uuid4().hex
    parts = []

    def add_field(name: str, value: str):
        parts.append(
            f"--{boundary}\r\n"
            f'Content-Disposition: form-data; name="{name}"\r\n\r\n'
            f"{value}\r\n".encode("utf-8")
        )

    add_field("chat_id", str(chat_id))
    if caption:
        add_field("caption", caption)
        add_field("parse_mode", "HTML")
    if reply_markup is not None:
        add_field("reply_markup", json.dumps(reply_markup))

    parts.append(
        (
            f"--{boundary}\r\n"
            f'Content-Disposition: form-data; name="photo"; filename="screen.png"\r\n'
            f"Content-Type: image/png\r\n\r\n"
        ).encode("utf-8")
        + png_bytes
        + b"\r\n"
    )
    parts.append(f"--{boundary}--\r\n".encode("utf-8"))

    body = b"".join(parts)
    url = f"https://api.telegram.org/bot{token}/sendPhoto"
    req = urllib.request.Request(
        url,
        data=body,
        method="POST",
        headers={"Content-Type": f"multipart/form-data; boundary={boundary}"},
    )
    with urllib.request.urlopen(req, timeout=20) as resp:
        return json.loads(resp.read().decode("utf-8"))


class ScreenHandler(http.server.BaseHTTPRequestHandler):
    def log_message(self, format, *args):
        pass

    def _send_json(self, code: int, payload: dict):
        data = json.dumps(payload).encode("utf-8")
        self.send_response(code)
        self.send_header("Content-Type", "application/json")
        self.send_header("Content-Length", str(len(data)))
        self.end_headers()
        self.wfile.write(data)

    def do_GET(self):
        parsed = urllib.parse.urlparse(self.path)
        if parsed.path == "/ping":
            self._send_json(200, {"ok": True, "service": "tg_screen_helper"})
            return
        if parsed.path == "/screen":
            qs = urllib.parse.parse_qs(parsed.query)
            token = (qs.get("token") or [""])[0].strip()
            chat_id = (qs.get("chat_id") or [""])[0].strip()
            caption = (qs.get("caption") or [""])[0]
            self._handle_screen(token, chat_id, caption)
            return
        self._send_json(404, {"ok": False, "error": "not found"})

    def do_POST(self):
        parsed = urllib.parse.urlparse(self.path)
        if parsed.path != "/screen":
            self._send_json(404, {"ok": False, "error": "not found"})
            return
        length = int(self.headers.get("Content-Length", "0") or "0")
        raw = self.rfile.read(length) if length > 0 else b"{}"
        try:
            data = json.loads(raw.decode("utf-8"))
        except Exception as e:
            self._send_json(400, {"ok": False, "error": f"bad json: {e}"})
            return
        token = str(data.get("token", "")).strip()
        chat_id = str(data.get("chat_id", "")).strip()
        caption = str(data.get("caption", ""))
        reply_markup = data.get("reply_markup")
        self._handle_screen(token, chat_id, caption, reply_markup)

    def _handle_screen(self, token: str, chat_id: str, caption: str, reply_markup=None):
        if not token or not chat_id:
            self._send_json(400, {"ok": False, "error": "missing token or chat_id"})
            return
        try:
            png = capture_screen_png()
            res = send_telegram_photo(token, chat_id, png, caption, reply_markup)
            self._send_json(200, {"ok": True, "telegram": res.get("ok", False)})
        except urllib.error.HTTPError as e:
            err_body = e.read().decode("utf-8", errors="replace")
            self._send_json(502, {"ok": False, "error": f"HTTP {e.code}: {err_body}"})
        except Exception as e:
            self._send_json(500, {"ok": False, "error": str(e)})


if __name__ == "__main__":
    server = http.server.ThreadingHTTPServer((HOST, PORT), ScreenHandler)
    print(f"[c4] tg_screen_helper listening on http://{HOST}:{PORT}", flush=True)
    server.serve_forever()
