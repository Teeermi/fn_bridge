{
    const { createHmac, timingSafeEqual } = require('crypto')
    const self = GetCurrentResourceName()
    const str = (v) => typeof v === 'string'

    exports('companionSign', (key, text) => {
      if (GetInvokingResource() !== self || !str(key) || !str(text)) return null
      return createHmac('sha256', key).update(text, 'utf8').digest('hex')
    })

    exports('companionVerify', (key, text, sig) => {
      if (GetInvokingResource() !== self || !str(key) || !str(text) || !str(sig) || !/^[0-9a-fA-F]{64}$/.test(sig)) return false
      const want = createHmac('sha256', key).update(text, 'utf8').digest()
      return timingSafeEqual(want, Buffer.from(sig, 'hex'))
    })
}
