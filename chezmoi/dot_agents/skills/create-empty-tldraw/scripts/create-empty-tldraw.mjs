#!/usr/bin/env node
// Write a minimal flat-JSON TldrawFile that tldraw Desktop opens as a blank board.
// Usage: node create-empty-tldraw.mjs <path.tldraw> ["Document name"] [--force]
import fs from 'node:fs'
import path from 'node:path'

const args = process.argv.slice(2).filter((a) => a !== '--force')
const force = process.argv.includes('--force')
const [outPath, docNameArg] = args
if (!outPath) {
  console.error('usage: create-empty-tldraw.mjs <path.tldraw> ["Document name"] [--force]')
  process.exit(2)
}
const outFile = path.resolve(outPath)
const docName = docNameArg ?? path.basename(outFile).replace(/\.tldr(aw)?$/i, '')

// Refuse to overwrite real content unless forced; zero-byte files are fine.
if (fs.existsSync(outFile) && fs.statSync(outFile).size > 0 && !force) {
  console.error('refusing to overwrite non-empty file (pass --force to replace): ' + outFile)
  process.exit(1)
}

function serverInfo() {
  const home = process.env.HOME ?? process.env.USERPROFILE
  const candidates = [
    path.join(home, 'Library/Application Support/tldraw/server.json'),
    path.join(home, '.config/tldraw/server.json'),
    path.join(process.env.APPDATA ?? '', 'tldraw/server.json'),
  ]
  const file = candidates.find((p) => fs.existsSync(p))
  if (!file) throw new Error('tldraw Desktop server.json not found; is the app running?')
  return JSON.parse(fs.readFileSync(file, 'utf8'))
}

const server = serverInfo()
const base = 'http://localhost:' + server.port
const headers = { 'content-type': 'application/json', authorization: 'Bearer ' + server.token }
const post = async (p, body) => (await fetch(base + p, { method: 'POST', headers, body: JSON.stringify(body) })).json()

const docs = await post('/api/search', { code: 'return await api.getDocs()' })
const docId = docs.result?.find((d) => d.ownership === 'local')?.id ?? docs.result?.[0]?.id
if (!docId) throw new Error('no open board in tldraw Desktop; open any board, then re-run')

const probe = await post('/api/doc/' + docId + '/exec', {
  code:
    "const t = await import('tldraw');" +
    'return { schema: t.createTLSchema().serialize(),' +
    " blankDoc: t.DocumentRecordType.create({ id: t.TLDOCUMENT_ID })," +
    " blankPage: t.PageRecordType.create({ id: 'page:page', name: 'Page 1', index: 'a1' }) }",
})
if (!probe.success) throw new Error('schema probe failed: ' + JSON.stringify(probe))
const { schema, blankDoc, blankPage } = probe.result

const file = {
  tldrawFileFormatVersion: 1,
  schema,
  records: [{ ...blankDoc, name: docName }, blankPage],
}

fs.mkdirSync(path.dirname(outFile), { recursive: true })
fs.writeFileSync(outFile, JSON.stringify(file, null, 2) + '\n')

// Read-only validation against the live schema, same checks the app's import runs.
const check = await post('/api/doc/' + docId + '/exec', {
  code:
    "const t = await import('tldraw'); const schema = t.createTLSchema(); const file = " + JSON.stringify(file) + ';' +
    'const store = Object.fromEntries(file.records.map(r => [r.id, r]));' +
    'const mig = schema.migrateStoreSnapshot({ store, schema: file.schema });' +
    "if (mig.type !== 'success') return { ok: false, reason: mig.reason };" +
    'for (const rec of Object.values(mig.value)) schema.types[rec.typeName].validate(rec);' +
    'return { ok: true, records: Object.keys(mig.value), changedByMigration: JSON.stringify(mig.value) !== JSON.stringify(store) };',
})
if (!check.success || !check.result?.ok || check.result.changedByMigration) {
  console.error('validation failed:', JSON.stringify(check))
  process.exit(1)
}
console.log(JSON.stringify({ wrote: outFile, documentName: docName, records: check.result.records }))
