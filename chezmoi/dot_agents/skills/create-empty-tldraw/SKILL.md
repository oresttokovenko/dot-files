---
name: create-empty-tldraw
description: Create an empty tldraw canvas file from scratch — the minimum flat-JSON TldrawFile (document + page records plus the current schema) that tldraw Desktop opens as a blank board. Use when the user wants to start, seed, or fill an empty .tldraw or .tldr file, replace a zero-byte .tldraw file, generate the minimal TldrawFile JSON, or asks what the minimum JSON for a new tldraw document is.
---

# Create an empty tldraw file

Writes a valid flat-JSON `TldrawFile` so tldraw Desktop (or `parseTldrawJsonFile`)
opens it as a blank board. Pulls the schema from the running app, so it always
matches the installed tldraw version — never type the schema from memory.

## Run it

```bash
node ~/.agents/skills/create-empty-tldraw/scripts/create-empty-tldraw.mjs <path.tldraw> ["Document name"]
```

- `Document name` defaults to the file basename without `.tldraw`.
- The script needs tldraw Desktop running with at least one board open (it reads
  `createTLSchema().serialize()` from the live app over the local server on
  port 7236, token in `~/Library/Application Support/tldraw/server.json`).
- It refuses to overwrite a non-empty file unless `--force` is passed.
- It validates the result read-only against the live schema before reporting
  success.

## What gets written

```json
{
  "tldrawFileFormatVersion": 1,
  "schema": { "schemaVersion": 2, "sequences": { "...": 1 } },
  "records": [
    { "id": "document:document", "typeName": "document", "gridSize": 10, "name": "<Document name>", "meta": {} },
    { "id": "page:page", "typeName": "page", "name": "Page 1", "index": "a1", "meta": {} }
  ]
}
```

These two records are the app's own blank-board pair (`createBlankDocumentSnapshot`).

## Rules and gotchas

- **`records: []` is not enough.** tldraw Desktop throws
  "This is not a valid tldraw file (no document record)" when the `document:document`
  record is missing. Always include the document and one page.
- **Schema must be current.** A wrong or stale `sequences` block makes the app's
  migration run or fail ("Incompatible schema?"). Get it live:
  `POST /api/doc/<id>/exec` with `const t = await import('tldraw'); return t.createTLSchema().serialize()`.
  Only if the app is unreachable, fall back to a known snapshot — and tell the user
  it may go stale after an app update. Snapshot for tldraw SDK 4.x / Desktop 1.27.0:
  `{"schemaVersion":2,"sequences":{"com.tldraw.store":5,"com.tldraw.asset":1,"com.tldraw.camera":1,"com.tldraw.document":2,"com.tldraw.instance":26,"com.tldraw.instance_page_state":5,"com.tldraw.page":1,"com.tldraw.instance_presence":6,"com.tldraw.pointer":1,"com.tldraw.shape":4,"com.tldraw.user":1,"com.tldraw.asset.image":6,"com.tldraw.asset.video":5,"com.tldraw.asset.bookmark":2,"com.tldraw.shape.arrow":8,"com.tldraw.shape.bookmark":4,"com.tldraw.shape.draw":5,"com.tldraw.shape.embed":4,"com.tldraw.shape.frame":1,"com.tldraw.shape.geo":14,"com.tldraw.shape.group":0,"com.tldraw.shape.highlight":4,"com.tldraw.shape.image":7,"com.tldraw.shape.line":5,"com.tldraw.shape.note":15,"com.tldraw.shape.text":4,"com.tldraw.shape.video":6,"com.tldraw.binding.arrow":1}}`
- **Flat JSON vs archive.** Native `.tldraw` saves are zip archives (`PK` magic;
  SQLite + metadata). A non-zip file is read by the app as flat JSON via its
  "legacy import" path and re-written as an archive on the next save. Flat JSON
  works with either `.tldraw` or `.tldr` extension. The docs live at
  https://tldraw.dev/reference/tldraw/TldrawFile.
- **Where the name lives.** `document:document.name` is the document's name (used
  for the default export name). The desktop window/tab label is the file's
  basename, not the record.
- **Never edit a `.tldraw` file while it is open in the app** — check the open
  docs first (`POST /api/search` with `return await api.getDocs()`).
- **Validation is read-only.** Check `migrateStoreSnapshot` returns success with
  records unchanged, and `schema.types[rec.typeName].validate(rec)` passes for
  every record. Do not mutate the board you are querying.
- **Native alternative.** If the app is running and the user just wants a new
  blank board, `POST /api/docs/create` with `{"name": "...", "directory": "..."}`
  creates a native archive directly. Prefer it when the ask is "open a new board"
  rather than "write this JSON file".
- The empty file path may already exist as a zero-byte file (e.g. from `touch` or
  an editor) — the script overwrites that safely.
