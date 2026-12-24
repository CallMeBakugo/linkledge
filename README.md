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

## Filing inbox

Open **Filing inbox** in the sidebar. Select bookmarks from **Unorganized collection**, **Untagged bookmarks**, or **Current library results**. The last option respects the collection, tag, and search you used in the library. Choose **Suggest filing** to start reviewing the selected links in order.

Compare the current collection and tags with the proposal. Adjust the destination or tags and choose **Accept and continue** to save that bookmark. **Skip** leaves it alone. Closing the inbox retains changes already accepted. The inbox preserves the title and description. Archived excerpts are optional.

## Search archives

**Search archives → Keywords** searches the complete text of readable articles and saved webpages. Results include a matching passage. Select one to open the saved copy at that location. The first search retrieves articles from Linkwarden and displays results as they arrive. Later searches reuse the session’s in-memory index. Refreshing the library or disconnecting clears the index.

For **Local semantic** search, use **Find models** to select an embedding model from LM Studio or enter its identifier. This mode sends the query and saved passages to the configured loopback model server, compares their embedding vectors, and ranks up to 30 bookmarks by their closest passages. It works without a Linkwarden Meilisearch installation. Image-only and PDF-only bookmarks are available in the reader. Archive search currently indexes the readable and webpage formats.

## Read a saved copy

Select a bookmark and choose **Read saved copy** beside the original-link controls. The format picker lists the copies Linkwarden reports as available. Readable articles and saved HTML are displayed as themed, numbered text passages. Saved PDFs have page controls and screenshots open inside the app. Closing the reader releases its temporary PDF or image file.

Choose **Summarize** on a text copy to send the archived passages to the configured chat model. Longer articles are processed in sections. Each displayed point includes a quotation checked against its numbered passage. Select the point to jump to that passage and inspect the source.

## Run or install

On Arch Linux, the build requires `qt6-base`, `qt6-declarative`, `qt6-svg`, `qtkeychain-qt6`, the Qt Quick PDF module (provided by `qt6-webengine` on Arch), `gcc`, and `make`. Install `qt6-wayland` for Wayland. **Open original** launches `/usr/bin/brave-origin` for plain web addresses. For URLs containing a query or fragment, **Select URL** highlights the address for manual copying so those values stay out of browser process arguments. Linkledge follows the active Omarchy accent and corner radius, and ships English and Danish interface text.

```sh
bin/build
./build/linkledge
```

`bin/package` produces the Arch package in `build/`. `bin/install` builds it and installs it with pacman. For public downloads, use `bin/package-release`. It creates an unsigned package in `build/release/` without the build machine’s software inventory or local paths from `.BUILDINFO`. On other Linux distributions, use the equivalent Qt 6 and QtKeychain development packages and run `bin/build`.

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

`bin/test` uses Qt Test, Python 3, and a disposable loopback HTTPS fixture. It exercises the real Qt interface, cursor pagination, search, bookmark creation, editing, tag removal, collection moves, conflict detection, model discovery, suggestion review, and delete confirmation. For an additional live inference test, set `LINKLEDGE_TEST_LOCAL_MODEL` to a model identifier available from LM Studio at the default loopback address. The tests also exercise batch filing, keyword and semantic retrieval, citation navigation, and the native PDF and image views. Set `LINKLEDGE_TEST_EMBEDDING` alongside the live chat model to test local embedding retrieval. The live test uses synthetic bookmark data.

[Linkwarden API reference](https://docs.linkwarden.app/api/search-links) · [LM Studio compatibility endpoints](https://lmstudio.ai/docs/developer/openai-compat)
