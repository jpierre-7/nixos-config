"""Add a Windows .exe to Steam as a non-Steam game and force a Proton version.

Steam must be closed: it rewrites both files on exit.
Run: nix shell --impure --expr 'with import <nixpkgs> {}; python3.withPackages (p: [p.vdf])' \
       -c python3 -I add_to_steam.py EXE --name NAME
Re-running with the same --name updates the path and keeps the appid
(so the Proton prefix in steamapps/compatdata/<appid> stays valid).
"""
import argparse, glob, os, shutil, subprocess, tempfile, zlib
import vdf


def add(exe, name, root, user=None, tool="proton_experimental"):
    exe = os.path.abspath(exe)
    users = [os.path.basename(p) for p in glob.glob(f"{root}/userdata/[0-9]*") if os.path.basename(p) != "0"]
    if user is None:
        if len(users) != 1:
            raise SystemExit(f"pick a Steam user with --user, found: {users}")
        user = users[0]
    shortcuts = f"{root}/userdata/{user}/config/shortcuts.vdf"
    config = f"{root}/config/config.vdf"

    data = {"shortcuts": {}}
    if os.path.exists(shortcuts):
        with open(shortcuts, "rb") as f:
            data = vdf.binary_load(f)
    sc = data.setdefault("shortcuts", {})
    quoted = f'"{exe}"'
    entry = next((v for v in sc.values() if v.get("AppName") == name), None)
    if entry is None:
        # Same formula Steam uses for non-Steam games; stored as signed int32.
        appid = zlib.crc32((quoted + name).encode()) | 0x80000000
        entry = {
            "appid": appid - (1 << 32), "AppName": name, "icon": "", "ShortcutPath": "",
            "LaunchOptions": "", "IsHidden": 0, "AllowDesktopConfig": 1, "AllowOverlay": 1,
            "OpenVR": 0, "Devkit": 0, "DevkitGameID": "", "DevkitOverrideAppID": 0,
            "LastPlayTime": 0, "FlatpakAppID": "", "tags": {},
        }
        sc[str(max((int(k) for k in sc), default=-1) + 1)] = entry
    entry["Exe"] = quoted
    entry["StartDir"] = f'"{os.path.dirname(exe)}/"'
    appid = entry["appid"] & 0xFFFFFFFF
    os.makedirs(os.path.dirname(shortcuts), exist_ok=True)
    with open(shortcuts, "wb") as f:
        vdf.binary_dump(data, f)

    shutil.copy2(config, config + ".bak")  # Steam's whole client config: keep a way back
    with open(config) as f:
        cfg = vdf.load(f, mapper=vdf.VDFDict)
    s = cfg["InstallConfigStore"]["Software"]["Valve"]["Steam"]
    if "CompatToolMapping" not in s:
        s["CompatToolMapping"] = vdf.VDFDict()
    m = s["CompatToolMapping"]
    if str(appid) in m:
        del m[str(appid)]
    m[str(appid)] = {"name": tool, "config": "", "priority": "250"}
    with open(config, "w") as f:
        vdf.dump(cfg, f, pretty=True)
    return appid, shortcuts


def selftest():
    root = tempfile.mkdtemp()
    try:
        os.makedirs(f"{root}/userdata/42/config")
        os.makedirs(f"{root}/config")
        with open(f"{root}/config/config.vdf", "w") as f:
            f.write('"InstallConfigStore"\n{\n"Software"\n{\n"Valve"\n{\n"Steam"\n{\n"x"\t"1"\n}\n}\n}\n}\n')
        a1, sc = add("/g/A/a.exe", "Game", root)
        a2, _ = add("/g/B/a.exe", "Game", root)  # moved: same appid, new path
        add("/g/C/c.exe", "Other", root)
        with open(sc, "rb") as f:
            entries = vdf.binary_load(f)["shortcuts"]
        assert a1 == a2 and len(entries) == 2
        assert entries["0"]["Exe"] == '"/g/B/a.exe"'
        with open(f"{root}/config/config.vdf") as f:
            m = vdf.load(f)["InstallConfigStore"]["Software"]["Valve"]["Steam"]["CompatToolMapping"]
        assert m[str(a1)]["name"] == "proton_experimental" and len(m) == 2
        print("selftest ok")
    finally:
        shutil.rmtree(root)


if __name__ == "__main__":
    p = argparse.ArgumentParser()
    p.add_argument("exe", nargs="?")
    p.add_argument("--name")
    p.add_argument("--steam-root", default=os.path.expanduser("~/.local/share/Steam"))
    p.add_argument("--user")
    p.add_argument("--tool", default="proton_experimental")
    p.add_argument("--selftest", action="store_true")
    a = p.parse_args()
    if a.selftest:
        selftest()
    else:
        if not (a.exe and a.name):
            p.error("EXE and --name are required")
        # Steam rewrites both files on exit, which would drop these changes.
        if subprocess.run(["pgrep", "-x", "steam"], capture_output=True).returncode == 0:
            raise SystemExit("Steam is running: close it first (steam -shutdown)")
        appid, sc = add(a.exe, a.name, a.steam_root, a.user, a.tool)
        print(f"ok appid {appid} -> {sc}")
