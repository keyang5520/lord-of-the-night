const D = require('./logic.js');
const dodge = (s) => { const h = D.get(s, 'hunter'); if (h && !h.dead && D.dist(h, s.eye) < h.torch + 40) { const c = [[60, 60], [60, 460], [840, 460], [840, 60], [450, 460], [450, 60]].sort((a, b) => Math.hypot(b[0] - h.x, b[1] - h.y) - Math.hypot(a[0] - h.x, a[1] - h.y))[0]; D.setEye(s, c[0], c[1]); } };
const pols = {
  none: () => {},
  careful: (s) => {
    const foes = D.live(s, 'enemy');
    const run = foes.filter((e) => e.flee && !D.isLit(s, e))[0];
    if (run && D.ready(s, 'snatch')) return D.cast(s, 'snatch', run.id);
    const dark = foes.filter((e) => !D.isLit(s, e)).sort((a, b) => a.hp - b.hp);
    if (D.ready(s, 'snatch') && dark.length) return D.cast(s, 'snatch', dark[0].id);
    const hurt = D.live(s, 'ally').filter((a) => a.hp < a.max * 0.4)[0];
    if (hurt && D.ready(s, 'bless')) return D.cast(s, 'bless', hurt.id);
    if (!dark.length && D.ready(s, 'bats')) { const fl = s.flares.find((f) => f.delay <= 0 && foes.some((e) => Math.hypot(e.x - f.x, e.y - f.y) < f.r)); const t = foes.find((e) => e.torch && e.torchOff <= 0); return D.cast(s, 'bats', fl ? fl.id : t ? t.id : 'fire'); }
    if (!dark.length && D.ready(s, 'whisper')) { const t = foes.filter((e) => !e.brave && !e.flee).sort((a, b) => a.hp - b.hp)[0]; if (t) return D.cast(s, 'whisper', t.id); }
  },
  wait: (s) => { const dark = D.live(s, 'enemy').filter((e) => !D.isLit(s, e)).sort((a, b) => a.hp - b.hp); if (D.ready(s, 'snatch') && dark.length) D.cast(s, 'snatch', dark[0].id); },
  greedy: (s) => { const foes = D.live(s, 'enemy').sort((a, b) => a.hp - b.hp); if (D.ready(s, 'snatch') && foes.length) D.cast(s, 'snatch', foes[0].id); },
};
for (const name of Object.keys(pols)) {
  const out = [];
  for (let seed = 1; seed <= 40; seed++) {
    const s = D.newGame(seed); s.started = true; let acc = 0;
    while (!s.over) { D.step(s, 0.05); acc += 0.05; if (acc >= 0.25) { acc = 0; pols[name](s); } }
    out.push(D.result(s));
  }
  const n = (k) => out.filter((r) => r.over === k).length, avg = (k) => (out.reduce((a, r) => a + r[k], 0) / out.length).toFixed(1);
  console.log(name.padEnd(8), 'win', n('win'), 'wipe', n('wipe'), 'dawn', n('dawn'), '| time', avg('time'), 'susp', avg('suspicion'), 'blood', avg('blood'), 'downed', avg('downed'), 'clean', out.filter((r) => r.clean).length);
}
