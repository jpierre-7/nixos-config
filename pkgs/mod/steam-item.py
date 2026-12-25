"""steam-item LIBSTEAM_API APP ITEM UPDATED

Has the running Steam client subscribe to Workshop item ITEM of game APP,
waits until its copy is at least as new as UPDATED (the web API's
time_updated), then prints the folder it's in. Steam does it as the account
it is signed in to, so no login passes through here.
"""
import ctypes
import os
import sys
import time

INSTALLED = 4
SUBSCRIBED = 1
SUBSCRIBE_RESULT = 1313
# Its struct on Linux: an int32 EResult and a uint64 item, packed to 4 bytes.
SUBSCRIBE_RESULT_SIZE = 12
STALL = 120
RETRY = 30


def die(msg):
    sys.exit(f"steam-item: {msg}")


def declare(lib):
    ptr, u64, u32 = ctypes.c_void_p, ctypes.c_uint64, ctypes.c_uint32
    flag, ref = ctypes.c_bool, ctypes.POINTER
    ugc, utils = "SteamAPI_ISteamUGC_", "SteamAPI_ISteamUtils_"
    for name, res, args in [
        ("SteamAPI_Init", flag, []),
        ("SteamAPI_Shutdown", None, []),
        ("SteamAPI_RunCallbacks", None, []),
        ("SteamAPI_SteamUGC_v016", ptr, []),
        ("SteamAPI_SteamUtils_v010", ptr, []),
        (ugc + "SubscribeItem", u64, [ptr, u64]),
        (ugc + "GetItemState", u32, [ptr, u64]),
        (ugc + "DownloadItem", flag, [ptr, u64, flag]),
        (ugc + "GetItemInstallInfo", flag,
         [ptr, u64, ref(u64), ctypes.c_char_p, u32, ref(u32)]),
        (ugc + "GetItemDownloadInfo", flag,
         [ptr, u64, ref(u64), ref(u64)]),
        (utils + "IsAPICallCompleted", flag, [ptr, u64, ref(flag)]),
        (utils + "GetAPICallResult", flag,
         [ptr, u64, ptr, ctypes.c_int, ctypes.c_int, ref(flag)]),
    ]:
        fn = getattr(lib, name)
        fn.restype, fn.argtypes = res, args


def subscribe(lib, ugc, item):
    utils = lib.SteamAPI_SteamUtils_v010()
    call = lib.SteamAPI_ISteamUGC_SubscribeItem(ugc, item)
    failed = ctypes.c_bool()
    deadline = time.monotonic() + STALL
    while not lib.SteamAPI_ISteamUtils_IsAPICallCompleted(
            utils, call, failed):
        if time.monotonic() > deadline:
            die("Steam didn't answer the subscribe request")
        time.sleep(0.1)
    res = ctypes.create_string_buffer(SUBSCRIBE_RESULT_SIZE)
    got = lib.SteamAPI_ISteamUtils_GetAPICallResult(
        utils, call, res, len(res), SUBSCRIBE_RESULT, failed)
    code = int.from_bytes(res.raw[:4], "little", signed=True)
    if not got or failed.value or code != 1:
        die(f"Steam refused to subscribe to {item} (EResult {code})")
    print(f"steam-item: subscribed to {item}", file=sys.stderr)


def installed(lib, ugc, item):
    """The folder and update time of Steam's copy, or None without one."""
    if not lib.SteamAPI_ISteamUGC_GetItemState(ugc, item) & INSTALLED:
        return None
    size, stamp = ctypes.c_uint64(), ctypes.c_uint32()
    folder = ctypes.create_string_buffer(4096)
    if not lib.SteamAPI_ISteamUGC_GetItemInstallInfo(
            ugc, item, size, folder, len(folder), stamp):
        return None
    return os.fsdecode(folder.value), stamp.value


def download(lib, ugc, item, updated):
    done, total = ctypes.c_uint64(), ctypes.c_uint64()
    seen, asked = 0, None
    moved = time.monotonic()
    while True:
        lib.SteamAPI_RunCallbacks()
        have = installed(lib, ugc, item)
        if have and have[1] >= updated:
            return have[0]
        now = time.monotonic()
        # The client checks for item updates about once a day, so ask for this.
        if asked is None or now - asked > RETRY:
            lib.SteamAPI_ISteamUGC_DownloadItem(ugc, item, True)
            asked = now
        lib.SteamAPI_ISteamUGC_GetItemDownloadInfo(ugc, item, done, total)
        if done.value != seen:
            seen, moved = done.value, now
        if now - moved > STALL:
            die(f"Steam's download of {item} stalled at "
                f"{done.value}/{total.value} bytes; its copy: {have}")
        time.sleep(0.25)


def main():
    if len(sys.argv) != 5:
        sys.exit(__doc__)
    path, app = sys.argv[1:3]
    item, updated = int(sys.argv[3]), int(sys.argv[4])
    # Steam's libraries log to stdout, which is for the folder alone.
    out = os.fdopen(os.dup(1), "w")
    os.dup2(2, 1)
    os.environ["SteamAppId"] = os.environ["SteamGameId"] = app
    lib = ctypes.CDLL(path)
    declare(lib)
    if not lib.SteamAPI_Init():
        die(f"can't reach Steam as app {app}: it must be running, signed in "
            "to an account that owns the game")
    try:
        ugc = lib.SteamAPI_SteamUGC_v016()
        if not ugc:
            die("Steam gave no Workshop interface")
        state = lib.SteamAPI_ISteamUGC_GetItemState(ugc, item)
        if not state & SUBSCRIBED:
            subscribe(lib, ugc, item)
        folder = download(lib, ugc, item, updated)
    finally:
        lib.SteamAPI_Shutdown()
    if not os.path.isdir(folder):
        die(f"{folder} isn't a folder (a legacy item?)")
    print(folder, file=out)


main()
