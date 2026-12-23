// Photo studio shared by the fn_* scripts: reads the game frame and cuts the item out of two shots on different backdrops.
(() => {
  const PATCH = 8
  const VERT = 'attribute vec2 p;attribute vec2 u;varying vec2 v;void main(){v=u;gl_Position=vec4(p,0.,1.);}'
  const FRAG = 'precision mediump float;uniform sampler2D t;varying vec2 v;void main(){gl_FragColor=texture2D(t,v);}'

  function corner(px, w, h) {
    const sum = [0, 0, 0]
    let n = 0
    for (const [cx, cy] of [[0, 0], [w - PATCH, 0], [0, h - PATCH], [w - PATCH, h - PATCH]]) {
      for (let y = cy; y < cy + PATCH; y++) {
        for (let x = cx; x < cx + PATCH; x++) {
          const i = (y * w + x) * 4
          sum[0] += px[i]
          sum[1] += px[i + 1]
          sum[2] += px[i + 2]
          n++
        }
      }
    }
    return sum.map(v => v / n)
  }

  function bounds(rgba, w, h) {
    let x0 = w, y0 = h, x1 = -1, y1 = -1
    for (let y = 0; y < h; y++) {
      for (let x = 0; x < w; x++) {
        if (rgba[(y * w + x) * 4 + 3] <= 25) continue
        if (x < x0) x0 = x
        if (x > x1) x1 = x
        if (y < y0) y0 = y
        if (y > y1) y1 = y
      }
    }
    return x1 < 0 ? null : { x: x0, y: y0, w: x1 - x0 + 1, h: y1 - y0 + 1 }
  }

  function matte(a, b, w, h) {
    const ba = corner(a, w, h)
    const bb = corner(b, w, h)
    const d = [ba[0] - bb[0], ba[1] - bb[1], ba[2] - bb[2]]
    const dd = d[0] * d[0] + d[1] * d[1] + d[2] * d[2]
    if (dd < 900) return null
    const out = new Uint8ClampedArray(w * h * 4)
    for (let i = 0; i < out.length; i += 4) {
      const dot = (a[i] - b[i]) * d[0] + (a[i + 1] - b[i + 1]) * d[1] + (a[i + 2] - b[i + 2]) * d[2]
      let al = 1 - dot / dd
      al = al < 0.04 ? 0 : al > 0.96 ? 1 : al
      if (al === 0) continue
      const keep = 1 - al
      for (let c = 0; c < 3; c++) out[i + c] = (a[i + c] - keep * ba[c] + b[i + c] - keep * bb[c]) / (2 * al)
      out[i + 3] = al * 255
    }
    return { rgba: out, box: bounds(out, w, h) }
  }

  // Whatever looks the same in the shot without the item (a head the game would not hide) is not the item.
  function without(cut, bare, w, h) {
    const px = cut.rgba
    for (let i = 0; i < px.length; i += 4) {
      if (!bare[i + 3]) continue
      if (Math.abs(px[i] - bare[i]) < 12 && Math.abs(px[i + 1] - bare[i + 1]) < 12 && Math.abs(px[i + 2] - bare[i + 2]) < 12 && Math.abs(px[i + 3] - bare[i + 3]) < 12) px[i + 3] = 0
    }
    return { rgba: px, box: bounds(px, w, h) }
  }

  const edge = (box, w, h) => box.x < 2 || box.y < 2 || box.x + box.w > w - 2 || box.y + box.h > h - 2

  if (typeof module === 'object') module.exports = { matte, without, edge }
  if (typeof window === 'undefined') return

  function grab(w, h) {
    const c = document.createElement('canvas')
    c.width = w
    c.height = h
    const gl = c.getContext('webgl', { antialias: false, depth: false, alpha: false, preserveDrawingBuffer: true })
    if (!gl) return null
    const prog = gl.createProgram()
    for (const [type, src] of [[gl.VERTEX_SHADER, VERT], [gl.FRAGMENT_SHADER, FRAG]]) {
      const s = gl.createShader(type)
      gl.shaderSource(s, src)
      gl.compileShader(s)
      gl.attachShader(prog, s)
    }
    gl.linkProgram(prog)
    gl.useProgram(prog)
    for (const [data, name] of [[[-1, -1, 1, -1, -1, 1, 1, 1], 'p'], [[0, 1, 1, 1, 0, 0, 1, 0], 'u']]) {
      gl.bindBuffer(gl.ARRAY_BUFFER, gl.createBuffer())
      gl.bufferData(gl.ARRAY_BUFFER, new Float32Array(data), gl.STATIC_DRAW)
      const loc = gl.getAttribLocation(prog, name)
      gl.enableVertexAttribArray(loc)
      gl.vertexAttribPointer(loc, 2, gl.FLOAT, false, 0, 0)
    }
    gl.bindTexture(gl.TEXTURE_2D, gl.createTexture())
    gl.texImage2D(gl.TEXTURE_2D, 0, gl.RGBA, 1, 1, 0, gl.RGBA, gl.UNSIGNED_BYTE, new Uint8Array([0, 0, 0, 255]))
    gl.texParameteri(gl.TEXTURE_2D, gl.TEXTURE_MAG_FILTER, gl.LINEAR)
    gl.texParameteri(gl.TEXTURE_2D, gl.TEXTURE_MIN_FILTER, gl.LINEAR)
    // This exact order of wrap modes makes the FiveM client put the game frame into the texture.
    gl.texParameterf(gl.TEXTURE_2D, gl.TEXTURE_WRAP_S, gl.CLAMP_TO_EDGE)
    gl.texParameterf(gl.TEXTURE_2D, gl.TEXTURE_WRAP_T, gl.MIRRORED_REPEAT)
    gl.texParameterf(gl.TEXTURE_2D, gl.TEXTURE_WRAP_T, gl.REPEAT)
    gl.texParameterf(gl.TEXTURE_2D, gl.TEXTURE_WRAP_T, gl.CLAMP_TO_EDGE)
    gl.viewport(0, 0, w, h)
    gl.drawArrays(gl.TRIANGLE_STRIP, 0, 4)
    gl.finish()
    const raw = new Uint8Array(w * h * 4)
    gl.readPixels(0, 0, w, h, gl.RGBA, gl.UNSIGNED_BYTE, raw)
    const out = new Uint8ClampedArray(w * h * 4)
    const row = w * 4
    for (let y = 0; y < h; y++) out.set(raw.subarray((h - 1 - y) * row, (h - y) * row), y * row)
    gl.getExtension('WEBGL_lose_context')?.loseContext()
    return out
  }

  function encode(rgba, w, h, box, size) {
    const src = document.createElement('canvas')
    src.width = w
    src.height = h
    src.getContext('2d').putImageData(new ImageData(rgba, w, h), 0, 0)
    const pad = Math.round(Math.max(box.w, box.h) * 0.03)
    const x = Math.max(box.x - pad, 0), y = Math.max(box.y - pad, 0)
    const cw = Math.min(box.x + box.w + pad, w) - x, ch = Math.min(box.y + box.h + pad, h) - y
    const k = Math.min((size * 0.9) / cw, (size * 0.9) / ch)
    const out = document.createElement('canvas')
    out.width = out.height = size
    const ctx = out.getContext('2d')
    ctx.imageSmoothingQuality = 'high'
    ctx.drawImage(src, x, y, cw, ch, (size - cw * k) / 2, (size - ch * k) / 2, cw * k, ch * k)
    const url = out.toDataURL('image/webp', 0.9)
    return url.startsWith('data:image/webp;base64,') ? url.slice(23) : null
  }

  let first = null, bare = null

  function shoot(g) {
    const w = Math.max(Math.round(innerWidth * (devicePixelRatio || 1)), 16)
    const h = Math.max(Math.round(innerHeight * (devicePixelRatio || 1)), 16)
    const px = grab(w, h)
    if (!px) return { ok: false, err: 'webgl' }
    if (g.phase === 'a') {
      first = { name: g.name, px, w, h }
      return { ok: true }
    }
    const a = first
    first = null
    if (!a || a.name !== g.name || a.w !== w || a.h !== h) return { ok: false, err: 'order' }
    let cut = matte(a.px, px, w, h)
    if (g.bare) {
      bare = cut && { rgba: cut.rgba, w, h }
      return { ok: !!cut, err: cut ? undefined : 'backdrop' }
    }
    if (cut && g.minus && bare && bare.w === w && bare.h === h) cut = without(cut, bare.rgba, w, h)
    const image = cut && cut.box ? encode(cut.rgba, w, h, cut.box, g.size || 256) : null
    return image ? { ok: true, image, cut: edge(cut.box, w, h) } : { ok: false, err: cut ? 'empty' : 'backdrop' }
  }

  addEventListener('message', e => {
    const g = e.data
    if (!g || g.type !== 'fn:studio') return
    let reply
    try {
      reply = shoot(g)
    } catch (err) {
      reply = { ok: false, err: String(err).slice(0, 80) }
    }
    fetch(`https://${GetParentResourceName()}/fn_studio`, { method: 'POST', body: JSON.stringify({ ...reply, phase: g.phase, name: g.name }) }).catch(() => {})
  })
})()
