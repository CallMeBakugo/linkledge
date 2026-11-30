# Linkledge

![Linkledge browsing a sample library](library.png)

Linkledge is a native Qt Quick desktop client for Linkwarden. Search by title, URL, description, collection, or tag. Create collections, move bookmarks between them, edit descriptions, add or remove tags, and delete bookmarks with confirmation. Select a tag in the details panel to see related bookmarks.

Choose **Appearance** on the connection screen or in the library sidebar to switch between Olive, Dark, Light, and OLED Black. The compact library toolbar has an appearance button. The selected theme applies immediately and is remembered on this device.

## Connect

Enter the base URL of your Linkwarden instance and an access token from its account settings. Use the final server URL, including any deployment subpath. Select **Remember in desktop keyring** for automatic sign-in. With that option cleared, the token lasts for the current session. **Connection → Disconnect** forgets the saved token.

The client uses Linkwarden’s v1 collections, search, and links endpoints. It displays the first page as soon as it arrives and builds a searchable index in memory from all pages. Search works across that index, including multiple words in different fields. Refresh pulls changes made by other clients. Editing checks the current server version of the bookmark before writing. Linkwarden applies the permissions of the supplied token.

## Organize with LM Studio

1. Start the local server in LM Studio’s **Developer** tab. The default address is `http://127.0.0.1:1234/v1`.
2. Open **LM Studio** in the Linkledge sidebar. Choose **Find models**, select a chat model, and choose **Save model**. You can also enter the model identifier directly. A model API token, if entered, lasts for the current session.
3. Add or edit a bookmark and choose **Suggest details**. For a saved bookmark, **Include archived page text** can include the first 6,000 characters of text that Linkwarden has extracted.
4. Review the proposed description, tags, and collection. **Use suggestions** puts them in the editor, retaining existing tags. Adjust the fields and choose **Save bookmark** to write to Linkwarden.

Each suggestion sends the chosen bookmark’s URL, title, description, and tags, available collection names, and up to 150 existing tag names to the configured model server. The app requests an archived excerpt only when selected. When no archive text exists, it uses the supplied bookmark details. Model discovery uses `GET /v1/models`, and suggestions use `POST /v1/chat/completions`. For a server on another machine, set its address explicitly. The Linkwarden token is used exclusively with the configured Linkwarden instance.

## Run or install

On Arch Linux, the build requires `qt6-base`, `qt6-declarative`, `qt6-svg`, `qtkeychain-qt6`, `gcc`, and `make`. Install `qt6-wayland` for Wayland. Opening bookmark URLs launches `/usr/bin/brave-origin`. Linkledge follows the active Omarchy accent and corner radius, and ships English and Danish interface text.

```sh
bin/build
./build/linkledge
```

`bin/package` produces the Arch package in `build/`. `bin/install` builds it and installs it with pacman. On other Linux distributions, use the equivalent Qt 6 and QtKeychain development packages and run `bin/build`.

## Keyboard

| Shortcut | Action |
| --- | --- |
| Ctrl+K or Ctrl+F | Focus search |
| Ctrl+N | Add a bookmark |
| Ctrl+E | Edit the selected bookmark |
| Ctrl+R | Refresh from Linkwarden |
| Down from search | Focus the results |
| Up / Down in the list | Select a bookmark |
| Enter or Space in the list | Show details |
| Delete in the list | Review bookmark removal |
| Ctrl+, | Open connection settings |
| ? | Show shortcuts outside search |
| Ctrl+Q | Quit |

## Verification

`bin/test` uses Qt Test, Python 3, and a disposable loopback HTTP fixture. It exercises the real Qt interface, cursor pagination, search, bookmark creation, editing, tag removal, collection moves, conflict detection, model discovery, suggestion review, and delete confirmation. For an additional live inference test, set `LINKLEDGE_TEST_LOCAL_MODEL` to a model identifier available from LM Studio at the default loopback address. The live test uses synthetic bookmark data.

[Linkwarden API reference](https://docs.linkwarden.app/api/search-links) · [LM Studio compatibility endpoints](https://lmstudio.ai/docs/developer/openai-compat)
