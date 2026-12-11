import atexit
import ctypes
import ctypes.wintypes as wt
import hashlib
import hmac
import http.server
import io
import json
import os
import re
import secrets
import shutil
import subprocess
import threading
import time
import urllib.error
import urllib.parse
import urllib.request
import uuid

from PIL import Image

HOST = "127.0.0.1"
PORT = 17890
BASE_DIR = os.path.dirname(os.path.abspath(__file__))
WEBAPP_PATH = os.path.join(BASE_DIR, "webapp.html")
CONFIG_PATH = os.path.join(BASE_DIR, "config.json")
CLOUDFLARED_EXE = os.path.join(BASE_DIR, "cloudflared.exe")
DEFAULT_TG_NOTIFY_PATHS = [
    os.path.join(
        os.environ.get("LOCALAPPDATA", ""),
        "Potassium",
        "workspace",
        "PuzishHub",
        "wraith",
        "tg_notify.json",
    ),
]

SESSION_SECRET = secrets.token_bytes(32)
TRYCLOUDFLARE_RE = re.compile(r"https://[a-zA-Z0-9-]+\.trycloudflare\.com")

user32 = ctypes.windll.user32
gdi32 = ctypes.windll.gdi32

user32.GetDC.argtypes = [wt.HWND]
user32.GetDC.restype = wt.HDC
user32.ReleaseDC.argtypes = [wt.HWND, wt.HDC]
user32.ReleaseDC.restype = ctypes.c_int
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
user32.GetForegroundWindow.argtypes = []
user32.GetForegroundWindow.restype = wt.HWND
user32.SetForegroundWindow.argtypes = [wt.HWND]
user32.SetForegroundWindow.restype = wt.BOOL
user32.GetWindowThreadProcessId.argtypes = [wt.HWND, ctypes.POINTER(wt.DWORD)]
user32.GetWindowThreadProcessId.restype = wt.DWORD
user32.AttachThreadInput.argtypes = [wt.DWORD, wt.DWORD, wt.BOOL]
user32.AttachThreadInput.restype = wt.BOOL
user32.SetCursorPos.argtypes = [ctypes.c_int, ctypes.c_int]
user32.SetCursorPos.restype = wt.BOOL
user32.MapVirtualKeyW.argtypes = [wt.UINT, wt.UINT]
user32.MapVirtualKeyW.restype = wt.UINT
user32.GetSystemMetrics.argtypes = [ctypes.c_int]
user32.GetSystemMetrics.restype = ctypes.c_int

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


ULONG_PTR = ctypes.c_size_t


class MOUSEINPUT(ctypes.Structure):
    _fields_ = [
        ("dx", wt.LONG),
        ("dy", wt.LONG),
        ("mouseData", wt.DWORD),
        ("dwFlags", wt.DWORD),
        ("time", wt.DWORD),
        ("dwExtraInfo", ULONG_PTR),
    ]


class KEYBDINPUT(ctypes.Structure):
    _fields_ = [
        ("wVk", wt.WORD),
        ("wScan", wt.WORD),
        ("dwFlags", wt.DWORD),
        ("time", wt.DWORD),
        ("dwExtraInfo", ULONG_PTR),
    ]


class HARDWAREINPUT(ctypes.Structure):
    _fields_ = [
        ("uMsg", wt.DWORD),
        ("wParamL", wt.WORD),
        ("wParamH", wt.WORD),
    ]


class _INPUT_UNION(ctypes.Union):
    _fields_ = [
        ("mi", MOUSEINPUT),
        ("ki", KEYBDINPUT),
        ("hi", HARDWAREINPUT),
    ]


class INPUT(ctypes.Structure):
    _fields_ = [
        ("type", wt.DWORD),
        ("union", _INPUT_UNION),
    ]


user32.SendInput.argtypes = [wt.UINT, ctypes.POINTER(INPUT), ctypes.c_int]
user32.SendInput.restype = wt.UINT

INPUT_MOUSE = 0
INPUT_KEYBOARD = 1
KEYEVENTF_EXTENDEDKEY = 0x0001
KEYEVENTF_KEYUP = 0x0002
KEYEVENTF_SCANCODE = 0x0008
MOUSEEVENTF_MOVE = 0x0001
MOUSEEVENTF_LEFTDOWN = 0x0002
MOUSEEVENTF_LEFTUP = 0x0004
MOUSEEVENTF_RIGHTDOWN = 0x0008
MOUSEEVENTF_RIGHTUP = 0x0010
MOUSEEVENTF_WHEEL = 0x0800
MOUSEEVENTF_ABSOLUTE = 0x8000

EXTENDED_VKS = {0x2D, 0x2E, 0x24, 0x23, 0x21, 0x22, 0x25, 0x26, 0x27, 0x28}
KEY_MAP = {
    "W": 0x57,
    "A": 0x41,
    "S": 0x53,
    "D": 0x44,
    "E": 0x45,
    "F": 0x46,
    "Q": 0x51,
    "R": 0x52,
    "G": 0x47,
    "C": 0x43,
    "SPACE": 0x20,
    "SHIFT": 0xA0,
    "CTRL": 0xA2,
    "TAB": 0x09,
    "ESCAPE": 0x1B,
    "INSERT": 0x2D,
    "1": 0x31,
    "2": 0x32,
    "3": 0x33,
    "4": 0x34,
    "5": 0x35,
    "6": 0x36,
    "7": 0x37,
    "8": 0x38,
    "9": 0x39,
}


# === SHARED APPLICATION STATE ===
state_lock = threading.Lock()
bot_config = {
    "token": "",
    "chat_id": "",
}
tunnel_state = {
    "public_url": "",
    "menu_registered_for": "",
    "status": "starting",
    "last_error": "",
}
hub_state = {
    "edition": "Unknown",
    "stats": {},
    "schema": None,
    "toggles": {},
    "options": {},
    "last_sync_at": 0.0,
}
pending_actions = []
held_keys = {}  # key_name -> last_refresh_ts
held_mouse = set()  # "left" | "right"
capture_lock = threading.Lock()
last_frame_cache = {
    "ts": 0.0,
    "jpeg": b"",
    "width": 0,
    "height": 0,
    "key": "",
}


def load_initial_tg_config():
    candidates = [CONFIG_PATH] + DEFAULT_TG_NOTIFY_PATHS
    for path in candidates:
        if path and os.path.isfile(path):
            try:
                with open(path, "r", encoding="utf-8") as f:
                    data = json.load(f)
                tok = str(data.get("token") or "").strip()
                cid = str(data.get("chatId") or data.get("chat_id") or "").strip()
                if tok and cid:
                    with state_lock:
                        bot_config["token"] = tok
                        bot_config["chat_id"] = cid
                    return
            except Exception:
                pass


def update_bot_credentials(token: str, chat_id: str):
    tok = str(token or "").strip()
    cid = str(chat_id or "").strip()
    if not tok or not cid:
        return
    should_register = False
    with state_lock:
        changed = (bot_config["token"] != tok or bot_config["chat_id"] != cid)
        bot_config["token"] = tok
        bot_config["chat_id"] = cid
        pub_url = tunnel_state["public_url"]
        reg_key = f"{tok}|{cid}|{pub_url}"
        if pub_url and tunnel_state["menu_registered_for"] != reg_key:
            should_register = True
            if changed:
                tunnel_state["menu_registered_for"] = ""
    if should_register:
        threading.Thread(target=register_telegram_menu_button, daemon=True).start()


def register_telegram_menu_button():
    with state_lock:
        tok = bot_config["token"]
        cid = bot_config["chat_id"]
        pub_url = tunnel_state["public_url"]
        reg_key = f"{tok}|{cid}|{pub_url}"
        if not tok or not cid or not pub_url or tunnel_state["menu_registered_for"] == reg_key:
            return
    app_url = pub_url.rstrip("/") + "/app"
    payload = {
        "chat_id": int(cid) if cid.lstrip("-").isdigit() else cid,
        "menu_button": {
            "type": "web_app",
            "text": "Open Hub",
            "web_app": {"url": app_url},
        },
    }
    try:
        req = urllib.request.Request(
            f"https://api.telegram.org/bot{tok}/setChatMenuButton",
            data=json.dumps(payload).encode("utf-8"),
            method="POST",
            headers={"Content-Type": "application/json"},
        )
        with urllib.request.urlopen(req, timeout=10) as resp:
            res = json.loads(resp.read().decode("utf-8"))
        if res.get("ok"):
            with state_lock:
                tunnel_state["menu_registered_for"] = reg_key
            print(f"[c4] Registered TG WebApp Menu Button -> {app_url}", flush=True)
    except Exception as e:
        print(f"[c4] setChatMenuButton error: {e}", flush=True)


# === ROBLOX WINDOW CAPTURE (PNG & JPEG) ===
def find_roblox_hwnd() -> int:
    for title in ("Roblox",):
        hwnd = user32.FindWindowW(None, title)
        if hwnd and user32.IsWindowVisible(hwnd):
            return hwnd
    found = []

    def _cb(h, _):
        if user32.IsWindowVisible(h):
            buf = ctypes.create_unicode_buffer(256)
            user32.GetWindowTextW(h, buf, 256)
            t = buf.value.lower()
            if "roblox" in t and "studio" not in t:
                found.append(h)
                return False
        return True

    user32.EnumWindows(ENUM_CB(_cb), 0)
    return found[0] if found else 0


def capture_roblox_pil() -> tuple[Image.Image, int, int, int]:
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
        raise RuntimeError(f"Invalid Roblox client size: {width}x{height}")

    pt = wt.POINT(0, 0)
    user32.ClientToScreen(hwnd, ctypes.byref(pt))

    hdc_screen = user32.GetDC(0)
    hdc_mem = gdi32.CreateCompatibleDC(hdc_screen)
    hbmp = gdi32.CreateCompatibleBitmap(hdc_screen, width, height)
    old_bmp = gdi32.SelectObject(hdc_mem, hbmp)

    try:
        ok_cap = bool(user32.PrintWindow(hwnd, hdc_mem, 3))
        if not ok_cap:
            SRCCOPY = 0x00CC0020
            CAPTUREBLT = 0x40000000
            ok_cap = bool(gdi32.BitBlt(hdc_mem, 0, 0, width, height, hdc_screen, pt.x, pt.y, SRCCOPY | CAPTUREBLT))
            if not ok_cap:
                ok_cap = bool(gdi32.BitBlt(hdc_mem, 0, 0, width, height, hdc_screen, pt.x, pt.y, SRCCOPY))
        if not ok_cap:
            raise RuntimeError("PrintWindow/BitBlt capture failed")

        bmi = BITMAPINFO()
        bmi.bmiHeader.biSize = ctypes.sizeof(BITMAPINFOHEADER)
        bmi.bmiHeader.biWidth = width
        bmi.bmiHeader.biHeight = -height
        bmi.bmiHeader.biPlanes = 1
        bmi.bmiHeader.biBitCount = 32
        bmi.bmiHeader.biCompression = 0

        buf_size = width * height * 4
        buf = (ctypes.c_ubyte * buf_size)()
        lines = gdi32.GetDIBits(hdc_mem, hbmp, 0, height, ctypes.byref(buf), ctypes.byref(bmi), 0)
        if lines == 0:
            raise RuntimeError("GetDIBits failed")

        img = Image.frombuffer("RGB", (width, height), bytes(buf), "raw", "BGRX", 0, 1)
        return img, width, height, hwnd
    finally:
        gdi32.SelectObject(hdc_mem, old_bmp)
        gdi32.DeleteObject(hbmp)
        gdi32.DeleteDC(hdc_mem)
        user32.ReleaseDC(0, hdc_screen)


def capture_screen_png() -> bytes:
    img, _, _, _ = capture_roblox_pil()
    bio = io.BytesIO()
    img.save(bio, format="PNG", optimize=False)
    return bio.getvalue()


def capture_roblox_jpeg(max_w: int = 960, quality: int = 68) -> tuple[bytes, int, int]:
    max_w = max(320, min(1920, int(max_w)))
    quality = max(30, min(92, int(quality)))
    cache_key = f"{max_w}:{quality}"
    now = time.monotonic()
    with capture_lock:
        if (
            last_frame_cache["jpeg"]
            and last_frame_cache["key"] == cache_key
            and (now - last_frame_cache["ts"]) < 0.045
        ):
            return last_frame_cache["jpeg"], last_frame_cache["width"], last_frame_cache["height"]

    img, w, h, _ = capture_roblox_pil()
    if w > max_w:
        nh = max(1, int(h * (max_w / float(w))))
        img = img.resize((max_w, nh), Image.BILINEAR)
        w, h = max_w, nh
    bio = io.BytesIO()
    img.save(bio, format="JPEG", quality=quality)
    data = bio.getvalue()
    with capture_lock:
        last_frame_cache["ts"] = time.monotonic()
        last_frame_cache["jpeg"] = data
        last_frame_cache["width"] = w
        last_frame_cache["height"] = h
        last_frame_cache["key"] = cache_key
    return data, w, h


# === WIN32 ROBLOX INPUT CONTROLLER ===
def focus_roblox(hwnd: int):
    if user32.GetForegroundWindow() == hwnd:
        return
    fg = user32.GetForegroundWindow()
    fg_tid = user32.GetWindowThreadProcessId(fg, None) if fg else 0
    rb_tid = user32.GetWindowThreadProcessId(hwnd, None)
    cur_tid = ctypes.windll.kernel32.GetCurrentThreadId()
    attached_fg = False
    attached_rb = False
    try:
        if fg_tid and fg_tid != cur_tid:
            attached_fg = bool(user32.AttachThreadInput(cur_tid, fg_tid, True))
        if rb_tid and rb_tid != cur_tid:
            attached_rb = bool(user32.AttachThreadInput(cur_tid, rb_tid, True))
        user32.SetForegroundWindow(hwnd)
    finally:
        if attached_fg:
            user32.AttachThreadInput(cur_tid, fg_tid, False)
        if attached_rb:
            user32.AttachThreadInput(cur_tid, rb_tid, False)


def _send_key_vk(vk: int, is_up: bool):
    scan = user32.MapVirtualKeyW(vk, 0)
    flags = KEYEVENTF_SCANCODE
    if vk in EXTENDED_VKS:
        flags |= KEYEVENTF_EXTENDEDKEY
    if is_up:
        flags |= KEYEVENTF_KEYUP
    inp = INPUT(
        type=INPUT_KEYBOARD,
        union=_INPUT_UNION(ki=KEYBDINPUT(wVk=0 if scan else vk, wScan=scan, dwFlags=flags, time=0, dwExtraInfo=0)),
    )
    user32.SendInput(1, ctypes.byref(inp), ctypes.sizeof(INPUT))


def _move_cursor_abs(x: int, y: int):
    sw = max(1, user32.GetSystemMetrics(0))
    sh = max(1, user32.GetSystemMetrics(1))
    ax = int(x * 65535 / max(1, sw - 1))
    ay = int(y * 65535 / max(1, sh - 1))
    user32.SetCursorPos(x, y)
    inp = INPUT(
        type=INPUT_MOUSE,
        union=_INPUT_UNION(mi=MOUSEINPUT(dx=ax, dy=ay, mouseData=0, dwFlags=MOUSEEVENTF_MOVE | MOUSEEVENTF_ABSOLUTE, time=0, dwExtraInfo=0)),
    )
    user32.SendInput(1, ctypes.byref(inp), ctypes.sizeof(INPUT))


def _send_mouse_btn(button: str, is_up: bool, wheel_delta: int = 0):
    if wheel_delta != 0:
        inp = INPUT(
            type=INPUT_MOUSE,
            union=_INPUT_UNION(mi=MOUSEINPUT(dx=0, dy=0, mouseData=wt.DWORD(wheel_delta).value, dwFlags=MOUSEEVENTF_WHEEL, time=0, dwExtraInfo=0)),
        )
        user32.SendInput(1, ctypes.byref(inp), ctypes.sizeof(INPUT))
        return
    if button == "right":
        flag = MOUSEEVENTF_RIGHTUP if is_up else MOUSEEVENTF_RIGHTDOWN
    else:
        flag = MOUSEEVENTF_LEFTUP if is_up else MOUSEEVENTF_LEFTDOWN
    inp = INPUT(
        type=INPUT_MOUSE,
        union=_INPUT_UNION(mi=MOUSEINPUT(dx=0, dy=0, mouseData=0, dwFlags=flag, time=0, dwExtraInfo=0)),
    )
    user32.SendInput(1, ctypes.byref(inp), ctypes.sizeof(INPUT))


def release_all_held_inputs():
    with state_lock:
        keys = list(held_keys.keys())
        held_keys.clear()
        btns = list(held_mouse)
        held_mouse.clear()
    for k in keys:
        vk = KEY_MAP.get(k)
        if vk:
            _send_key_vk(vk, True)
    for b in btns:
        _send_mouse_btn(b, True)


def handle_roblox_input(data: dict) -> tuple[bool, str]:
    kind = str(data.get("type") or "").strip().lower()
    if kind == "release_all":
        release_all_held_inputs()
        return True, "released"

    hwnd = find_roblox_hwnd()
    if not hwnd or user32.IsIconic(hwnd):
        release_all_held_inputs()
        return False, "Roblox window not found or minimized"

    if kind in ("click", "mousedown", "mousemove", "mouseup", "wheel"):
        rect = wt.RECT()
        if not user32.GetClientRect(hwnd, ctypes.byref(rect)):
            return False, "GetClientRect failed"
        w = max(1, rect.right - rect.left)
        h = max(1, rect.bottom - rect.top)
        pt = wt.POINT(0, 0)
        user32.ClientToScreen(hwnd, ctypes.byref(pt))

        nx = max(0.0, min(1.0, float(data.get("nx", 0.5))))
        ny = max(0.0, min(1.0, float(data.get("ny", 0.5))))
        sx = pt.x + int(nx * (w - 1))
        sy = pt.y + int(ny * (h - 1))
        btn = "right" if str(data.get("button", "left")).lower() == "right" else "left"

        focus_roblox(hwnd)
        _move_cursor_abs(sx, sy)

        if kind == "click":
            _send_mouse_btn(btn, False)
            time.sleep(0.03)
            _send_mouse_btn(btn, True)
        elif kind == "mousedown":
            with state_lock:
                held_mouse.add(btn)
            _send_mouse_btn(btn, False)
        elif kind == "mouseup":
            with state_lock:
                held_mouse.discard(btn)
            _send_mouse_btn(btn, True)
        elif kind == "wheel":
            delta = int(data.get("delta", 120))
            _send_mouse_btn(btn, False, wheel_delta=delta)
        return True, "ok"

    if kind in ("key_tap", "key_down", "key_up"):
        key_name = str(data.get("key") or "").strip().upper()
        vk = KEY_MAP.get(key_name)
        if not vk:
            return False, f"unsupported key: {key_name}"
        focus_roblox(hwnd)
        if kind == "key_tap":
            _send_key_vk(vk, False)
            time.sleep(0.045)
            _send_key_vk(vk, True)
        elif kind == "key_down":
            with state_lock:
                held_keys[key_name] = time.monotonic()
            _send_key_vk(vk, False)
        else:
            with state_lock:
                held_keys.pop(key_name, None)
            _send_key_vk(vk, True)
        return True, "ok"

    return False, f"unknown input type: {kind}"


def safety_watchdog():
    while True:
        time.sleep(0.5)
        now = time.monotonic()
        expired = []
        with state_lock:
            for k, ts in held_keys.items():
                if (now - ts) > 3.0:
                    expired.append(k)
            for k in expired:
                held_keys.pop(k, None)
        for k in expired:
            vk = KEY_MAP.get(k)
            if vk:
                _send_key_vk(vk, True)


# === TELEGRAM WEBAPP AUTH (HMAC-SHA256) ===
def verify_telegram_init_data(init_data: str) -> tuple[bool, str]:
    with state_lock:
        tok = bot_config["token"]
        allowed_cid = bot_config["chat_id"]
    if not tok or not allowed_cid:
        return False, "Bot Token or Chat ID not configured yet (open Puzish Hub -> Telegram Alert)"
    if not init_data:
        return False, "Missing Telegram WebApp initData (open via Telegram Bot)"

    try:
        pairs = urllib.parse.parse_qsl(init_data, keep_blank_values=True)
    except Exception:
        return False, "Malformed initData"

    kv = dict(pairs)
    recv_hash = kv.pop("hash", "")
    if not recv_hash:
        return False, "Missing initData hash"

    auth_date = int(kv.get("auth_date") or "0")
    if auth_date <= 0 or abs(time.time() - auth_date) > 86400:
        return False, "Expired initData (reopen Mini App)"

    data_check = "\n".join(f"{k}={kv[k]}" for k in sorted(kv.keys()))
    secret_key = hmac.new(b"WebAppData", tok.encode("utf-8"), hashlib.sha256).digest()
    calc_hash = hmac.new(secret_key, data_check.encode("utf-8"), hashlib.sha256).hexdigest()
    if not hmac.compare_digest(calc_hash, recv_hash):
        return False, "Invalid Telegram signature"

    try:
        user_obj = json.loads(kv.get("user") or "{}")
        uid = str(user_obj.get("id") or "")
    except Exception:
        return False, "Invalid user payload"

    if uid != str(allowed_cid):
        return False, "Unauthorized Telegram user"
    return True, uid


def make_session_token(uid: str) -> str:
    exp = int(time.time()) + 43200
    msg = f"{uid}.{exp}".encode("utf-8")
    sig = hmac.new(SESSION_SECRET, msg, hashlib.sha256).hexdigest()
    return f"{uid}.{exp}.{sig}"


def verify_session_token(token: str) -> bool:
    if not token:
        return False
    parts = token.split(".")
    if len(parts) != 3:
        return False
    uid, exp_s, sig = parts
    try:
        exp = int(exp_s)
    except ValueError:
        return False
    if exp < time.time():
        return False
    with state_lock:
        allowed_cid = bot_config["chat_id"]
    if not allowed_cid or uid != str(allowed_cid):
        return False
    expected = hmac.new(SESSION_SECRET, f"{uid}.{exp}".encode("utf-8"), hashlib.sha256).hexdigest()
    return hmac.compare_digest(expected, sig)


# === TELEGRAM PHOTO SENDER (EXISTING /screen COMMAND) ===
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
    req = urllib.request.Request(
        f"https://api.telegram.org/bot{token}/sendPhoto",
        data=body,
        method="POST",
        headers={"Content-Type": f"multipart/form-data; boundary={boundary}"},
    )
    with urllib.request.urlopen(req, timeout=20) as resp:
        return json.loads(resp.read().decode("utf-8"))


# === TUNNEL MANAGER (CLOUDFLARED -> LOCALHOST.RUN -> SERVEO AUTO-FALLBACK) ===
cf_proc = None
cf_stop = threading.Event()


def _terminate_proc(proc):
    if proc is None:
        return
    try:
        proc.terminate()
        proc.wait(timeout=2)
    except Exception:
        try:
            proc.kill()
        except Exception:
            pass


def stop_cloudflared():
    global cf_proc
    cf_stop.set()
    _terminate_proc(cf_proc)
    cf_proc = None


atexit.register(stop_cloudflared)
atexit.register(release_all_held_inputs)


def kill_stale_helper_processes():
    """Terminate older tg_screen_helper / orphan cloudflared processes holding port 17890."""
    my_pid = os.getpid()
    ps_cmd = (
        f"$me={my_pid}; "
        "Get-CimInstance Win32_Process -Filter \"Name LIKE 'python%' OR Name='cloudflared.exe'\" -ErrorAction SilentlyContinue | "
        "Where-Object { $_.ProcessId -ne $me -and ($_.Name -eq 'cloudflared.exe' -or $_.CommandLine -match 'tg_screen_helper') } | "
        "ForEach-Object { Stop-Process -Id $_.ProcessId -Force -ErrorAction SilentlyContinue }"
    )
    try:
        subprocess.run(
            ["powershell", "-NoProfile", "-ExecutionPolicy", "Bypass", "-Command", ps_cmd],
            stdout=subprocess.DEVNULL,
            stderr=subprocess.DEVNULL,
            timeout=6,
            creationflags=getattr(subprocess, "CREATE_NO_WINDOW", 0),
        )
        time.sleep(0.5)
    except Exception:
        pass


def resolve_cloudflared_bin() -> str:
    if os.path.isfile(CLOUDFLARED_EXE):
        return CLOUDFLARED_EXE
    return shutil.which("cloudflared") or ""


def _probe_public_url(base_url: str, attempts: int = 3) -> bool:
    ua = "Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 Chrome/131.0.0.0 Safari/537.36"
    target = base_url.rstrip("/") + "/healthz"
    for idx in range(attempts):
        if cf_stop.is_set():
            return False
        try:
            req = urllib.request.Request(target, headers={"User-Agent": ua})
            with urllib.request.urlopen(req, timeout=5) as r:
                if r.status == 200 and b'"ok"' in r.read():
                    return True
        except Exception:
            pass
        if idx + 1 < attempts:
            time.sleep(1.2)
    return False


def _publish_tunnel_url(url: str, provider: str):
    with state_lock:
        prev = tunnel_state["public_url"]
        tunnel_state["public_url"] = url
        tunnel_state["status"] = f"online ({provider})"
        tunnel_state["last_error"] = ""
    if url != prev:
        print(f"[c4] Mini App HTTPS URL ({provider}): {url}/app", flush=True)
        threading.Thread(target=register_telegram_menu_button, daemon=True).start()


def _wait_and_hold_tunnel(proc, public_url: str, provider: str):
    _publish_tunnel_url(public_url, provider)
    last_probe = time.monotonic()
    while not cf_stop.is_set() and proc.poll() is None:
        time.sleep(1.0)
        if time.monotonic() - last_probe >= 30.0:
            last_probe = time.monotonic()
            if not _probe_public_url(public_url, attempts=2):
                print(f"[c4] {provider} health probe failed, reconnecting...", flush=True)
                _terminate_proc(proc)
                break


def _try_cloudflared(cf_bin: str) -> bool:
    global cf_proc
    if not cf_bin:
        return False
    print("[c4] Trying Cloudflare Tunnel...", flush=True)
    proc = subprocess.Popen(
        [cf_bin, "tunnel", "--url", f"http://{HOST}:{PORT}", "--no-autoupdate", "--protocol", "http2"],
        stdout=subprocess.PIPE,
        stderr=subprocess.STDOUT,
        text=True,
        encoding="utf-8",
        errors="replace",
        bufsize=1,
    )
    cf_proc = proc
    lines = []
    state = {"url": "", "registered": False, "tls_eof": False}

    def reader():
        for line in proc.stdout:
            lines.append(line)
            m = TRYCLOUDFLARE_RE.search(line)
            if m and not state["url"]:
                state["url"] = m.group(0)
            if "Registered tunnel connection" in line:
                state["registered"] = True
            if "TLS handshake with edge error" in line or "Unable to establish connection with Cloudflare edge" in line:
                state["tls_eof"] = True

    threading.Thread(target=reader, daemon=True).start()
    t0 = time.monotonic()
    while not cf_stop.is_set() and proc.poll() is None:
        if state["tls_eof"] and (time.monotonic() - t0) > 3.5:
            break
        if state["url"] and state["registered"]:
            if _probe_public_url(state["url"], attempts=3):
                _wait_and_hold_tunnel(proc, state["url"], "cloudflare")
                _terminate_proc(proc)
                return True
            break
        if (time.monotonic() - t0) > 10.0:
            break
        time.sleep(0.25)

    print("[c4] Cloudflare Tunnel unreachable/530 from this network, switching fallback...", flush=True)
    _terminate_proc(proc)
    if cf_proc is proc:
        cf_proc = None
    return False


def _try_ssh_tunnel(provider: str, cmd: list[str], parser) -> bool:
    global cf_proc
    ssh_bin = shutil.which("ssh")
    if not ssh_bin:
        return False
    print(f"[c4] Trying {provider} SSH HTTPS tunnel...", flush=True)
    proc = subprocess.Popen(
        [ssh_bin] + cmd,
        stdout=subprocess.PIPE,
        stderr=subprocess.STDOUT,
        stdin=subprocess.PIPE,
        text=True,
        encoding="utf-8",
        errors="replace",
        bufsize=1,
    )
    cf_proc = proc
    found = {"url": ""}

    def reader():
        for line in proc.stdout:
            u = parser(line)
            if u and not found["url"]:
                found["url"] = u

    threading.Thread(target=reader, daemon=True).start()
    t0 = time.monotonic()
    while not cf_stop.is_set() and proc.poll() is None:
        if found["url"]:
            if _probe_public_url(found["url"], attempts=3):
                _wait_and_hold_tunnel(proc, found["url"], provider)
                _terminate_proc(proc)
                return True
            break
        if (time.monotonic() - t0) > 12.0:
            break
        time.sleep(0.25)

    _terminate_proc(proc)
    if cf_proc is proc:
        cf_proc = None
    return False


def _parse_localhost_run(line: str) -> str:
    s = line.strip()
    if s.startswith("{"):
        try:
            d = json.loads(s)
            addr = (d.get("data") or {}).get("address") or d.get("address") or ""
            if addr and "lhr.life" in addr:
                return addr if addr.startswith("https://") else "https://" + addr
        except Exception:
            pass
    m = re.search(r"https://[a-z0-9-]+\.lhr\.life", line)
    return m.group(0) if m else ""


def _parse_serveo(line: str) -> str:
    m = re.search(r"https://[a-z0-9.-]+\.serveo(?:usercontent)?\.(?:net|com)", line)
    return m.group(0) if m else ""


def cloudflared_worker():
    cf_bin = resolve_cloudflared_bin()
    while not cf_stop.is_set():
        with state_lock:
            tunnel_state["status"] = "connecting"
            tunnel_state["public_url"] = ""
        try:
            if cf_bin and _try_cloudflared(cf_bin):
                continue
            if cf_stop.is_set():
                break
            lhr_args = [
                "-T", "-o", "StrictHostKeyChecking=no", "-o", "ConnectTimeout=8",
                "-o", "ServerAliveInterval=30", "-o", "ExitOnForwardFailure=yes",
                "-R", f"80:{HOST}:{PORT}", "nokey@localhost.run", "--", "--output", "json",
            ]
            if _try_ssh_tunnel("localhost.run", lhr_args, _parse_localhost_run):
                continue
            if cf_stop.is_set():
                break
            srv_args = [
                "-T", "-o", "StrictHostKeyChecking=no", "-o", "ConnectTimeout=8",
                "-o", "ServerAliveInterval=30", "-o", "ExitOnForwardFailure=yes",
                "-R", f"80:{HOST}:{PORT}", "serveo.net",
            ]
            if _try_ssh_tunnel("serveo.net", srv_args, _parse_serveo):
                continue
            with state_lock:
                tunnel_state["status"] = "error"
                tunnel_state["last_error"] = "all tunnels failed"
            print("[c4] All HTTPS tunnels failed, retrying in 5s...", flush=True)
        except Exception as e:
            with state_lock:
                tunnel_state["status"] = "error"
                tunnel_state["last_error"] = str(e)
            print(f"[c4] tunnel worker error: {e}", flush=True)
        if not cf_stop.is_set():
            time.sleep(5)


# === HTTP SERVER ===
class ScreenAndMiniAppHandler(http.server.BaseHTTPRequestHandler):
    protocol_version = "HTTP/1.1"

    def log_message(self, format, *args):
        pass

    def _is_direct_local(self) -> bool:
        if self.client_address[0] not in ("127.0.0.1", "::1"):
            return False
        for hdr in ("Cf-Ray", "CF-Connecting-IP", "X-Forwarded-For", "X-Forwarded-Host", "Forwarded", "X-Real-IP"):
            if self.headers.get(hdr):
                return False
        return True

    def _extract_sid(self, parsed) -> str:
        hdr = (self.headers.get("X-Session") or "").strip()
        if hdr:
            return hdr
        qs = urllib.parse.parse_qs(parsed.query)
        return ((qs.get("sid") or [""])[0]).strip()

    def _read_json_body(self) -> dict:
        length = int(self.headers.get("Content-Length", "0") or "0")
        raw = self.rfile.read(length) if length > 0 else b"{}"
        return json.loads(raw.decode("utf-8"))

    def _send_bytes(self, code: int, ctype: str, data: bytes):
        self.send_response(code)
        self.send_header("Content-Type", ctype)
        self.send_header("Content-Length", str(len(data)))
        self.send_header("Cache-Control", "no-store")
        self.end_headers()
        self.wfile.write(data)

    def _send_json(self, code: int, payload: dict):
        self._send_bytes(code, "application/json; charset=utf-8", json.dumps(payload).encode("utf-8"))

    def do_GET(self):
        parsed = urllib.parse.urlparse(self.path)
        path = parsed.path

        if path == "/healthz":
            self._send_json(200, {"ok": True})
            return

        if path == "/ping":
            if not self._is_direct_local():
                self._send_json(403, {"ok": False, "error": "local only"})
                return
            with state_lock:
                pub_url = tunnel_state["public_url"]
                t_status = tunnel_state["status"]
            self._send_json(200, {
                "ok": True,
                "service": "tg_screen_helper",
                "mini_app_url": (pub_url + "/app") if pub_url else "",
                "tunnel_status": t_status,
                "roblox_up": bool(find_roblox_hwnd()),
            })
            return

        if path == "/screen":
            if not self._is_direct_local():
                self._send_json(403, {"ok": False, "error": "local only"})
                return
            qs = urllib.parse.parse_qs(parsed.query)
            self._handle_screen(
                (qs.get("token") or [""])[0].strip(),
                (qs.get("chat_id") or [""])[0].strip(),
                (qs.get("caption") or [""])[0],
            )
            return

        if path in ("/", "/app"):
            if not os.path.isfile(WEBAPP_PATH):
                self._send_bytes(500, "text/plain; charset=utf-8", b"webapp.html missing")
                return
            with open(WEBAPP_PATH, "rb") as f:
                self._send_bytes(200, "text/html; charset=utf-8", f.read())
            return

        if path == "/api/state":
            if not verify_session_token(self._extract_sid(parsed)):
                self._send_json(401, {"ok": False, "error": "unauthorized"})
                return
            hwnd = find_roblox_hwnd()
            now = time.time()
            with state_lock:
                sync_age = round(now - hub_state["last_sync_at"], 1) if hub_state["last_sync_at"] > 0 else None
                resp = {
                    "ok": True,
                    "edition": hub_state["edition"],
                    "stats": hub_state["stats"],
                    "schema": hub_state["schema"],
                    "toggles": hub_state["toggles"],
                    "options": hub_state["options"],
                    "hub_connected": sync_age is not None and sync_age < 5.0,
                    "sync_age": sync_age,
                    "roblox_up": bool(hwnd),
                    "roblox_minimized": bool(hwnd and user32.IsIconic(hwnd)),
                }
            self._send_json(200, resp)
            return

        if path == "/api/frame.jpg":
            if not verify_session_token(self._extract_sid(parsed)):
                self._send_json(401, {"ok": False, "error": "unauthorized"})
                return
            qs = urllib.parse.parse_qs(parsed.query)
            max_w = int((qs.get("w") or ["960"])[0] or "960")
            q = int((qs.get("q") or ["68"])[0] or "68")
            try:
                jpeg, w, h = capture_roblox_jpeg(max_w=max_w, quality=q)
                self._send_bytes(200, "image/jpeg", jpeg)
            except Exception as e:
                self._send_json(503, {"ok": False, "error": str(e)})
            return

        if path == "/stream.mjpg":
            if not verify_session_token(self._extract_sid(parsed)):
                self._send_json(401, {"ok": False, "error": "unauthorized"})
                return
            qs = urllib.parse.parse_qs(parsed.query)
            max_w = int((qs.get("w") or ["960"])[0] or "960")
            q = int((qs.get("q") or ["65"])[0] or "65")
            fps = max(2, min(20, int((qs.get("fps") or ["12"])[0] or "12")))
            interval = 1.0 / fps

            self.send_response(200)
            self.send_header("Content-Type", "multipart/x-mixed-replace; boundary=frameboundary")
            self.send_header("Cache-Control", "no-store, no-cache")
            self.send_header("X-Accel-Buffering", "no")
            self.send_header("Connection", "close")
            self.end_headers()
            try:
                while not cf_stop.is_set():
                    t0 = time.monotonic()
                    try:
                        jpeg, _, _ = capture_roblox_jpeg(max_w=max_w, quality=q)
                    except Exception:
                        time.sleep(0.35)
                        continue
                    hdr = (
                        b"--frameboundary\r\n"
                        b"Content-Type: image/jpeg\r\n"
                        + f"Content-Length: {len(jpeg)}\r\n\r\n".encode("ascii")
                    )
                    self.wfile.write(hdr + jpeg + b"\r\n")
                    self.wfile.flush()
                    elapsed = time.monotonic() - t0
                    if elapsed < interval:
                        time.sleep(interval - elapsed)
            except Exception:
                pass
            return

        self._send_json(404, {"ok": False, "error": "not found"})

    def do_POST(self):
        parsed = urllib.parse.urlparse(self.path)
        path = parsed.path

        if path == "/screen":
            if not self._is_direct_local():
                self._send_json(403, {"ok": False, "error": "local only"})
                return
            try:
                data = self._read_json_body()
            except Exception as e:
                self._send_json(400, {"ok": False, "error": f"bad json: {e}"})
                return
            token = str(data.get("token", "")).strip()
            chat_id = str(data.get("chat_id", "")).strip()
            update_bot_credentials(token, chat_id)
            self._handle_screen(token, chat_id, str(data.get("caption", "")), data.get("reply_markup"))
            return

        if path == "/hub/sync":
            if not self._is_direct_local():
                self._send_json(403, {"ok": False, "error": "local only"})
                return
            try:
                data = self._read_json_body()
            except Exception as e:
                self._send_json(400, {"ok": False, "error": f"bad json: {e}"})
                return
            if data.get("token") and data.get("chat_id"):
                update_bot_credentials(data.get("token"), data.get("chat_id"))
            with state_lock:
                if data.get("edition"):
                    hub_state["edition"] = str(data["edition"])
                if isinstance(data.get("stats"), dict):
                    hub_state["stats"] = data["stats"]
                if isinstance(data.get("schema"), dict):
                    hub_state["schema"] = data["schema"]
                if isinstance(data.get("toggles"), dict):
                    hub_state["toggles"] = data["toggles"]
                if isinstance(data.get("options"), dict):
                    hub_state["options"] = data["options"]
                hub_state["last_sync_at"] = time.time()
                actions_out = list(pending_actions)
                pending_actions.clear()
                pub_url = tunnel_state["public_url"]
            self._send_json(200, {
                "ok": True,
                "mini_app_url": (pub_url + "/app") if pub_url else "",
                "actions": actions_out,
            })
            return

        if path == "/api/auth":
            try:
                data = self._read_json_body()
            except Exception as e:
                self._send_json(400, {"ok": False, "error": f"bad json: {e}"})
                return
            ok, res = verify_telegram_init_data(str(data.get("initData") or ""))
            if not ok:
                self._send_json(401, {"ok": False, "error": res})
                return
            self._send_json(200, {"ok": True, "sid": make_session_token(res)})
            return

        if path == "/api/action":
            if not verify_session_token(self._extract_sid(parsed)):
                self._send_json(401, {"ok": False, "error": "unauthorized"})
                return
            try:
                data = self._read_json_body()
            except Exception as e:
                self._send_json(400, {"ok": False, "error": f"bad json: {e}"})
                return
            act_type = str(data.get("type") or "")
            name = str(data.get("name") or "")
            val = data.get("value")
            if act_type not in ("toggle", "option", "button") or not name:
                self._send_json(400, {"ok": False, "error": "invalid action"})
                return
            item = {"id": uuid.uuid4().hex[:8], "type": act_type, "name": name, "value": val}
            with state_lock:
                if act_type == "toggle" and isinstance(hub_state["toggles"], dict):
                    hub_state["toggles"][name] = bool(val)
                elif act_type == "option" and isinstance(hub_state["options"], dict):
                    hub_state["options"][name] = val
                pending_actions.append(item)
                if len(pending_actions) > 64:
                    del pending_actions[: len(pending_actions) - 64]
            self._send_json(200, {"ok": True, "queued": item["id"]})
            return

        if path == "/api/input":
            if not verify_session_token(self._extract_sid(parsed)):
                self._send_json(401, {"ok": False, "error": "unauthorized"})
                return
            try:
                data = self._read_json_body()
            except Exception as e:
                self._send_json(400, {"ok": False, "error": f"bad json: {e}"})
                return
            ok, msg = handle_roblox_input(data)
            self._send_json(200 if ok else 409, {"ok": ok, "message": msg})
            return

        self._send_json(404, {"ok": False, "error": "not found"})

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


class SingleInstanceHTTPServer(http.server.ThreadingHTTPServer):
    allow_reuse_address = True


def _acquire_instance_mutex():
    return ctypes.windll.kernel32.CreateMutexW(None, True, "Local\\PuzishHubTgScreenHelper")


def _bind_server_with_retry():
    last_err = None
    for _ in range(15):
        try:
            return SingleInstanceHTTPServer((HOST, PORT), ScreenAndMiniAppHandler)
        except OSError as e:
            last_err = e
            time.sleep(0.4)
    raise last_err


if __name__ == "__main__":
    kill_stale_helper_processes()
    _instance_mutex = _acquire_instance_mutex()
    load_initial_tg_config()
    threading.Thread(target=safety_watchdog, daemon=True).start()
    threading.Thread(target=cloudflared_worker, daemon=True).start()
    server = _bind_server_with_retry()
    print(f"[c4] Puzish Hub TG MiniApp Helper listening on http://{HOST}:{PORT}", flush=True)
    try:
        server.serve_forever()
    except KeyboardInterrupt:
        pass
    finally:
        stop_cloudflared()
        release_all_held_inputs()
