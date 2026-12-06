// Uploads creature GLBs to Roblox as Model assets through Open Cloud, as Hugo's account (8607502680), from Hugo's
// Linux PC (no Studio connector needed). UPLOADS ARE PERMANENT: only on Hugo's or the user's word (given 2026-12-06
// for the 36 trial fish, NULLROOM m2: "just import the models").
//
// usage: node tools/creatures/upload_cloud.mjs Id [Id ...]      uploads the one .glb in art/creatures/<Id>/game/
//        node tools/creatures/upload_cloud.mjs --dry Id ...       says what it would upload
// The key and creator come from roll-and-surf's .env.local (ROBLOX_OPEN_CLOUD_KEY, asset read + write; its loader
// never prints the key). Each finished upload is written at once to tools/creatures/assets.json and logged in
// tools/creatures/add_2026-12-06_log.json; an Id already in that log is skipped, so a stopped run carries on.
// Then: python tools/creatures/collect.py, and python tools/creatures/install.py runner <Id ...>.
// Note: the assets belong to Hugo's account. The live game's owner must be able to load them before a publish.
import { readFileSync, writeFileSync, existsSync, readdirSync } from 'node:fs'
import { join, dirname } from 'node:path'
import { fileURLToPath } from 'node:url'
import { homedir } from 'node:os'

const PIPE = join(homedir(), 'Projects', 'roll-and-surf', 'tools', 'asset-pipeline', 'lib')
const { createOpenCloud } = await import(join(PIPE, 'opencloud.mjs'))
const { loadEnv } = await import(join(PIPE, 'env.mjs'))

const ROOT = join(dirname(fileURLToPath(import.meta.url)), '..', '..')
const ASSETS = join(ROOT, 'tools', 'creatures', 'assets.json')
const LOG = join(ROOT, 'tools', 'creatures', 'add_2026-12-06_log.json')

const args = process.argv.slice(2)
const dry = args.includes('--dry')
const ids = args.filter((a) => !a.startsWith('--'))
if (!ids.length) {
	console.error('usage: node tools/creatures/upload_cloud.mjs [--dry] Id [Id ...]')
	process.exit(2)
}
const env = loadEnv()
if (env.problems?.length) {
	console.error('key problems: ' + env.problems.join('; '))
	process.exit(1)
}
const cloud = createOpenCloud({ apiKey: env.apiKey, creator: env.creator })
const log = existsSync(LOG) ? JSON.parse(readFileSync(LOG, 'utf8')) : {}
let failed = 0
for (const id of ids) {
	if (log[id]) {
		console.log(`${id}: already uploaded, ${log[id].asset}`)
		continue
	}
	const dir = join(ROOT, 'art', 'creatures', id, 'game')
	const glbs = existsSync(dir) ? readdirSync(dir).filter((f) => f.endsWith('.glb')) : []
	const file = join(dir, glbs.length === 1 ? glbs[0] : id + '.glb')
	if (!existsSync(file)) {
		console.log(`${id}: FAILED no single .glb in ${dir}`)
		failed++
		continue
	}
	const bytes = readFileSync(file)
	if (dry) {
		console.log(`${id}: would upload ${bytes.length} bytes as ${env.creator.type} ${env.creator.id}`)
		continue
	}
	try {
		const op = await cloud.createAsset({ bytes, fileName: id + '.glb', contentType: 'model/gltf-binary', displayName: 'RideAFish ' + id, description: 'Ride a Fish creature ' + id })
		const asset = await cloud.waitForOperation(op)
		const assets = JSON.parse(readFileSync(ASSETS, 'utf8'))
		assets[id] = Number(asset.assetId)
		writeFileSync(ASSETS, JSON.stringify(assets, null, 1) + '\n')
		log[id] = { asset: Number(asset.assetId), at: new Date().toISOString().replace('T', ' ').slice(0, 19), bytes: bytes.length, operation: String(asset.operationPath || '').replace(/^operations\//, ''), creator: env.creator.id }
		writeFileSync(LOG, JSON.stringify(log, null, 1) + '\n')
		console.log(`${id}: ${asset.assetId}`)
		await new Promise((r) => setTimeout(r, 1500))
	} catch (e) {
		console.log(`${id}: FAILED ${e.message}`)
		failed++
	}
}
process.exit(failed ? 1 : 0)
