// 어둠 속의 손 시안 · 화면 (규칙은 logic.js)
(function () {
  'use strict';
  const D = window.Dark;
  const $ = (id) => document.getElementById(id);
  const cv = $('cv'), g = cv.getContext('2d');
  const calm = window.matchMedia('(prefers-reduced-motion: reduce)').matches;
  let s = null, sel = 'snatch', mouse = { x: -99, y: -99, on: false }, last = 0;

  function el(tag, cls, text) { const e = document.createElement(tag); if (cls) e.className = cls; if (text !== undefined) e.textContent = text; return e; }

  function boot(data) {
    // 예전 판의 저장 상태 (eye가 없음)가 넘어오면 버리고 새로 시작
    s = data && data.units && data.v === D.VERSION ? data : D.newGame(Math.floor(Math.random() * 1e6) + 1);
    sel = 'snatch';
    buildSkills(); cover();
    last = performance.now();
  }

  function buildSkills() {
    const box = $('skills'); box.textContent = '';
    Object.keys(D.SKILLS).forEach((k) => {
      const sk = D.SKILLS[k];
      const b = el('button', 'skill'); b.type = 'button'; b.id = 'sk-' + k;
      const top = el('span', 'top'); top.appendChild(el('span', '', k === 'snatch' ? '기본 공격 · ' + sk.key + '번' : sk.key + '번')); top.appendChild(el('span', '', (sk.blood ? '피 ' + sk.blood + ' · ' : '') + sk.cd + '초'));
      b.appendChild(top); b.appendChild(el('span', 'name', sk.name)); b.appendChild(el('span', 'text', sk.text)); b.appendChild(el('i', 'cool'));
      b.addEventListener('click', () => { sel = k; });
      box.appendChild(b);
    });
  }

  function cover() {
    const c = $('cover'), box = $('box');
    if (s.started && !s.over) { c.hidden = true; return; }
    c.hidden = false; box.textContent = '';
    if (!s.started) {
      box.appendChild(el('h2', '', '도적 야영지'));
      box.appendChild(el('p', '', '볼크 · 가렛 · 리라가 어둠 속에서 기다려요. 싸움은 동료가 하고, 당신은 스킬만 써요.'));
      const ol = el('ol');
      ['어둠 속의 적을 누르면 낚아채요. 이게 기본 공격이고 피가 차요.', '불빛 안에서 낚아채면 피를 잃고, 본 적이 달아나요. 달아나기 전에 잡으세요.', '사냥꾼은 방금 낚아챈 자리에 횃불을 던져요. 자리를 옮겨 가며 사냥하세요.'].forEach((t) => ol.appendChild(el('li', '', t)));
      box.appendChild(ol);
      const b = el('button', '', '사냥 시작'); b.type = 'button';
      b.addEventListener('click', () => { s.started = true; last = performance.now(); cover(); });
      box.appendChild(b);
      return;
    }
    const r = D.result(s);
    const title = { win: r.clean ? '깔끔한 사냥' : r.escaped ? '소문이 남은 사냥' : '거친 사냥', wipe: '동료가 모두 쓰러졌어요', dawn: '동이 텄어요' }[s.over];
    box.appendChild(el('h2', '', title));
    const dl = el('dl');
    [['걸린 시간', r.time + '초'], ['달아난 목격자', r.escaped + '명'], ['의심', r.suspicion ? '+' + r.suspicion : '그대로'], ['쓰러뜨린 적', r.kills + '명'], ['다친 동료', r.downed + '명'], ['남은 피', String(r.blood)]]
      .forEach(([k, v]) => { const d = el('div'); d.appendChild(el('dt', '', k)); d.appendChild(el('dd', '', v)); dl.appendChild(d); });
    box.appendChild(dl);
    box.appendChild(el('p', '', {
      win: r.clean ? '아무도 못 봤고 동료도 무사해요. 야영지의 불이 꺼지고, 어둠이 한 칸 넓어졌어요.' : r.escaped ? '이겼지만 본 사람이 살아서 돌아갔어요. 달아나는 길은 어둠이라 낚아챌 수 있어요.' : '이겼지만 동료가 다쳤어요. 피의 가호를 아끼지 마세요.',
      wipe: '동료만으로는 못 이겨요. 낚아채기를 쉬지 않고 쓰고, 불빛 안의 궁수는 박쥐 떼나 속삭임으로 꺼내세요.',
      dawn: '시간이 모자랐어요. 낚아채기는 3초마다 쓸 수 있어요.',
    }[s.over]));
    const b = el('button', '', '다시 사냥'); b.type = 'button';
    b.addEventListener('click', () => boot(null));
    box.appendChild(b);
  }

  // 마우스 아래 대상
  function pickAt(p, kind) {
    if (kind === 'light') {
      let best = null, bd = 46;
      D.lightSources(s).forEach((l) => { const d = Math.hypot(l.x - p.x, l.y - p.y); if (d < bd) { bd = d; best = l; } });
      return best;
    }
    let best = null, bd = 30;
    D.live(s, kind).forEach((u) => { const d = Math.hypot(u.x - p.x, u.y - p.y); if (d < bd) { bd = d; best = u; } });
    return best;
  }
  function pos(e) { const r = cv.getBoundingClientRect(); return { x: (e.clientX - r.left) * D.W / r.width, y: (e.clientY - r.top) * D.H / r.height }; }
  cv.addEventListener('pointermove', (e) => { const p = pos(e); mouse.x = p.x; mouse.y = p.y; mouse.on = true; if (s.started && !s.over) D.setEye(s, p.x, p.y); });
  cv.addEventListener('pointerleave', () => { mouse.on = false; });
  cv.addEventListener('pointerdown', (e) => {
    if (!s.started || s.over) return;
    const p = pos(e); mouse.x = p.x; mouse.y = p.y; mouse.on = true; D.setEye(s, p.x, p.y);
    const t = pickAt(p, D.SKILLS[sel].target);
    if (t && D.cast(s, sel, t.id)) { if (sel !== 'snatch') sel = 'snatch'; }
  });
  window.addEventListener('keydown', (e) => {
    const k = Object.keys(D.SKILLS).find((id) => D.SKILLS[id].key === e.key);
    if (k) sel = k;
  });

  function hud() {
    const left = Math.max(0, s.dawn - s.t);
    $('dawn').style.width = (100 * left / s.dawn) + '%'; $('dawnN').textContent = Math.ceil(left) + '초';
    $('esc').textContent = s.escaped + '명'; $('sus').textContent = s.escaped ? '의심 +' + s.escaped * 5 : '의심 그대로';
    const pips = $('blood');
    if (pips.children.length !== s.maxBlood) { pips.textContent = ''; for (let i = 0; i < s.maxBlood; i++) pips.appendChild(el('i')); }
    for (let i = 0; i < s.maxBlood; i++) pips.children[i].className = i < s.blood ? 'on' : '';
    Object.keys(D.SKILLS).forEach((k) => {
      const b = $('sk-' + k), sk = D.SKILLS[k];
      b.className = 'skill' + (sel === k ? ' sel' : '') + (s.cd[k] > 0 || s.blood < sk.blood ? ' wait' : '');
      b.lastChild.style.width = (100 * s.cd[k] / sk.cd) + '%';
    });
    const h = $('hint'); h.className = 'hint';
    if (!s.started || s.over) { h.textContent = ''; return; }
    const sk = D.SKILLS[sel];
    const t = mouse.on ? pickAt(mouse, sk.target) : null;
    if (s.blood < sk.blood) { h.textContent = sk.name + ': 피가 모자라요. 낚아채면 피가 차요.'; h.classList.add('bad'); }
    else if (sel === 'snatch' && t) {
      if (D.isLit(s, t)) { h.textContent = t.name + (s.blood < 2 ? ': 불빛 안이에요. 피가 2는 있어야 낚아챌 수 있어요.' : ': 불빛 안이에요. 낚아채면 피 2를 잃고, 본 적이 달아나요.'); h.classList.add('bad'); }
      else { h.textContent = t.name + ': 어둠 속이에요. 낚아챌 수 있어요.'; h.classList.add('good'); }
    } else if (sel === 'snatch') h.textContent = '낚아채기: 어둠 속의 적을 누르세요.';
    else if (sel === 'bats') h.textContent = '박쥐 떼: 모닥불, 횃불잡이, 꽂힌 횃불 중 하나를 누르세요.';
    else if (sel === 'whisper') h.textContent = '속삭임: 불러낼 적을 누르세요 (두목과 사냥꾼은 안 넘어가요).';
    else h.textContent = '피의 가호: 동료를 누르세요.';
  }

  function draw(now) {
    g.fillStyle = '#17131f'; g.fillRect(0, 0, D.W, D.H);
    // 나무 그림자 (고정 무늬)
    g.fillStyle = '#120f19';
    for (let i = 0; i < 26; i++) { const x = (i * 137) % D.W, y = 40 + (i * 89) % (D.H - 60); g.beginPath(); g.arc(x, y, 14 + (i % 4) * 5, 0, 7); g.fill(); }
    // 불빛
    const L = D.lights(s);
    L.forEach((l) => {
      const f = calm ? 1 : 1 + Math.sin(now / 140 + l.x) * 0.025;
      const gr = g.createRadialGradient(l.x, l.y, 4, l.x, l.y, l.r * f);
      { gr.addColorStop(0, 'rgba(255, 196, 110, 0.55)'); gr.addColorStop(0.75, 'rgba(230, 140, 60, 0.20)'); gr.addColorStop(1, 'rgba(230, 140, 60, 0)'); }
      g.fillStyle = gr; g.beginPath(); g.arc(l.x, l.y, l.r * f, 0, 7); g.fill();
      g.strokeStyle = 'rgba(255, 196, 110, 0.35)'; g.setLineDash([4, 6]); g.beginPath(); g.arc(l.x, l.y, l.r, 0, 7); g.stroke(); g.setLineDash([]);
    });
    // 꽂힌 횃불 (사냥꾼이 던진 것)
    s.flares.forEach((f) => {
      if (f.delay > 0) { const k = 1 - f.delay / 0.7; const x = f.fx + (f.x - f.fx) * k, y = f.fy + (f.y - f.fy) * k - Math.sin(k * Math.PI) * 60; g.fillStyle = '#ffcf6b'; g.beginPath(); g.arc(x, y, 5, 0, 7); g.fill(); return; }
      g.strokeStyle = '#8a6a4a'; g.lineWidth = 3; g.beginPath(); g.moveTo(f.x, f.y + 10); g.lineTo(f.x, f.y - 6); g.stroke(); g.lineWidth = 1;
      g.fillStyle = '#ffcf6b'; g.beginPath(); g.arc(f.x, f.y - 9, 5, 0, 7); g.fill();
      label(f.x, f.y + 24, Math.ceil(f.life) + '초', '#f0d2bd');
    });
    // 모닥불
    g.fillStyle = s.fireOff > 0 ? '#4a4038' : '#ffb347'; g.beginPath(); g.moveTo(D.FIRE.x, D.FIRE.y - 14); g.lineTo(D.FIRE.x + 10, D.FIRE.y + 8); g.lineTo(D.FIRE.x - 10, D.FIRE.y + 8); g.closePath(); g.fill();
    if (s.fireOff > 0) label(D.FIRE.x, D.FIRE.y + 24, '꺼짐 ' + Math.ceil(s.fireOff) + '초', '#a79db3');
    if (sel === 'bats' && D.ready(s, 'bats')) D.lightSources(s).forEach((l) => { if (!l.off) ring(l.x, l.y, 22, '#d9ad55'); });

    s.units.forEach((u) => {
      if (u.gone) return;
      if (u.dead) { g.fillStyle = 'rgba(160,150,170,0.25)'; g.fillRect(u.x - 8, u.y - 2, 16, 4); return; }
      const lit = D.isLit(s, u);
      const ally = u.side === 'ally';
      g.globalAlpha = ally || lit ? 1 : 0.8;
      g.fillStyle = u.flash > 0 ? '#fff' : ally ? '#8fb3d9' : u.hunter ? '#e8d9a8' : lit ? '#d99a72' : '#8a6a5c';
      if (ally) { g.beginPath(); g.arc(u.x, u.y, 11, 0, 7); g.fill(); }
      else { const z = u.id === 'boss' ? 15 : 11; g.fillRect(u.x - z, u.y - z, z * 2, z * 2); }
      g.globalAlpha = 1;
      if (u.flee) { g.font = '700 18px "Gowun Batang", serif'; g.textAlign = 'center'; g.fillStyle = '#ffd76b'; g.fillText('!', u.x, u.y - 32); }
      if (u.torch) { g.fillStyle = u.torchOff > 0 ? '#5a5048' : '#ffcf6b'; g.beginPath(); g.arc(u.x + 12, u.y - 13, 4, 0, 7); g.fill(); }
      if (u.hunter) { g.fillStyle = s.throwCd > 0 ? '#5a5048' : '#ffcf6b'; g.beginPath(); g.arc(u.x - 12, u.y - 13, 4, 0, 7); g.fill(); }
      if (u.kind === 'ranged') { g.strokeStyle = '#17131f'; g.lineWidth = 2; g.beginPath(); g.arc(u.x, u.y, 5, -1.2, 1.2); g.stroke(); g.lineWidth = 1; }
      if (u.haste > 0) ring(u.x, u.y, 15, '#9be0a0');
      if (u.lured > 0) ring(u.x, u.y, 17, '#d59be0');
      if (!ally && sel === 'snatch' && D.ready(s, 'snatch')) ring(u.x, u.y, 19, lit ? 'rgba(255,107,122,0.35)' : '#ff6b7a', !lit);
      if (ally && sel === 'bless' && D.ready(s, 'bless')) ring(u.x, u.y, 18, '#9be0a0');
      // HP
      const w = u.id === 'boss' ? 40 : 30;
      g.fillStyle = '#0c0a10'; g.fillRect(u.x - w / 2, u.y - 26, w, 4);
      g.fillStyle = ally ? '#6fbf73' : '#c22a3a'; g.fillRect(u.x - w / 2, u.y - 26, w * u.hp / u.max, 4);
      label(u.x, u.y + 26, u.name, ally ? '#c9dcf0' : lit ? '#f0d2bd' : '#a79db3');
    });

    s.fx.forEach((f) => {
      if (f.t === 'num') { g.font = '700 15px "Gowun Batang", serif'; g.textAlign = 'center'; g.fillStyle = f.c; g.globalAlpha = Math.min(1, f.life * 2); g.fillText(f.text, f.x, f.y - (1 - f.life) * 16); g.globalAlpha = 1; }
      else if (f.t === 'shot') { g.strokeStyle = f.c; g.beginPath(); g.moveTo(f.x, f.y); g.lineTo(f.x2, f.y2); g.stroke(); }
      else if (f.t === 'slash') { g.strokeStyle = f.c; g.lineWidth = 2; g.beginPath(); g.moveTo(f.x - 9, f.y - 9); g.lineTo(f.x + 9, f.y + 9); g.stroke(); g.lineWidth = 1; }
      else if (f.t === 'claw') { g.strokeStyle = '#ff3b52'; g.lineWidth = 3; for (let i = -1; i <= 1; i++) { g.beginPath(); g.moveTo(f.x - 16 + i * 8, f.y - 20); g.lineTo(f.x + 4 + i * 8, f.y + 20); g.stroke(); } g.lineWidth = 1; }
      else if (f.t === 'bats') { g.fillStyle = '#05040a'; for (let i = 0; i < 9; i++) { const a = i * 0.7 + f.life * 6, rr = 14 + i * 4; g.beginPath(); g.arc(f.x + Math.cos(a) * rr, f.y + Math.sin(a) * rr, 4, 0, 7); g.fill(); } }
    });
    // 영주의 눈 (마우스를 따라다님)
    if (s.started && !s.over) {
      const e = s.eye;
      g.fillStyle = '#ff3b52';
      g.beginPath(); g.ellipse(e.x - 6, e.y - 22, 4, 2, 0.3, 0, 7); g.fill();
      g.beginPath(); g.ellipse(e.x + 6, e.y - 22, 4, 2, -0.3, 0, 7); g.fill();
    }
  }
  function ring(x, y, r, c, dash) { g.strokeStyle = c; g.lineWidth = 2; if (dash) g.setLineDash([5, 4]); g.beginPath(); g.arc(x, y, r, 0, 7); g.stroke(); g.setLineDash([]); g.lineWidth = 1; }
  function label(x, y, t, c) { g.font = '12px "IBM Plex Sans KR", sans-serif'; g.textAlign = 'center'; g.fillStyle = c; g.fillText(t, x, y); }

  function frame(now) {
    requestAnimationFrame(frame);
    const dt = Math.min(0.05, (now - last) / 1000); last = now;
    const was = s.over;
    D.step(s, dt);
    if (s.over && !was) cover();
    draw(now); hud();
  }

  const hot = window.claude && window.claude.hot;
  if (hot && hot.snapshot) hot.snapshot(() => s);
  if (hot && hot.ready) hot.ready((d) => { boot(d); requestAnimationFrame(frame); });
  else { boot(hot && hot.data ? hot.data : null); requestAnimationFrame(frame); }
})();
