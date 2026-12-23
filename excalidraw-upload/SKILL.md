---
name: excalidraw-upload
description: Use when the user wants a local .excalidraw file in their Excalidraw+ workspace - upload, push, publish, import or sync a diagram, update a scene that is already there, or get a shareable Excalidraw+ link for one. Also use after generating an .excalidraw file when the user asks to put it in Excalidraw+.
---

# Upload to Excalidraw+

Uses the official CLI, [`@excalidraw/cli`](https://plus.excalidraw.com/docs/cli). It reads the file from disk, so the drawing never has to pass through the conversation. Run `excalidraw`, or `npx -y @excalidraw/cli` if it is not on the PATH (Node 22+).

Two defaults: **every upload creates a new scene**, and **scenes stay unshared**. Overwriting or sharing needs the user to ask for it. If they mention sending the diagram to someone, upload it unshared and offer a read-only link.

## Upload a new scene

1. **Login:** `excalidraw whoami`. If it fails, ask the user to run `excalidraw login` in their own terminal and stop until they confirm. Never ask for an API key in chat. Tell the user which workspace it reports.
2. **Check the file:** `excalidraw check <file>`. Stop if the file is invalid. Report layout issues, including warnings (which still exit 0), and let the user decide whether to fix them first. `check` and `render` need Chrome, Chromium, Edge or Firefox installed.
3. **Pick the collection:** use the one the user named, resolving its ID with `excalidraw collections list --all --output table`. If they named none, show the list and ask. "Private" or "personal space" is `--collection-id private`.
4. **Look for a duplicate:** `excalidraw scenes list --collection-id <collectionId> --all --output table`. If a scene there already has that name, ask whether to update that scene or create a new one.
5. **Create** from a copy with upgraded arrow bindings. The API rejects the older format that files from the open source Excalidraw library can contain, and `check` does not catch it:

   ```bash
   jq -f <skill dir>/scripts/upgrade-bindings.jq <file> > <tmpdir>/upload.excalidraw
   excalidraw scenes create --name "<title>" --collection-id <collectionId> --file <tmpdir>/upload.excalidraw
   ```

   Unless the user gave a name, use the filename without its extension or date prefix.
6. **Verify:** `excalidraw scenes render <sceneId> --out <tmpdir>/uploaded.png`, then look at the image.
7. **Report:** scene name, collection, that it is not shared, and its URL if the CLI returned one. Do not construct a URL from the ID.

## Update an existing scene

Only when the user asks for it. "Push it again" counts. A teammate may have edited the scene since the last upload.

1. Do the login, file check and binding upgrade above, then find the scene ID with `scenes list --collection-id <collectionId> --all`. Ask which collection if you do not know it, and which scene if several match.
2. Back it up: `excalidraw scenes content get <sceneId> --out ~/.cache/excalidraw-upload/<sceneId>-<timestamp>.json` (create the folder first).
3. List what overwriting would lose:

   ```bash
   jq -r --slurpfile local <file> -f <skill dir>/scripts/remote-changes.jq <backup>
   ```

   If it prints anything, tell the user and ask: overwrite, or create a new scene. It cannot detect a teammate's edit to an element that was also edited locally as often or more.
4. Overwrite with the upgraded copy: `excalidraw scenes content put <sceneId> --file <tmpdir>/upload.excalidraw > /dev/null`.
5. Verify as above, and report the backup path. Existing links show the new content immediately, so mention any that `scenes get` or `scenes readonly-links list` returns.

## Share a scene

Only when the user asks for a link. Anyone holding the link can open the scene without signing in.

| Need | Command |
| --- | --- |
| View only (default choice, e.g. for a customer) | `excalidraw scenes readonly-links create <sceneId> --name "<audience>"` |
| View and comment, no sign-in | `excalidraw scenes share <sceneId> --access view` |
| Edit and comment, no sign-in | `excalidraw scenes share <sceneId> --access edit` |
| Turn a read-only link off (reversible) | `excalidraw scenes readonly-links update <sceneId> <linkId> --status inactive` |
| Turn the public link off | `excalidraw scenes share <sceneId> --access none` |

## Gotchas

- `list` commands return 5 items unless you pass `--all`. Always scope `scenes list` with `--collection-id`: a shared workspace can hold thousands of scenes, which is slow to page through.
- `scenes share --access view` also lets link holders read and write comments. Use a read-only link when that is not wanted.
- If `scenes create` fails with "was created, but writing its content failed", an empty scene exists. Fix the file and use `content put` on the ID in that message. Running `create` again leaves the empty one behind.
- `content put` removes everything that is not in the file and reloads connected editors.
- `content patch` skips elements whose `version` is not higher than the remote one and never removes missing ones, so it is not a way to sync a whole file.
- HTTP 401 or 403: run `whoami` to see which workspace and credential are in use. `EXCALIDRAW_API_KEY` overrides the saved login. A 403 when sharing can mean an admin disabled sharing.
- A workspace API key cannot use `private`. It needs a real collection ID.
