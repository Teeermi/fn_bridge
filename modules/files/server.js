{
    const fs = require('fs')
    const path = require('path')
    const self = GetCurrentResourceName()
    const own = GetResourcePath(self)
    const isCategory = (name) => name.length > 2 && name.startsWith('[') && name.endsWith(']')
    let top = path.dirname(own)
    while (isCategory(path.basename(top))) top = path.dirname(top)
    const homes = new Map()
    const scan = (dir, depth) => {
        let entries
        try {
            entries = fs.readdirSync(dir, { withFileTypes: true })
        } catch {
            return
        }
        for (const entry of entries.sort((a, b) => (a.name < b.name ? -1 : 1))) {
            if (!entry.isDirectory()) continue
            const full = path.join(dir, entry.name)
            if (!isCategory(entry.name)) {
                if (!homes.has(entry.name)) homes.set(entry.name, full)
            } else if (depth < 4) scan(full, depth + 1)
        }
    }
    scan(top, 0)

    exports('ReadFile', (res, file) => {
        if (typeof res !== 'string' || typeof file !== 'string' || !/^[\w.-]+$/.test(res) || /^\.+$/.test(res)) return null
        let root = GetResourcePath(res)
        if (!root || (res !== self && path.resolve(root) === path.resolve(own))) root = homes.get(res) || (scan(top, 0), homes.get(res))
        if (!root) return null
        root = path.resolve(root)
        if (!['fxmanifest.lua', '__resource.lua', 'resource.toml'].some((m) => fs.existsSync(path.join(root, m)))) return null
        const full = path.resolve(root, file)
        if (!full.startsWith(root + path.sep)) return null
        try {
            const data = fs.readFileSync(full)
            const text = data.toString('utf8')
            return data.equals(Buffer.from(text, 'utf8')) ? text : Array.from(data)
        } catch {
            return null
        }
    })
}
