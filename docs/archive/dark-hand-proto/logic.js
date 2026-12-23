// 어둠 속의 손 시안 · 규칙 (화면 없이도 돌아감: node sim.js)
(function (root) {
  'use strict';
  const W = 900, H = 500;
  const VERSION = 3;
  const FIRE = { x: 640, y: 250, r: 150 };
  const SKILLS = {
    snatch: { key: '1', name: '낚아채기', cd: 3, blood: 0, target: 'enemy', text: '어둠 속의 적을 낚아채 피해 40, 피 +1 (쓰러뜨리면 +2 더). 불빛 안에서는 피 2를 잃고, 본 적이 달아남' },
    bats: { key: '2', name: '박쥐 떼', cd: 8, blood: 2, target: 'light', text: '모닥불 · 횃불 하나를 6초 동안 끔. 꽂힌 횃불은 아주 꺼짐' },
    whisper: { key: '3', name: '속삭임', cd: 10, blood: 3, target: 'enemy', text: '적 하나가 4초 동안 홀린 듯 어둠 쪽으로 걸어 나옴' },
    bless: { key: '4', name: '피의 가호', cd: 9, blood: 3, target: 'ally', text: '동료 하나의 HP 60 회복, 5초 동안 공격이 빨라짐' },
  };

  function rng(seed) { let a = seed >>> 0; return function () { a = (a + 0x6d2b79f5) >>> 0; let t = a; t = Math.imul(t ^ (t >>> 15), t | 1); t ^= t + Math.imul(t ^ (t >>> 7), t | 61); return ((t ^ (t >>> 14)) >>> 0) / 4294967296; }; }

  function U(o) { return Object.assign({ cdn: 0, torch: 0, torchOff: 0, lured: 0, haste: 0, dead: false, flash: 0, hold: false, leash: 0, follow: null, wake: false, flee: false, gone: false, hunter: false, brave: false }, o, { max: o.hp, hx: o.x, hy: o.y }); }

  function newGame(seed) {
    const r = rng(seed || 1);
    const j = () => (r() - 0.5) * 30;
    return {
      v: VERSION,
      t: 0, dawn: 75, blood: 4, maxBlood: 10, escaped: 0, hunterAt: 8, throwCd: 0, flares: [], flareN: 0, eye: { x: 200, y: 120 }, over: null, started: false,
      fireOff: 0, kills: 0, downed: 0, snatches: 0, litSnatches: 0,
      cd: { snatch: 0, bats: 0, whisper: 0, bless: 0 },
      fx: [], log: [],
      units: [
        U({ id: 'volk', name: '볼크', side: 'ally', kind: 'melee', x: 300 + j(), y: 215 + j(), hp: 380, atk: 11, rate: 1.0, range: 30, speed: 70 }),
        U({ id: 'garet', name: '가렛', side: 'ally', kind: 'melee', x: 305 + j(), y: 300 + j(), hp: 280, atk: 12, rate: 1.0, range: 30, speed: 75 }),
        U({ id: 'lira', name: '리라', side: 'ally', kind: 'ranged', x: 220 + j(), y: 255 + j(), hp: 150, atk: 9, rate: 0.9, range: 190, speed: 70 }),
        U({ id: 'thug1', name: '칼잡이', side: 'enemy', kind: 'melee', x: 560 + j(), y: 190 + j(), hp: 170, atk: 11, rate: 1.1, range: 30, speed: 80 }),
        U({ id: 'thug2', name: '칼잡이', side: 'enemy', kind: 'melee', x: 565 + j(), y: 320 + j(), hp: 170, atk: 11, rate: 1.1, range: 30, speed: 80 }),
        U({ id: 'look', name: '횃불잡이', side: 'enemy', kind: 'melee', x: 600 + j(), y: 255 + j(), hp: 110, atk: 6, rate: 1.2, range: 30, speed: 85, torch: 95, follow: 'thug1' }),
        U({ id: 'archer', name: '궁수', side: 'enemy', kind: 'ranged', x: 690 + j(), y: 200 + j(), hp: 100, atk: 10, rate: 1.2, range: 230, speed: 60, leash: 110 }),
        U({ id: 'boss', name: '두목', side: 'enemy', kind: 'melee', x: 700 + j(), y: 280 + j(), hp: 460, atk: 22, rate: 1.4, range: 34, speed: 62, hold: true, brave: true }),
      ],
    };
  }

  const dist = (a, b) => Math.hypot(a.x - b.x, a.y - b.y);
  const live = (s, side) => s.units.filter((u) => !u.dead && !u.gone && u.side === side);
  const get = (s, id) => s.units.find((u) => u.id === id);

  function lights(s) {
    const out = [];
    if (s.fireOff <= 0) out.push({ id: 'fire', x: FIRE.x, y: FIRE.y, r: FIRE.r });
    s.units.forEach((u) => { if (!u.dead && !u.gone && u.torch && u.torchOff <= 0) out.push({ id: u.id, x: u.x, y: u.y, r: u.torch }); });
    s.flares.forEach((f) => { if (f.delay <= 0) out.push({ id: f.id, x: f.x, y: f.y, r: f.r, flare: true }); });
    return out;
  }
  function lightSources(s) { // 꺼진 것도 포함 (박쥐 떼 대상)
    const out = [{ id: 'fire', x: FIRE.x, y: FIRE.y, r: FIRE.r, off: s.fireOff > 0 }];
    s.units.forEach((u) => { if (!u.dead && !u.gone && u.torch) out.push({ id: u.id, x: u.x, y: u.y, r: u.torch, off: u.torchOff > 0 }); });
    s.flares.forEach((f) => { if (f.delay <= 0) out.push({ id: f.id, x: f.x, y: f.y, r: f.r, off: false }); });
    return out;
  }
  function isLit(s, p) { return lights(s).some((l) => Math.hypot(l.x - p.x, l.y - p.y) < l.r); }

  function moveTo(u, x, y, dt, mult) {
    const dx = x - u.x, dy = y - u.y, d = Math.hypot(dx, dy);
    if (d < 1) return;
    const step = Math.min(d, u.speed * (mult || 1) * dt);
    u.x = Math.max(16, Math.min(W - 16, u.x + dx / d * step));
    u.y = Math.max(40, Math.min(H - 16, u.y + dy / d * step));
  }
  function nearest(u, list) { let best = null, bd = 1e9; list.forEach((o) => { const d = dist(u, o); if (d < bd) { bd = d; best = o; } }); return best; }

  function hurt(s, t, n, by) {
    t.hp = Math.max(0, t.hp - n); t.flash = 0.15; t.wake = true;
    s.fx.push({ t: 'num', x: t.x, y: t.y - 18, text: '-' + n, life: 0.7, c: t.side === 'ally' ? '#ffb3a8' : '#ffe1a8' });
    if (t.hp === 0) {
      t.dead = true;
      if (t.side === 'enemy') s.kills += 1; else s.downed += 1;
      s.fx.push({ t: 'num', x: t.x, y: t.y - 34, text: t.side === 'enemy' ? '쓰러짐' : t.name + ' 부상', life: 1.1, c: '#fff' });
    }
    return t.dead;
  }

  function step(s, dt) {
    if (s.over || !s.started) return;
    s.t += dt;
    Object.keys(s.cd).forEach((k) => { s.cd[k] = Math.max(0, s.cd[k] - dt); });
    s.fireOff = Math.max(0, s.fireOff - dt);
    s.fx.forEach((f) => { f.life -= dt; }); s.fx = s.fx.filter((f) => f.life > 0);
    if (s.hunterAt && s.t >= s.hunterAt) {
      s.hunterAt = 0;
      s.units.push(U({ id: 'hunter', name: '사냥꾼', side: 'enemy', kind: 'melee', x: W - 20, y: 120, hp: 150, atk: 6, rate: 1.2, range: 30, speed: 70, hunter: true, brave: true }));
      s.fx.push({ t: 'num', x: W - 120, y: 100, text: '횃불 든 사냥꾼이 왔다', life: 2.2, c: '#ffd76b' });
    }
    s.throwCd = Math.max(0, s.throwCd - dt);
    s.flares.forEach((f) => { if (f.delay > 0) f.delay -= dt; else f.life -= dt; });
    s.flares = s.flares.filter((f) => f.life > 0);
    const allies = live(s, 'ally'), foes = live(s, 'enemy');
    const few = foes.filter((e) => !e.hold && !e.hunter && !e.flee).length <= 1;
    s.units.forEach((u) => {
      if (u.dead || u.gone) return;
      u.cdn = Math.max(0, u.cdn - dt * (u.haste > 0 ? 1.6 : 1));
      u.flash = Math.max(0, u.flash - dt); u.torchOff = Math.max(0, u.torchOff - dt); u.haste = Math.max(0, u.haste - dt);
      const opp = u.side === 'ally' ? foes : allies;
      if (u.hunter) {                                                                        // 사냥꾼: 불 곁에 서서 횃불을 던짐. 붙은 동료만 때림
        if (Math.hypot(u.x - 735, u.y - 170) > 6) moveTo(u, 735, 170, dt);
        const near = nearest(u, opp);
        if (near && dist(u, near) <= u.range && u.cdn <= 0) { u.cdn = u.rate; hurt(s, near, u.atk, u); }
        return;
      }
      if (u.flee) {                                                                          // 목격자: 가까운 지도 끝으로 달아남
        if (u.startle > 0) { u.startle -= dt; return; }                                       // 놀라서 잠깐 굳음
        const ex = u.x > W / 2 ? W + 30 : -30;
        const toSide = Math.abs(ex - u.x), toTop = u.y, toBot = H - u.y;
        if (toSide <= toTop && toSide <= toBot) u.x += Math.sign(ex - u.x) * u.speed * 0.8 * dt;
        else u.y += (toTop < toBot ? -1 : 1) * u.speed * 0.8 * dt;
        if (u.x < 0 || u.x > W || u.y < 20 || u.y > H) { u.gone = true; s.escaped += 1; s.fx.push({ t: 'num', x: Math.max(60, Math.min(W - 60, u.x)), y: Math.max(50, Math.min(H - 20, u.y)), text: '달아났다 · 의심 +5', life: 1.6, c: '#ff6b7a' }); }
        return;
      }
      if (u.lured > 0) { // 홀림: 불에서 멀어지는 쪽 (왼쪽 어둠)으로
        u.lured -= dt;
        const dx = u.x - FIRE.x, dy = u.y - FIRE.y, d = Math.hypot(dx, dy) || 1;
        moveTo(u, u.x + (dx / d - 0.8) * 100, u.y + dy / d * 60, dt, 1.2);
        return;
      }
      const tg = nearest(u, opp);
      if (!tg) return;
      const d = dist(u, tg);
      if (u.side === 'enemy') {
        if (u.hold && !u.wake && !few && d > 150) return;                // 두목: 부하가 남아 있으면 불 곁
        if (u.follow && !get(s, u.follow).dead && !u.wake) {             // 횃불잡이: 칼잡이를 따라다니며 비춤
          const f = get(s, u.follow);
          if (dist(u, f) > 45) moveTo(u, f.x + 30, f.y + 18, dt);
          if (d <= u.range && u.cdn <= 0) { u.cdn = u.rate; hurt(s, tg, u.atk, u); }
          return;
        }
        if (u.leash) {                                                   // 궁수: 불빛 밖으로 안 나옴
          if (d > u.range) { const nx = u.x + (tg.x - u.x) / d * 20, ny = u.y + (tg.y - u.y) / d * 20; if (Math.hypot(nx - FIRE.x, ny - FIRE.y) < u.leash) moveTo(u, nx, ny, dt); }
          else if (u.cdn <= 0) { u.cdn = u.rate; s.fx.push({ t: 'shot', x: u.x, y: u.y, x2: tg.x, y2: tg.y, life: 0.15, c: '#e7b58a' }); hurt(s, tg, u.atk, u); }
          return;
        }
      } else if (!s.engaged && d > 260 && s.t < 4) { return; }           // 아군: 처음엔 어둠 속에서 기다림
      if (d > u.range) moveTo(u, tg.x, tg.y, dt);
      else if (u.cdn <= 0) {
        u.cdn = u.rate;
        if (u.kind === 'ranged') s.fx.push({ t: 'shot', x: u.x, y: u.y, x2: tg.x, y2: tg.y, life: 0.15, c: u.side === 'ally' ? '#a9c8ea' : '#e7b58a' });
        else s.fx.push({ t: 'slash', x: tg.x, y: tg.y, life: 0.15, c: '#fff' });
        hurt(s, tg, u.atk, u);
      }
    });
    // 겹침 풀기
    const L = s.units.filter((u) => !u.dead && !u.gone && !u.flee);
    for (let i = 0; i < L.length; i++) for (let k = i + 1; k < L.length; k++) {
      const a = L[i], b = L[k], d = dist(a, b);
      if (d < 24 && d > 0.01) { const p = (24 - d) / 2; const nx = (a.x - b.x) / d, ny = (a.y - b.y) / d; a.x += nx * p; a.y += ny * p; b.x -= nx * p; b.y -= ny * p; }
    }
    if (live(s, 'enemy').length === 0) s.over = 'win';
    else if (live(s, 'ally').length === 0) s.over = 'wipe';
    else if (s.t >= s.dawn) s.over = 'dawn';
  }

  function ready(s, k) { return !s.over && s.started && s.cd[k] <= 0 && s.blood >= SKILLS[k].blood; }

  // 스킬 쓰기. 돌려주는 값: true = 씀
  function cast(s, k, targetId) {
    if (!ready(s, k)) return false;
    const sk = SKILLS[k];
    if (k === 'bats') {
      if (targetId === 'fire') { if (s.fireOff > 0) return false; s.fireOff = 6; s.fx.push({ t: 'bats', x: FIRE.x, y: FIRE.y, life: 0.9 }); }
      else if (String(targetId).indexOf('flare') === 0) { const f = s.flares.find((x) => x.id === targetId); if (!f) return false; s.fx.push({ t: 'bats', x: f.x, y: f.y, life: 0.9 }); s.flares = s.flares.filter((x) => x !== f); }
      else { const u = get(s, targetId); if (!u || u.dead || !u.torch || u.torchOff > 0) return false; u.torchOff = 6; s.fx.push({ t: 'bats', x: u.x, y: u.y, life: 0.9 }); }
    } else {
      const u = get(s, targetId);
      if (!u || u.dead || u.side !== (sk.target === 'ally' ? 'ally' : 'enemy')) return false;
      if (k === 'snatch') {
        const lit = isLit(s, u);
        if (lit && s.blood < 2) return false;
        s.eye = { x: u.x, y: u.y };
        s.snatches += 1;
        s.fx.push({ t: 'claw', x: u.x, y: u.y, life: 0.35 });
        const dead = hurt(s, u, 40, null);
        if (lit) {
          s.blood -= 2; s.litSnatches += 1;
          s.fx.push({ t: 'num', x: u.x, y: u.y - 50, text: '불에 데었다 · 피 -2', life: 1.2, c: '#ff6b7a' });
          const lts = lights(s).filter((l) => Math.hypot(l.x - u.x, l.y - u.y) < l.r);
          live(s, 'enemy').forEach((e) => {
            if (e.id === u.id || e.brave || e.flee) return;
            if (lts.some((l) => Math.hypot(l.x - e.x, l.y - e.y) < l.r)) { e.flee = true; e.startle = 0.7; e.lured = 0; s.fx.push({ t: 'num', x: e.x, y: e.y - 36, text: '봤다!', life: 1.2, c: '#ffd76b' }); }
          });
        } else s.blood = Math.min(s.maxBlood, s.blood + 1);
        if (dead) s.blood = Math.min(s.maxBlood, s.blood + 2);
        const h = get(s, 'hunter');                                      // 사냥꾼이 방금 낚아챈 자리에 횃불을 던짐
        if (h && !h.dead && s.throwCd <= 0) {
          s.throwCd = 4; s.flareN += 1;
          s.flares.push({ id: 'flare' + s.flareN, x: u.x, y: u.y, r: 75, life: 10, delay: 0.7, fx: h.x, fy: h.y });
        }
      } else if (k === 'whisper') {
        if (u.brave || u.flee) return false;
        u.lured = 4; u.wake = true; s.fx.push({ t: 'num', x: u.x, y: u.y - 34, text: '홀림', life: 1, c: '#d59be0' });
      } else if (k === 'bless') {
        u.hp = Math.min(u.max, u.hp + 60); u.haste = 5; s.fx.push({ t: 'num', x: u.x, y: u.y - 34, text: '+60', life: 1, c: '#9be0a0' });
      }
    }
    s.blood -= sk.blood; s.cd[k] = sk.cd;
    return true;
  }

  function result(s) {
    const left = Math.max(0, Math.ceil(s.dawn - s.t));
    const clean = s.over === 'win' && s.escaped === 0 && s.downed === 0;
    return { over: s.over, time: Math.round(s.t), left: left, escaped: s.escaped, suspicion: s.escaped * 5, kills: s.kills, downed: s.downed, blood: s.blood, clean: clean };
  }
  function setEye(s, x, y) { s.eye = { x: x, y: y }; }

  const api = { VERSION, W, H, FIRE, SKILLS, newGame, step, cast, ready, isLit, lights, lightSources, live, get, result, dist, setEye };
  if (typeof module !== 'undefined' && module.exports) module.exports = api; else root.Dark = api;
})(typeof window !== 'undefined' ? window : globalThis);
