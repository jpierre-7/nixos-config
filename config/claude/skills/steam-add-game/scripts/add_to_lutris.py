"""Add a Lutris entry that starts a non-Steam game through its Steam shortcut.

Steam stays the one launcher, so Proton, the prefix and the saves are Steam's.
Lutris must have been opened once (it creates pga.db).
Run: python3 -I add_to_lutris.py --name NAME --appid APPID --dir GAME_DIR
APPID is the shortcut appid that add_to_steam.py prints.
Re-running with the same --name updates the entry.
"""
import argparse, json, os, re, shutil, sqlite3, tempfile, time, unicodedata

STEAM = "/run/current-system/sw/bin/steam"  # programs.steam (modules/nixos/steam.nix)


def slugify(name):
    # Same steps as lutris.util.strings.slugify, so Lutris matches its own slug.
    s = unicodedata.normalize("NFD", name).encode("ascii", "ignore").decode()
    s = re.sub(r"[^\w\s-]", "", s).strip().lower()
    return re.sub(r"[-\s]+", "-", s)


def add(name, appid, game_dir, data):
    db = f"{data}/pga.db"
    if not os.path.exists(db):
        raise SystemExit(f"{db} missing: open Lutris once first")
    slug = slugify(name)
    # Steam's 64-bit game id for a shortcut: appid in the high half, 0x02000000 marks "non-Steam".
    url = f"steam://rungameid/{(appid << 32) | 0x02000000}"
    con = sqlite3.connect(db)
    with con:
        row = con.execute(
            "select id, configpath from games where slug=? and runner='linux' and installed=1", (slug,)
        ).fetchone()
        configpath = row[1] if row else f"{slug}-{int(time.time())}"
        os.makedirs(f"{data}/games", exist_ok=True)
        # JSON strings are valid YAML, so no YAML library is needed.
        with open(f"{data}/games/{configpath}.yml", "w") as f:
            f.write(f"game:\n  exe: {json.dumps(STEAM)}\n  args: {json.dumps(url)}\n"
                    f"  working_dir: {json.dumps(game_dir)}\nlinux: {{}}\nsystem: {{}}\n")
        fields = dict(name=name, sortname="", slug=slug, runner="linux", platform="Linux",
                      directory=game_dir, installed=1, configpath=configpath)
        if row:
            con.execute(f"update games set {', '.join(k + '=?' for k in fields)} where id=?",
                        (*fields.values(), row[0]))
        else:
            fields.update(installed_at=int(time.time()), playtime=0)
            con.execute(f"insert into games ({', '.join(fields)}) values ({', '.join('?' * len(fields))})",
                        tuple(fields.values()))
    con.close()
    return slug, url


def selftest():
    data = tempfile.mkdtemp()
    try:
        con = sqlite3.connect(f"{data}/pga.db")
        con.execute("create table games (id INTEGER PRIMARY KEY, name TEXT, sortname TEXT, slug TEXT, "
                    "platform TEXT, runner TEXT, directory TEXT, installed INTEGER, installed_at INTEGER, "
                    "configpath TEXT, playtime REAL)")
        con.commit()
        con.close()
        slug, url = add("Subnautica 2™", 3691136271, "/g/A", data)
        add("Subnautica 2™", 3691136271, "/g/B", data)  # moved: same row, new dir
        assert slug == "subnautica-2" and url == "steam://rungameid/15853309569057947648"
        rows = sqlite3.connect(f"{data}/pga.db").execute("select directory, configpath from games").fetchall()
        assert len(rows) == 1 and rows[0][0] == "/g/B"
        with open(f"{data}/games/{rows[0][1]}.yml") as f:
            assert url in f.read()
        print("selftest ok")
    finally:
        shutil.rmtree(data)


if __name__ == "__main__":
    p = argparse.ArgumentParser()
    p.add_argument("--name")
    p.add_argument("--appid", type=int)
    p.add_argument("--dir")
    p.add_argument("--lutris-data", default=os.path.expanduser("~/.local/share/lutris"))
    p.add_argument("--selftest", action="store_true")
    a = p.parse_args()
    if a.selftest:
        selftest()
    else:
        if not (a.name and a.appid and a.dir):
            p.error("--name, --appid and --dir are required")
        slug, url = add(a.name, a.appid, os.path.abspath(a.dir), a.lutris_data)
        print(f"ok {slug} -> {url}")
