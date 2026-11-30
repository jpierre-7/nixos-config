# Keeps bookmarks from being lost when qutebrowser is open on both machines.
# Syncthing syncs bookmarks/urls (README, Syncthing pairing), but qutebrowser
# reads the file only at startup and writes its whole list on each save, so
# the second machine to save would drop the first one's new bookmarks. Here a
# save rereads the file and applies only this instance's own adds, edits and
# deletes since its last load or save.
#
# Run directly (python3 bookmarksync.py) for the self-check; the `bookmarksync`
# check in flake.nix does that.


def merge(base, mine, disk):
    """Three-way merge of url -> title maps: the result is disk plus my changes since base."""
    if base and not disk:
        # An empty file while this instance had bookmarks is a bad sync (a new
        # machine's empty file winning), not a delete-all: keep this list.
        return dict(mine)
    result = dict(disk)
    for url in base.keys() - mine.keys():
        result.pop(url, None)
    for url, title in mine.items():
        if base.get(url) != title:
            result[url] = title
    return result


if __name__ == "__main__":
    base = {"a": "A", "b": "B", "c": "C"}
    # Other machine added d and deleted c; this one added e, deleted b, renamed a.
    mine = {"a": "A2", "c": "C", "e": "E"}
    disk = {"a": "A", "b": "B", "d": "D"}
    assert merge(base, mine, disk) == {"a": "A2", "d": "D", "e": "E"}
    assert merge(base, base, disk) == disk
    assert merge(base, mine, {}) == mine
    assert merge({}, {"x": "X"}, {}) == {"x": "X"}
    print("bookmarksync: ok")
else:
    from qutebrowser.browser import urlmarks

    _cls = urlmarks.BookmarkManager
    # :config-source runs this again; wrap only once.
    if not getattr(_cls, "_bookmarksync", False):
        _cls._bookmarksync = True
        _reload, _save = _cls.reload, _cls.save

        def reload(self):
            _reload(self)
            self._synced = dict(self.marks)

        def save(self):
            mine = dict(self.marks)
            _reload(self)  # self.marks is now the file on disk
            merged = merge(self._synced, mine, dict(self.marks))
            self.marks.clear()
            self.marks.update(merged)
            _save(self)
            self._synced = merged

        _cls.reload, _cls.save = reload, save
