{
    const fs = require('fs')
    const path = require('path')
    const self = GetCurrentResourceName()
    const root = path.join(GetResourcePath(self), 'photos')
    const keys = new Set()
    let timer = null

    // Another host cannot be listed, so the folder carries its own list.
    const index = () => {
        timer = null
        const file = path.join(root, 'index.json')
        const body = JSON.stringify([...keys].sort())
        try {
            if (!keys.size || (fs.existsSync(file) && fs.readFileSync(file, 'utf8') === body)) return
            fs.writeFileSync(file, body)
        } catch (e) { console.log(`^3[${self}] photos/index.json: ${e.code || e.message}^0`) }
    }

    exports('PhotosScan', () => {
        if (GetInvokingResource() !== self) return null
        let v = 0
        const seen = (file) => { v = Math.max(v, Math.floor(fs.statSync(file).mtimeMs / 1000)) }
        const walk = (dir, prefix) => {
            for (const item of fs.readdirSync(dir, { withFileTypes: true })) {
                const file = path.join(dir, item.name)
                if (item.isDirectory()) walk(file, `${prefix}${item.name}/`)
                else if (prefix && item.name.endsWith('.webp')) {
                    keys.add(prefix + item.name.slice(0, -5))
                    if (!prefix.startsWith('clothes/')) seen(file)
                }
            }
            seen(dir)
        }
        try { if (fs.existsSync(root)) walk(root, '') } catch (e) { console.log(`^3[${self}] photos: ${e.code || e.message}^0`) }
        index()
        return { keys: [...keys], v }
    })

    exports('PhotosSave', (key, b64) => {
        if (GetInvokingResource() !== self || typeof key !== 'string' || typeof b64 !== 'string') return false
        const file = path.resolve(root, `${key}.webp`)
        if (!file.startsWith(root + path.sep)) return false
        try {
            fs.mkdirSync(path.dirname(file), { recursive: true })
            fs.writeFileSync(`${file}.tmp`, Buffer.from(b64, 'base64'))
            fs.renameSync(`${file}.tmp`, file)
        } catch (e) {
            console.log(`^1[${self}] photos/${key}.webp: ${e.code || e.message}^0`)
            return false
        }
        keys.add(key)
        timer = timer || setTimeout(index, 60000)
        return true
    })
}
