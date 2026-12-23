(() => {
  const panels = new Map(), others = new Map()
  const css = document.createElement('style')
  css.textContent = `[data-side]{transform:translateY(var(--side-y,0));transition:transform 240ms cubic-bezier(.22,1,.36,1),opacity 160ms ease-out}
[data-side-off]{opacity:0}
@media (prefers-reduced-motion:reduce){[data-side]{transition:none}}`
  document.head.append(css)

  const ok = (v, max) => typeof v === 'number' && v > 0 && v < max
  const own = () => [...panels.values()].filter((p) => p.h && p.mode !== 'mid')
  const tell = (to, ask) => to.postMessage({ type: 'fn:side', ask, res: location.host, list: own().map(({ at, h, low }) => ({ at, h, low })) }, '*')

  const move = ({ el, at }, y, off) => {
    el.style.transition = Date.now() - at < 150 ? 'none' : ''
    el.style.setProperty('--side-y', Math.round(y / (el.getBoundingClientRect().width / el.offsetWidth || 1)) + 'px')
    el.toggleAttribute('data-side-off', off)
  }
  let u = 1
  const fit = () => { u = Math.min(innerWidth / 1920, innerHeight / 1080) || 1; document.documentElement.style.setProperty('--side-u', u) }
  const place = () => {
    for (const w of others.keys()) if (w.closed) others.delete(w)
    const list = [own(), ...others.values()].flat().sort((a, b) => a.low - b.low || a.at - b.at || (a.res < b.res ? -1 : 1))
    const fits = new Set()
    let y = 0, room = innerHeight - 262 * u
    for (const p of [...list].reverse()) if (!p.low && (!fits.size || p.h + 10 * u <= room)) fits.add(p), room -= p.h + 10 * u
    for (const p of list) {
      const off = p.low ? y > 0 && y + p.h > 275 * u : !fits.has(p)
      if (p.el) move(p, y, off)
      if (!off) y += p.h + 10 * u
    }
    for (const p of panels.values()) if (p.h && p.mode === 'mid') {
      const top = (innerHeight - p.h) / 2
      move(p, y && Math.max(0, Math.min(240 * u + y - top, top - 32 * u)), false)
    }
  }
  const read = () => {
    let news = false
    for (const el of document.querySelectorAll('[data-side]')) if (!panels.has(el)) panels.set(el, { el, h: 0, res: location.host }) && ro.observe(el)
    for (const [el, p] of panels) {
      const mode = el.dataset.side, h = Math.round(el.getBoundingClientRect().height)
      if (!el.isConnected) panels.delete(el), ro.unobserve(el)
      if (h === p.h && mode === p.mode) continue
      Object.assign(p, { at: p.h && mode === p.mode ? p.at : Date.now() + Math.random(), h, mode, low: mode === 'low' })
      news = true
    }
    if (news) place(), others.forEach((_, w) => tell(w))
  }

  const ro = new ResizeObserver(read)
  new MutationObserver(read).observe(document.documentElement, { subtree: true, childList: true, attributes: true, attributeFilter: ['data-side'] })
  addEventListener('resize', () => { fit(); read(); place() })
  addEventListener('pagehide', () => { panels.clear(); others.forEach((_, w) => tell(w)) })
  addEventListener('message', ({ data, source }) => {
    if (data?.type !== 'fn:side' || !Array.isArray(data.list)) return
    if (source) others.set(source, data.list.slice(0, 8).filter((p) => ok(p?.at, 1e14) && ok(p.h, 1e4)).map((p) => ({ at: p.at, h: p.h, low: p.low === true, res: String(data.res).slice(0, 64) })))
    place()
    if (source && data.ask === true) tell(source)
  })
  fit()
  read()
  for (let i = 0; i < parent.length; i++) if (parent[i] !== window) tell(parent[i], true)
})()
