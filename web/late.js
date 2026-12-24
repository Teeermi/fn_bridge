// Drawn when callback.lua reports a silent server: a HUD notification would sit behind the focused page.
(() => {
  const accent = document.currentScript?.dataset.accent || '--accent'
  const css = `:host{all:initial;position:fixed;z-index:2147483647;top:3vh;left:calc(50% - 15vh);width:30vh;pointer-events:none}
div{--x:1;padding:1.3vh 1.2vh 1.1vh;background:#0b0c20f5;box-shadow:inset 0 0 0 1px #fff2,0 .7vh 2.2vh #0006;color:#f4f1f3;animation:in .32s cubic-bezier(.16,1,.3,1),out .2s ease-in 4s forwards}
div::before,div::after{content:'';position:absolute;inset:0 0 auto;height:.28vh;background:var(--c);opacity:.3}
div::after{opacity:1;transform-origin:0;animation:bar 4s linear forwards}
b{display:flex;gap:.9vh;align-items:center;font:700 1.95vh/1 var(--t);text-transform:uppercase}
b::before{content:'!';flex:0 0 2.4vh;line-height:2.4vh;text-align:center;background:var(--c);color:#0b0c20}
p{margin:.6vh 0 0;font:500 1.4vh/1.35 var(--p)}
@keyframes in{0%{opacity:0;transform:translateX(calc(var(--x)*-2.2vh));clip-path:inset(0 calc(var(--x)*100%) 0 0)}to{clip-path:inset(0)}}
@keyframes out{to{opacity:0;transform:translateX(calc(var(--x)*-1.1vh))}}
@keyframes bar{to{transform:scaleX(0)}}
@media(prefers-reduced-motion){div{--x:0}div::after{animation:none}}`
  // some windows register these fonts under a prefix, others leave body on the browser serif
  const font = (name) => `'${[...document.fonts].find((f) => f.family.includes(name))?.family.replace(/["']/g, '') || name}',${getComputedStyle(document.querySelector('button,h1,h2') || document.body).fontFamily},sans-serif`
  let box
  addEventListener('message', ({ data }) => {
    if (data?.type !== 'fn:late') return
    box?.remove()
    box = document.createElement('fn-late')
    // a theme may set the accent on the window's own element, not on :root
    const color = [...document.querySelectorAll('html,body :not(script)')].map((el) => getComputedStyle(el).getPropertyValue(accent)).findLast(Boolean)
    box.style = `--c:${color || '#f4f1f3'};--t:${font('Barlow Condensed')};--p:${font('Outfit')}`
    const tree = box.attachShadow({ mode: 'open' }), text = data.text.split(/[.!?] (.*)/)
    tree.innerHTML = `<style>${css}</style><div role=status dir=auto><b></b><p></p></div>`
    document.documentElement.append(box)
    tree.querySelectorAll('b,p').forEach((el, i) => { el.textContent = text[i] })
    tree.addEventListener('animationend', (e) => e.animationName === 'out' && tree.host.remove())
  })
  const res = location.host.split('cfx-nui-')[1]
  if (res) fetch(`https://${res}/fn_bridge:late`, { method: 'POST', body: '{}' }).catch(() => {})
})()
