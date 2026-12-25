# The pick page

A private artifact where the user chooses from a broad search: picture cards, the starter set
already on, Yes / Later / No and a note on each. The page is
[`pick-page/index.html`](pick-page/index.html), the same for every game; you write its data.

1. In a scratchpad folder, copy `index.html` and set its `<title>` to "<Game> mod picks".
2. **Pictures**: the `picture` URL `mod info` prints. The page can't load remote images,
   so save each as `img/<id>.jpg`, at most 640 px
   (`magick <in> -resize '640x640>' -flatten -quality 82`; name the format,
   as `png:<file>`, when the download has no extension). Look at them once in a montage.
3. **`mods.json`**:

   ```json
   {"title": "", "intro": "", "theme": {"lead": "#39452c", "accent": "#d9a514"},
    "groups": [{"title": "Starter set", "note": "", "choices": [["yes","Keep"],["no","Remove"]],
      "mods": [{"id": "", "name": "", "img": "img/<id>.jpg", "line": "", "modes": "",
        "label": "tested|claims|predates", "labelNote": "", "start": "yes|later|no",
        "detail": "", "page": "https://…", "video": "https://…", "permanent": "", "caution": "",
        "requires": ["<id>"], "conflicts": {"<id>": "why"}}]}],
    "dropped": [{"name": "", "why": ""}]}
   ```

   - `id` has letters, digits and hyphens only. `lead` is a dark colour from the game, since
     white text sits on it; `accent` is a light one, since dark text does.
   - `choices` is for a group that isn't Yes / Later / No, such as mods already installed.
     `video`, `permanent`, `caution`, `requires` and `conflicts` are optional.
   - Groups, in order: **Starter set** (`start: yes`), extras grouped by what they do for the
     player ("less base chores"), then what is already installed.
   - `line` is what changes for the player, in one plain sentence. Loader, file type and
     evidence go in `detail`.
4. Serve the folder on 127.0.0.1 and screenshot it with headless chromium before it goes up.
5. Create it with the `claude-artifacts` server's `publish_files` (pages guide first), then
   `declare_capabilities` with `{"db": {}}`. Give the user the link and put it in the notes.
6. When they say they're done, `db_list` the `picks` collection: `picks/<id>` is
   `{choice, note}`, and a card with no document keeps its `start`. Say the picks back in one
   line before installing. A page that couldn't save has a Copy picks button, whose text they
   paste in chat.
