/**
 * RC807 · TiltPhysics 纯 TS 自检（Node 直接加载 entry/src/main/ets/core/TiltPhysics.ets，去类型后执行）
 * 用法：node tools/tilt_selftest.cjs
 * 验收：末行 TILT_SELFTEST PASS <p>/<t>；任一失败 exit 1。
 */
'use strict';
const fs = require('fs');
const path = require('path');
const ROOT = path.resolve(__dirname, '..');
const SRC = path.join(ROOT, 'entry', 'src', 'main', 'ets', 'core', 'TiltPhysics.ets');

function loadClass() {
  let s = fs.readFileSync(SRC, 'utf8');
  s = s.replace(/^\/\*\*[\s\S]*?\*\//, '');
  s = s.replace(/^\s*\/\*\*[\s\S]*?\*\//gm, '');
  s = s.replace(/:\s*number\[\]/g, '');
  s = s.replace(/:\s*number/g, '');
  s = s.replace(/:\s*boolean/g, '');
  s = s.replace(/:\s*void/g, '');
  s = s.replace(/\bprivate\s+/g, '');
  s = s.replace(/new Array<number>\(/g, 'new Array(');
  s = s.replace(/Array<number>/g, '');
  s = s.replace(/\bexport\s+class\s+/g, 'class ');
  s += '\nmodule.exports = { TiltPhysics };\n';
  const tmp = path.join(require('os').tmpdir(), 'tilt_selftest_loaded.js');
  fs.writeFileSync(tmp, s, 'utf8');
  delete require.cache[require.resolve(tmp)];
  return require(tmp).TiltPhysics;
}
const TP = loadClass();
const DT30 = 1 / 30, DT60 = 1 / 60, DT120 = 1 / 120, DT10 = 0.1;
let pass = 0, fail = 0;
const fails = [];
function chk(name, cond, detail) {
  if (cond) { pass++; } else { fail++; fails.push(name + ' :: ' + (detail || '')); }
  console.log((cond ? 'PASS ' : 'FAIL ') + name + (detail ? ' | ' + detail : ''));
}
function stats(p) {
  const n = p.n, rr = p.r * 2, half = p.token * 0.5;
  let maxSp = 0, ke = 0, moving = 0;
  for (let i = 0; i < n; i++) {
    const sp = Math.hypot(p.vx[i], p.vy[i]);
    if (sp > maxSp) maxSp = sp;
    ke += 0.5 * sp * sp;
    if (sp > 10) moving++;
  }
  let ovPairs = 0, deepPairs = 0, coincident = 0, minDist = 1e9, maxPen = 0;
  for (let i = 0; i < n; i++) {
    for (let j = i + 1; j < n; j++) {
      const d = Math.hypot(p.x[j] - p.x[i], p.y[j] - p.y[i]);
      if (d < minDist) minDist = d;
      if (d < 0.5) coincident++;
      if (d < rr * 0.995) {
        ovPairs++;
        const pen = (rr - d) / rr;
        if (pen > maxPen) maxPen = pen;
        if (pen > 0.3) deepPairs++;
      }
    }
  }
  let maxOut = 0, maxAreaErr = 0, maxSq = 0, sumSq = 0, minS = 1e9, maxS = -1e9;
  let bad = 0;
  for (let i = 0; i < n; i++) {
    if (!isFinite(p.x[i]) || !isFinite(p.y[i]) || !isFinite(p.sx ? p.sx[i] : 1)) bad++;
    const sx = 1 + (p.sqx[i] || 0), sy = 1 + (p.sqy[i] || 0);
    const l = p.x[i] - half * sx, r2 = p.x[i] + half * sx;
    const t = p.y[i] - half * sy, b = p.y[i] + half * sy;
    const out = Math.max(0, -l, r2 - p.w, -t, b - p.h);
    if (out > maxOut) maxOut = out;
    const ae = Math.abs(sx * sy - 1);
    if (ae > maxAreaErr) maxAreaErr = ae;
    const q = Math.abs(p.sq[i] || 0);
    if (q > maxSq) maxSq = q;
    sumSq += q;
    if (sx < minS) minS = sx; if (sx > maxS) maxS = sx;
  }
  return { maxSp, ke, moving, ovPairs, deepPairs, coincident, minDist, maxPen, maxOut, maxAreaErr, maxSq, meanSq: sumSq / Math.max(1, n), minS, maxS, bad };
}
function run(p, fps, secs, gx, gy) {
  const dt = 1 / fps, frames = Math.round(secs * fps);
  const t0 = Date.now();
  for (let f = 0; f < frames; f++) p.step(dt, gx, gy);
  return Date.now() - t0;
}
function posRmsd(a, b) {
  let sum = 0;
  for (let i = 0; i < a.n; i++) {
    const dx = a.x[i] - b.x[i], dy = a.y[i] - b.y[i];
    sum += dx * dx + dy * dy;
  }
  return Math.sqrt(sum / Math.max(1, a.n));
}
function make(trayW, trayH, count, jelly) {
  const p = new TP();
  const sz = TP.tokenFor(count, trayW, trayH);
  p.setup(count, trayW, trayH, sz, jelly);
  return p;
}

// T1: scatter 初始铺排：无裁切、无重叠、零初速
{
  const trays = [[360, 520], [360, 380], [800, 600], [320, 260]];
  const counts = [12, 40, 100, 200, 457];
  let ok = true, detail = [];
  for (const [w, h] of trays) {
    for (const c of counts) {
      for (const jelly of [true, false]) {
        const p = make(w, h, c, jelly);
        const st = stats(p);
        const m = p.wallMargin();
        let inB = true;
        for (let i = 0; i < p.n; i++) {
          if (p.x[i] < m - 0.01 || p.x[i] > w - m + 0.01 || p.y[i] < m - 0.01 || p.y[i] > h - m + 0.01) inB = false;
        }
        if (!(st.ovPairs === 0 && st.maxOut <= 0.01 && inB && st.maxSp === 0)) {
          ok = false;
          detail.push(w + 'x' + h + ' n=' + c + ' jelly=' + jelly + ' token=' + p.token + ' ov=' + st.ovPairs + ' out=' + st.maxOut.toFixed(2) + ' inB=' + inB);
        }
      }
    }
  }
  chk('T1 scatter_clean_20cases', ok, ok ? 'no overlap / no clip / zero speed' : detail.join('; '));
}

// T2: 457 果冻/非果冻 360x520 30fps 10s 稳态 + 全程面积保持/挤压激励
{
  for (const jelly of [true, false]) {
    const p = make(360, 520, 457, jelly);
    const sz = p.token;
    let peakSq = 0, maxAreaErr = 0, sawPos = false;
    const t0 = Date.now();
    for (let f = 0; f < 300; f++) {
      p.step(DT30, 0, 1);
      for (let i = 0; i < p.n; i++) {
        const q = p.sq[i];
        if (q > 0.05) sawPos = true;
        if (q > peakSq) peakSq = q;
        const sx = 1 + p.sqx[i], sy = 1 + p.sqy[i];
        const ae = Math.abs(sx * sy - 1);
        if (ae > maxAreaErr) maxAreaErr = ae;
      }
    }
    const ms = Date.now() - t0;
    const st = stats(p);
    const tag = jelly ? 'jelly' : 'solid';
    chk('T2 settle_' + tag + '_457_360x520', p.sleeping && st.maxSp < 8 && st.coincident === 0 && st.maxPen < 0.05 && st.maxOut <= 0.05 && st.meanSq < 0.02 && st.bad === 0 && sawPos && maxAreaErr < 0.01,
      'token=' + sz + ' rr=' + (2 * p.r).toFixed(2) + ' ms=' + ms + ' sleeping=' + p.sleeping + ' maxSp=' + st.maxSp.toFixed(2) + ' coincident=' + st.coincident + ' maxPen=' + (st.maxPen * 100).toFixed(2) + '% minDist/rr=' + (st.minDist / (2 * p.r)).toFixed(4) + ' maxOut=' + st.maxOut.toFixed(3) + ' meanSq=' + st.meanSq.toFixed(4) + ' peakSq=' + peakSq.toFixed(2) + ' areaErr=' + maxAreaErr.toFixed(5) + ' KE=' + st.ke.toFixed(1) + ' steps=' + p.stepsTotal);
  }
}

// T3: 其它托盘 457 果冻 10s 稳态
{
  const trays = [[360, 380], [320, 260], [800, 600]];
  for (const [w, h] of trays) {
    const p = make(w, h, 457, true);
    const ms = run(p, 30, 10, 0, 1);
    const st = stats(p);
    chk('T3 settle_jelly_457_' + w + 'x' + h, p.sleeping && st.maxSp < 8 && st.coincident === 0 && st.maxPen < 0.05 && st.maxOut <= 0.05 && st.meanSq < 0.02,
      'token=' + p.token + ' ms=' + ms + ' sleeping=' + p.sleeping + ' maxSp=' + st.maxSp.toFixed(2) + ' coincident=' + st.coincident + ' maxPen=' + (st.maxPen * 100).toFixed(2) + '% maxOut=' + st.maxOut.toFixed(3) + ' meanSq=' + st.meanSq.toFixed(4));
  }
}

// T4: 帧率无关（30/60/120/10fps 同墙钟 4s，n=100，斜重力）
{
  const mk = () => make(360, 520, 100, true);
  const a = mk(); run(a, 30, 4, 0.35, 0.9367);
  const b = mk(); run(b, 60, 4, 0.35, 0.9367);
  const c = mk(); run(c, 120, 4, 0.35, 0.9367);
  const d = mk(); run(d, 10, 4, 0.35, 0.9367);
  const r30 = posRmsd(a, b), r120 = posRmsd(c, b), r10 = posRmsd(d, b);
  chk('T4 framerate_independent', r30 < 0.5 && r120 < 0.5 && r10 < 0.5, 'rmsd30=' + r30.toFixed(4) + ' rmsd120=' + r120.toFixed(4) + ' rmsd10=' + r10.toFixed(4) + ' steps=' + a.stepsTotal + '/' + b.stepsTotal + '/' + c.stepsTotal + '/' + d.stepsTotal);
}

// T5: 面积保持 + 冲击回弹后再次休眠 + 形变边界
{
  const p = make(360, 520, 60, true);
  run(p, 30, 2.5, 0, 1);
  let maxArea = 0, minSx = 9, maxSx = -9, sawBounce = false;
  for (let f = 0; f < 30; f++) {
    p.step(DT30, 0, 1);
    for (let i = 0; i < p.n; i++) {
      const sx = 1 + p.sqx[i], sy = 1 + p.sqy[i];
      maxArea = Math.max(maxArea, Math.abs(sx * sy - 1));
      if (sx < minSx) minSx = sx; if (sx > maxSx) maxSx = sx;
      if (p.sq[i] < -0.005) sawBounce = true;
    }
  }
  const kickRes = (() => {
    p.kick(0, 420, -260);
    let maxA2 = 0, sawNeg = false, sleptAt = -1;
    for (let f = 0; f < 150; f++) {
      p.step(DT30, 0, 1);
      for (let i = 0; i < p.n; i++) {
        const sx = 1 + p.sqx[i], sy = 1 + p.sqy[i];
        maxA2 = Math.max(maxA2, Math.abs(sx * sy - 1));
        if (p.sq[i] < -0.01) sawNeg = true;
      }
      if (p.sleeping && sleptAt < 0) sleptAt = f;
    }
    return { maxA2, sawNeg, sleptAt, sleeping: p.sleeping };
  })();
  chk('T5 area_preserve_overshoot_resleep', maxArea < 0.02 && kickRes.maxA2 < 0.02 && kickRes.sawNeg && kickRes.sleptAt >= 0 && minSx > 0.7 && maxSx < 1.4,
    'maxArea=' + maxArea.toFixed(5) + ' maxA2=' + kickRes.maxA2.toFixed(5) + ' sxRange=' + minSx.toFixed(3) + '..' + maxSx.toFixed(3) + ' kickOvershoot=' + kickRes.sawNeg + ' resleepFrame=' + kickRes.sleptAt);
}

// T6: 重力方向变化唤醒并滚向新底部
{
  const p = make(360, 520, 80, true);
  run(p, 30, 6, 0, 1);
  const slept = p.sleeping;
  let meanX0 = 0; for (let i = 0; i < p.n; i++) meanX0 += p.x[i]; meanX0 /= p.n;
  p.step(DT30, -1, 0);
  const woke = !p.sleeping;
  run(p, 30, 2.5, -1, 0);
  let meanX1 = 0; for (let i = 0; i < p.n; i++) meanX1 += p.x[i]; meanX1 /= p.n;
  chk('T6 wake_on_gravity_change', slept && woke && meanX1 < meanX0 - 30, 'slept=' + slept + ' woke=' + woke + ' meanX ' + meanX0.toFixed(1) + ' -> ' + meanX1.toFixed(1));
}

// T7: 确定性（同输入同输出）
{
  const a = make(360, 520, 120, true); const b = make(360, 520, 120, true);
  run(a, 30, 2, 0.2, 0.9798); run(b, 30, 2, 0.2, 0.9798);
  const r = posRmsd(a, b);
  chk('T7 deterministic', r === 0, 'rmsd=' + r);
}

// T8: 休眠后 step 不再推进（moved=false, stepsTotal 不变）
{
  const p = make(360, 520, 60, true);
  run(p, 30, 6, 0, 1);
  const st0 = p.stepsTotal;
  p.step(DT30, 0, 1); p.step(DT30, 0, 1);
  chk('T8 sleep_idle', p.sleeping && !p.moved && p.stepsTotal === st0, 'sleeping=' + p.sleeping + ' moved=' + p.moved + ' stepsDelta=' + (p.stepsTotal - st0));
}

// T9: 457 性能（30fps 10s 果冻，计算耗时）
{
  const p = make(360, 520, 457, true);
  const ms = run(p, 30, 10, 0, 1);
  chk('T9 perf_457_10s', ms < 4000, 'wallMs=' + ms + ' perFrameMs=' + (ms / 300).toFixed(2));
}

console.log('TILT_SELFTEST ' + (fail === 0 ? 'PASS' : 'FAIL') + ' ' + pass + '/' + (pass + fail));
if (fail > 0) {
  console.log('FAILURES:\n' + fails.join('\n'));
  process.exit(1);
}
