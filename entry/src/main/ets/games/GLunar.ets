/**
 * #458 登月舱 Lunar Lander（经典登月舱物理街机，原创 ArkTS 实现）
 *
 * 规则（本应用明确边界）：
 *   · 单机：驾驶登月舱从高空降落到绿色着陆坪；固定步长 dt=0.05s 确定性物理，重力 g=28，推进加速度 T=72（沿机头方向），燃料消耗 10/s。
 *   · 姿态：左转/右转每次 ±12°，范围 −55° 到 +55°；点火开关推进器（再点熄火）；燃料上限按难度 140/110/80。
 *   · 着陆坪：x∈[110,200] ×1、[430,540] ×2、[760,870] ×3；其余为崎岖地形（高度 18..54）。
 *   · 着陆成功：触地瞬间落在着陆坪内，且下降速度 ≤22、|水平速度| ≤14、|倾角| ≤12°。
 *     得分 = 100×着陆坪倍率 + 柔和度 max(0,round((22−下降速度)×2)) + 倾角奖励 max(0,round((12−|倾角|)×1.5)) + 燃料奖励 round(剩余燃料×0.4)。
 *   · 坠毁：落在崎岖地形（terrain）、下降太快（speed）、倾角过大（angle）、水平速度太快（drift）、飞出边界或过高（bounds）。
 *   · 日志 LUNAR_START / LUNAR_THRUST / LUNAR_ROT / LUNAR_LAND / LUNAR_CRASH / LUNAR_RESULT / LUNARTEST。
 */
import { FontSize, Space, Palette, Theme } from '../core/Design';
import { Skin } from '../core/Skin';
import { Haptics } from '../core/Haptics';
import { TG } from '../core/GameI18n';
import { GameResult } from '../core/GameRegistry';
import { GameDiff } from '../core/GameDiff';
import { LanRace } from '../core/LanRace';

const LU_W: number = 1000;
const LU_WH: number = 560;
const LU_DT: number = 0.05;
const LU_G: number = 28;
const LU_T: number = 72;
const LU_BURN: number = 10;
const LU_ROT: number = 12;
const LU_AMAX: number = 55;
const LU_SAFE_VY: number = 22;
const LU_SAFE_VX: number = 14;
const LU_SAFE_ANG: number = 12;
const LU_PAD_X0: number[] = [110, 430, 760];
const LU_PAD_X1: number[] = [200, 540, 870];
const LU_TOP: number = 600;
const LU_CW: number = 332;
const LU_CH: number = 186;
const LU_STARS: number[][] = [[22, 26], [58, 46], [96, 18], [140, 34], [186, 20], [228, 42], [262, 16], [300, 38], [318, 62], [74, 72], [160, 68], [246, 62]];

interface LState { x: number; y: number; vx: number; vy: number; angle: number; fuel: number; thrust: boolean; running: boolean; over: boolean; success: boolean; winner: number; pad: number; score: number; ticks: number; reason: string; diff: number; }
interface LTest { pass: number; fail: number; line: string; }

function luFuelFor(diff: number): number { return diff <= 0 ? 140 : (diff === 1 ? 110 : 80); }
function luPadAt(x: number): number {
  for (let p = 0; p < 3; p++) { if (x >= LU_PAD_X0[p] && x <= LU_PAD_X1[p]) { return p; } }
  return -1;
}
function luRoughH(x: number): number { return 18 + 26 * (0.5 + 0.5 * Math.sin(x * 0.021 + 0.8)) + 10 * (0.5 + 0.5 * Math.sin(x * 0.057 + 2.1)); }
function luTerrainH(x: number): number { return luPadAt(x) >= 0 ? 0 : luRoughH(x); }
function luNew(diff: number): LState {
  return { x: 500, y: 400, vx: 0, vy: 0, angle: 0, fuel: luFuelFor(diff), thrust: false, running: true, over: false, success: false, winner: -1, pad: -1, score: 0, ticks: 0, reason: '', diff: diff };
}
function luMake(x: number, y: number, vx: number, vy: number, angle: number, fuel: number, thrust: boolean, diff: number): LState {
  return { x: x, y: y, vx: vx, vy: vy, angle: angle, fuel: fuel, thrust: thrust, running: true, over: false, success: false, winner: -1, pad: -1, score: 0, ticks: 0, reason: '', diff: diff };
}
function luClone(st: LState): LState {
  return { x: st.x, y: st.y, vx: st.vx, vy: st.vy, angle: st.angle, fuel: st.fuel, thrust: st.thrust, running: st.running, over: st.over, success: st.success, winner: st.winner, pad: st.pad, score: st.score, ticks: st.ticks, reason: st.reason, diff: st.diff };
}
function luRotate(st: LState, dir: number): LState {
  const ns: LState = luClone(st);
  if (!ns.running) { return ns; }
  let a: number = ns.angle + dir * LU_ROT;
  if (a > LU_AMAX) { a = LU_AMAX; }
  if (a < -LU_AMAX) { a = -LU_AMAX; }
  ns.angle = a;
  return ns;
}
function luToggleThrust(st: LState): LState {
  const ns: LState = luClone(st);
  if (!ns.running) { ns.thrust = false; return ns; }
  if (ns.fuel <= 0) { ns.thrust = false; return ns; }
  ns.thrust = !ns.thrust;
  return ns;
}
function luScore(pad: number, down: number, absAngle: number, fuel: number): number {
  const base: number = 100 * (pad + 1);
  const soft: number = Math.max(0, Math.round((LU_SAFE_VY - down) * 2));
  const angB: number = Math.max(0, Math.round((LU_SAFE_ANG - absAngle) * 1.5));
  const fuelB: number = Math.round(fuel * 0.4);
  return base + soft + angB + fuelB;
}
function luStep(st: LState): LState {
  const ns: LState = luClone(st);
  if (!st.running) { return ns; }
  const ar: number = st.angle * Math.PI / 180;
  const burn: boolean = st.thrust && ns.fuel > 0;
  let ax: number = 0; let ay: number = -LU_G;
  if (burn) {
    ax = ax + Math.sin(ar) * LU_T; ay = ay + Math.cos(ar) * LU_T;
    ns.fuel = ns.fuel - LU_BURN * LU_DT;
    if (ns.fuel <= 0) { ns.fuel = 0; ns.thrust = false; }
  }
  ns.vx = st.vx + ax * LU_DT;
  ns.vy = st.vy + ay * LU_DT;
  ns.x = st.x + ns.vx * LU_DT;
  ns.y = st.y + ns.vy * LU_DT;
  ns.ticks = st.ticks + 1;
  if (ns.x < 0 || ns.x > LU_W || ns.y > LU_TOP) {
    ns.running = false; ns.over = true; ns.success = false; ns.winner = 1; ns.reason = 'bounds'; ns.pad = -1; ns.score = 0; ns.thrust = false;
    return ns;
  }
  const gh: number = luTerrainH(ns.x);
  if (ns.y <= gh) {
    const pad: number = luPadAt(ns.x);
    const down: number = -ns.vy;
    const aa: number = Math.abs(ns.angle);
    if (pad >= 0 && down <= LU_SAFE_VY && Math.abs(ns.vx) <= LU_SAFE_VX && aa <= LU_SAFE_ANG) {
      ns.running = false; ns.over = true; ns.success = true; ns.winner = 0; ns.pad = pad; ns.reason = '';
      ns.score = luScore(pad, down, aa, ns.fuel); ns.thrust = false; ns.y = gh;
    } else {
      ns.running = false; ns.over = true; ns.success = false; ns.winner = 1; ns.pad = -1; ns.score = 0; ns.thrust = false;
      if (pad < 0) { ns.reason = 'terrain'; }
      else if (down > LU_SAFE_VY) { ns.reason = 'speed'; }
      else if (Math.abs(ns.vx) > LU_SAFE_VX) { ns.reason = 'drift'; }
      else { ns.reason = 'angle'; }
      ns.y = gh;
    }
  }
  return ns;
}

function luNear(a: number, b: number): boolean { return Math.abs(a - b) < 0.00001; }
function luSelfTest(): LTest {
  // t1 着陆坪与地形
  let t1: boolean = luPadAt(109) === -1 && luPadAt(110) === 0 && luPadAt(200) === 0 && luPadAt(201) === -1 && luPadAt(429) === -1 && luPadAt(430) === 1 && luPadAt(540) === 1 && luPadAt(541) === -1 && luPadAt(759) === -1 && luPadAt(760) === 2 && luPadAt(870) === 2 && luPadAt(871) === -1;
  t1 = t1 && luTerrainH(150) === 0 && luTerrainH(480) === 0 && luTerrainH(800) === 0;
  let hMin: number = 999; let hMax: number = -999;
  for (let x = 0; x <= 1000; x += 7) { if (luPadAt(x) < 0) { const h: number = luRoughH(x); if (h < hMin) { hMin = h; } if (h > hMax) { hMax = h; } } }
  t1 = t1 && hMin >= 18 && hMax <= 54 && luRoughH(300) === luRoughH(300) && luTerrainH(300) === luRoughH(300) && luTerrainH(300) > 10;
  // t2 新局
  let t2: boolean = true;
  for (let d = 0; d < 3; d++) {
    const g: LState = luNew(d);
    const want: number = d === 0 ? 140 : (d === 1 ? 110 : 80);
    if (!(g.x === 500 && g.y === 400 && g.vx === 0 && g.vy === 0 && g.angle === 0 && g.fuel === want && g.thrust === false && g.running === true && g.over === false && g.success === false && g.winner === -1 && g.ticks === 0 && g.pad === -1 && g.score === 0 && g.diff === d)) { t2 = false; }
  }
  // t3 自由落体 Euler
  let g3: LState = luNew(1);
  g3 = luStep(g3);
  let t3: boolean = luNear(g3.vy, -1.4) && luNear(g3.y, 399.93) && g3.x === 500 && g3.ticks === 1 && g3.fuel === 110 && g3.vx === 0;
  for (let k = 0; k < 9; k++) { g3 = luStep(g3); }
  t3 = t3 && luNear(g3.vy, -14) && luNear(g3.y, 396.15) && g3.ticks === 10 && g3.fuel === 110;
  // t4 旋转与推力
  let t4: boolean = true;
  let g4: LState = luNew(1);
  for (let k = 0; k < 5; k++) { g4 = luRotate(g4, 1); }
  t4 = t4 && g4.angle === 55 && g4.ticks === 0;
  let g4b: LState = luNew(1);
  for (let k = 0; k < 5; k++) { g4b = luRotate(g4b, -1); }
  t4 = t4 && g4b.angle === -55;
  let g4c: LState = luNew(1);
  for (let k = 0; k < 3; k++) { g4c = luRotate(g4c, 1); }
  g4c = luToggleThrust(g4c);
  const rad36: number = 36 * Math.PI / 180;
  const g4d: LState = luStep(g4c);
  t4 = t4 && g4c.angle === 36 && g4c.thrust === true && luNear(g4d.fuel, 109.5) && luNear(g4d.vx, Math.sin(rad36) * LU_T * LU_DT) && luNear(g4d.vy, (Math.cos(rad36) * LU_T - LU_G) * LU_DT);
  let g4e: LState = luToggleThrust(luNew(1));
  const g4f: LState = luStep(g4e);
  t4 = t4 && luNear(g4f.vx, 0) && luNear(g4f.vy, 2.2) && luNear(g4f.fuel, 109.5);
  // t5 燃料耗尽
  let t5: boolean = true;
  let e5: LState = luMake(500, 400, 0, 0, 0, 0.2, true, 1);
  e5 = luStep(e5);
  t5 = t5 && e5.fuel === 0 && e5.thrust === false && luNear(e5.vy, 2.2);
  const e5b: LState = luStep(e5);
  t5 = t5 && luNear(e5b.vy, 0.8) && e5b.fuel === 0;
  let e5c: LState = luMake(500, 400, 0, 0, 0, 0, false, 1);
  e5c = luToggleThrust(e5c);
  t5 = t5 && e5c.thrust === false && e5c.running === true;
  // t6 着陆成功与计分
  let t6: boolean = true;
  const padX: number[] = [155, 480, 800];
  let sc1: number = 0; let sc2: number = 0; let sc3: number = 0;
  for (let p = 0; p < 3; p++) {
    const land: LState = luStep(luMake(padX[p], 0.02, 0, -10, 0, 50, false, 1));
    if (!(land.success && land.over && land.winner === 0 && !land.running && land.pad === p && land.y === 0)) { t6 = false; }
    const exp: number = 100 * (p + 1) + Math.round((LU_SAFE_VY - 11.4) * 2) + Math.round(LU_SAFE_ANG * 1.5) + Math.round(50 * 0.4);
    if (land.score !== exp) { t6 = false; }
    if (p === 0) { sc1 = land.score; } else if (p === 1) { sc2 = land.score; } else { sc3 = land.score; }
  }
  t6 = t6 && sc3 > sc2 && sc2 > sc1 && sc1 === 159 && sc2 === 259 && sc3 === 359;
  const landFast: LState = luStep(luMake(155, 0.02, 0, -10, 0, 50, false, 1));
  const landSlow: LState = luStep(luMake(155, 0.02, 0, -4, 0, 50, false, 1));
  t6 = t6 && landSlow.success && landSlow.score > landFast.score;
  const landRich: LState = luStep(luMake(155, 0.02, 0, -10, 0, 100, false, 1));
  t6 = t6 && landRich.success && landRich.score === landFast.score + 20;
  const landAng: LState = luStep(luMake(155, 0.02, 0, -10, 8, 50, false, 1));
  t6 = t6 && landAng.success && landAng.score < landFast.score;
  // t7 坠毁分类
  let t7: boolean = true;
  const cSp: LState = luStep(luMake(155, 0.02, 0, -40, 0, 50, false, 1));
  const cDr: LState = luStep(luMake(155, 0.02, 20, -5, 0, 50, false, 1));
  const cAn: LState = luStep(luMake(155, 0.02, 0, -5, 30, 50, false, 1));
  const cTe: LState = luStep(luMake(300, luRoughH(300) + 0.01, 0, -5, 0, 50, false, 1));
  const cB1: LState = luStep(luMake(999, 300, 100, 0, 0, 50, false, 1));
  const cB2: LState = luStep(luMake(500, 599, 0, 100, 0, 50, false, 1));
  t7 = t7 && cSp.reason === 'speed' && cDr.reason === 'drift' && cAn.reason === 'angle' && cTe.reason === 'terrain' && cB1.reason === 'bounds' && cB2.reason === 'bounds';
  t7 = t7 && cSp.over && !cSp.success && cSp.winner === 1 && !cSp.running && cSp.score === 0 && cDr.winner === 1 && cAn.winner === 1 && cTe.winner === 1;
  // t8 确定性、无输入满局终止、over no-op
  let t8: boolean = true;
  const d1: LState = luStep(luMake(500, 400, 3, -5, 10, 60, true, 1));
  const d2: LState = luStep(luMake(500, 400, 3, -5, 10, 60, true, 1));
  t8 = t8 && d1.x === d2.x && d1.y === d2.y && d1.vx === d2.vx && d1.vy === d2.vy && d1.fuel === d2.fuel && d1.ticks === d2.ticks;
  let run: LState = luNew(1); let guard: number = 0;
  while (run.running && guard < 400) { run = luStep(run); guard += 1; }
  t8 = t8 && !run.running && run.over && run.winner === 1 && run.ticks === guard && guard > 20 && guard < 300;
  const overRot: LState = luRotate(run, 1);
  const overTh: LState = luToggleThrust(run);
  const overSt: LState = luStep(run);
  t8 = t8 && overRot.angle === run.angle && overTh.thrust === false && overSt.ticks === run.ticks && overSt.reason === run.reason;
  const arr: boolean[] = [t1, t2, t3, t4, t5, t6, t7, t8];
  let np: number = 0;
  for (let i = 0; i < arr.length; i++) { if (arr[i]) { np += 1; } }
  return { pass: np, fail: arr.length - np, line: 't1=' + t1 + ' t2=' + t2 + ' t3=' + t3 + ' t4=' + t4 + ' t5=' + t5 + ' t6=' + t6 + ' t7=' + t7 + ' t8=' + t8 };
}

@Component
export struct GLunar {
  @StorageProp('lang') langCode: string = 'zh';
  @StorageProp('skin') private skinRev: string = 'classic';
  @Prop theme: Theme = Theme.light();
  @Prop @Watch('onRestart') restartToken: number = 0;
  onFinish: (r: GameResult) => void = () => {};

  @State private altV: number = 400;
  @State private vyV: number = 0;
  @State private vxV: number = 0;
  @State private angV: number = 0;
  @State private fuelPct: number = 100;
  @State private overV: boolean = false;
  @State private successV: boolean = false;
  @State private thrustV: boolean = false;
  @State private msg: string = '';
  @State private showHelp: boolean = false;
  @State private tickN: number = 0;

  private st: LState = luNew(1);
  private diff: number = 1;
  private timer: number = -1;
  private ready: boolean = false;
  private startedAt: number = 0;
  private testing: boolean = false;
  private reported: boolean = false;
  private started: boolean = false;
  private ctx: CanvasRenderingContext2D = new CanvasRenderingContext2D(new RenderingContextSettings(true));

  aboutToAppear(): void { LanRace.noteStart(); this.reset(); setTimeout(() => { this.runSelfTest(); }, 80); }
  onRestart(): void { this.reset(); }
  aboutToDisappear(): void { this.stopTimer(); }

  private skInk(): string { return Skin.inkColor(this.theme.ink); }
  private skSoft(): string { return Skin.inkSoftColor(this.theme.inkSoft); }
  private darkBg(): boolean { return Skin.isDarkBg(Skin.surfaceBg(this.theme.surface)); }
  private accentInk(): string { return this.darkBg() ? '#FDBA74' : '#B45309'; }
  private fill(t: string, a0: string): string { return t.split('{0}').join(a0); }
  private stopTimer(): void { if (this.timer >= 0) { clearInterval(this.timer); this.timer = -1; } }

  private sync(): void {
    const s: LState = this.st;
    this.altV = Math.max(0, Math.round(s.y));
    this.vyV = Math.round(s.vy);
    this.vxV = Math.round(s.vx);
    this.angV = Math.round(s.angle);
    const mx: number = luFuelFor(s.diff);
    this.fuelPct = Math.max(0, Math.min(100, Math.ceil(s.fuel / mx * 100)));
    this.overV = s.over; this.successV = s.success; this.thrustV = s.thrust;
    this.tickN += 1;
  }
  private reset(): void {
    this.stopTimer();
    this.reported = false;
    this.started = false;
    this.diff = GameDiff.of('lunar_lander');
    this.st = luNew(this.diff);
    this.msg = TG('准备降落：调整姿态，稳稳落在绿色着陆坪上！');
    this.startedAt = Date.now();
    this.sync();
    console.info('LUNAR_START diff=' + String(this.diff) + ' fuel=' + String(luFuelFor(this.diff)));
    this.draw();
  }
  private startTimer(): void {
    if (this.timer < 0) { this.timer = setInterval(() => { this.tickGame(); }, 45); }
  }
  private tickGame(): void {
    if (!this.st.running) { return; }
    const ns: LState = luStep(this.st);
    this.st = ns;
    this.sync();
    this.draw();
    if (!ns.running) { this.finish(); }
  }
  private crashMsg(reason: string): string {
    if (reason === 'speed') { return TG('下降太快，坠毁了！'); }
    if (reason === 'angle') { return TG('倾角过大，坠毁了！'); }
    if (reason === 'drift') { return TG('水平速度太快，坠毁了！'); }
    if (reason === 'bounds') { return TG('飞出了着陆区！'); }
    return TG('撞上了崎岖地面，坠毁了！');
  }
  private finish(): void {
    this.stopTimer();
    if (this.reported) { return; }
    this.reported = true;
    const s: LState = this.st;
    if (s.success) {
      console.info('LUNAR_LAND pad=' + String(s.pad + 1) + ' vy=' + String(Math.round(s.vy * 100) / 100) + ' vx=' + String(Math.round(s.vx * 100) / 100) + ' angle=' + String(s.angle) + ' fuel=' + String(Math.round(s.fuel * 10) / 10) + ' score=' + String(s.score));
      this.msg = this.fill(TG('着陆成功！得分 {0}'), String(s.score));
    } else {
      console.info('LUNAR_CRASH reason=' + s.reason + ' vy=' + String(Math.round(s.vy * 100) / 100) + ' vx=' + String(Math.round(s.vx * 100) / 100) + ' angle=' + String(s.angle) + ' x=' + String(Math.round(s.x)) + ' y=' + String(Math.round(s.y)));
      this.msg = this.crashMsg(s.reason);
    }
    console.info('LUNAR_RESULT success=' + (s.success ? '1' : '0') + ' score=' + String(s.score) + ' ticks=' + String(s.ticks) + ' fuel=' + String(Math.round(s.fuel * 10) / 10));
    this.tickN += 1;
    LanRace.noteDone();
    if (!this.testing) {
      this.onFinish({ gameId: 'lunar_lander', solved: s.success, score: s.success ? s.score : 20, durationMs: Date.now() - this.startedAt });
    }
  }
  private onRotate(dir: number): void {
    if (!this.st.running) { return; }
    this.started = true; this.startTimer();
    this.st = luRotate(this.st, dir);
    this.sync();
    console.info('LUNAR_ROT dir=' + (dir < 0 ? 'l' : 'r') + ' angle=' + String(this.st.angle));
    Haptics.tick();
    this.draw();
  }
  private onThrust(): void {
    if (!this.st.running) { return; }
    this.started = true; this.startTimer();
    if (this.st.fuel <= 0) { this.msg = TG('燃料耗尽！'); this.thrustV = false; this.tickN += 1; return; }
    this.st = luToggleThrust(this.st);
    this.sync();
    console.info('LUNAR_THRUST on=' + (this.st.thrust ? '1' : '0') + ' fuel=' + String(Math.round(this.st.fuel * 10) / 10));
    Haptics.tick();
    this.draw();
  }
  private runSelfTest(): void {
    this.testing = true;
    const res: LTest = luSelfTest();
    console.info('LUNARTEST self=' + (res.fail === 0 ? 'PASS' : 'FAIL') + ' groups=' + String(res.pass) + '/' + String(res.pass + res.fail) + ' ' + res.line);
    this.testing = false;
  }

  private draw(): void {
    if (!this.ready) { return; }
    const ctx = this.ctx;
    const sx: number = LU_CW / LU_W;
    const ky: number = LU_CH / LU_WH;
    const dark: boolean = this.darkBg();
    ctx.clearRect(0, 0, LU_CW, LU_CH);
    ctx.fillStyle = dark ? '#0B1220' : '#0F172A';
    ctx.fillRect(0, 0, LU_CW, LU_CH);
    ctx.fillStyle = '#FDE68A';
    for (let i = 0; i < LU_STARS.length; i++) {
      const px: number = LU_STARS[i][0]; const py: number = LU_STARS[i][1];
      ctx.beginPath(); ctx.arc(px, py, i % 3 === 0 ? 1.8 : 1.1, 0, Math.PI * 2); ctx.fill();
    }
    ctx.fillStyle = '#334155';
    ctx.beginPath(); ctx.moveTo(0, LU_CH);
    for (let x = 0; x <= LU_W; x += 10) { ctx.lineTo(x * sx, LU_CH - luTerrainH(x) * ky); }
    ctx.lineTo(LU_CW, LU_CH); ctx.closePath(); ctx.fill();
    ctx.fillStyle = '#1E293B';
    ctx.beginPath(); ctx.moveTo(0, LU_CH);
    for (let x = 0; x <= LU_W; x += 20) { ctx.lineTo(x * sx, LU_CH - luTerrainH(x) * ky + 3); }
    ctx.lineTo(LU_CW, LU_CH); ctx.closePath(); ctx.fill();
    for (let p = 0; p < 3; p++) {
      const gx0: number = LU_PAD_X0[p] * sx; const gx1: number = LU_PAD_X1[p] * sx;
      ctx.fillStyle = '#22C55E';
      ctx.fillRect(gx0, LU_CH - 6, gx1 - gx0, 5);
      ctx.fillStyle = '#BBF7D0';
      ctx.fillRect(gx0, LU_CH - 6, gx1 - gx0, 1.5);
    }
    const s: LState = this.st;
    const lx: number = s.x * sx; const ly: number = LU_CH - s.y * ky;
    ctx.save();
    ctx.translate(lx, ly);
    ctx.rotate(s.angle * Math.PI / 180);
    if (s.thrust && s.fuel > 0 && s.running) {
      ctx.fillStyle = '#F97316';
      ctx.beginPath(); ctx.moveTo(-4, 8); ctx.lineTo(0, 22 + (s.ticks % 2) * 3); ctx.lineTo(4, 8); ctx.closePath(); ctx.fill();
      ctx.fillStyle = '#FDE047';
      ctx.beginPath(); ctx.moveTo(-2, 8); ctx.lineTo(0, 16 + (s.ticks % 2) * 2); ctx.lineTo(2, 8); ctx.closePath(); ctx.fill();
    }
    ctx.strokeStyle = '#E2E8F0'; ctx.lineWidth = 1.5;
    ctx.beginPath(); ctx.moveTo(-4, 6); ctx.lineTo(-8, 12); ctx.moveTo(4, 6); ctx.lineTo(8, 12); ctx.stroke();
    ctx.fillStyle = dark ? '#E2E8F0' : '#F8FAFC';
    ctx.beginPath(); ctx.arc(0, 0, 7, 0, Math.PI * 2); ctx.fill();
    ctx.fillStyle = '#1D4ED8';
    ctx.beginPath(); ctx.arc(0, -1, 2.6, 0, Math.PI * 2); ctx.fill();
    ctx.fillStyle = '#F59E0B';
    ctx.fillRect(-3, 6, 6, 2.5);
    ctx.restore();
  }

  build() {
    Stack() {
      Scroll() {
        Column({ space: Space.xs }) {
          Row({ space: Space.xs }) {
            Image($r('app.media.gico_lunar_lander')).width(24).height(24).objectFit(ImageFit.Contain).borderRadius(6)
            Text(TG('登月舱')).fontSize(FontSize.lg).fontWeight(FontWeight.Bold).fontColor(this.skInk()).maxLines(1)
          }.width('100%').justifyContent(FlexAlign.Center).alignItems(VerticalAlign.Center)

          Text(TG('控制推力与姿态，平稳降落在着陆坪上！')).fontSize(FontSize.sm).fontColor(this.accentInk()).textAlign(TextAlign.Center).width('100%').maxLines(2)

          Row({ space: 12 }) {
            Text(this.fill(TG('高度 {0}'), String(this.altV))).fontSize(FontSize.xs).fontColor(this.skInk()).maxLines(1)
            Text(this.fill(TG('燃料 {0}%'), String(this.fuelPct))).fontSize(FontSize.xs).fontColor(this.skInk()).maxLines(1)
          }.width('100%').height(19).justifyContent(FlexAlign.Center)
          Row({ space: 12 }) {
            Text(this.fill(TG('垂直速度 {0}'), String(this.vyV))).fontSize(FontSize.xs).fontColor(this.skInk()).maxLines(1)
            Text(this.fill(TG('倾角 {0}'), String(this.angV)) + '°').fontSize(FontSize.xs).fontColor(this.skInk()).maxLines(1)
          }.width('100%').height(19).justifyContent(FlexAlign.Center)
          Row({ space: 12 }) {
            Text(this.fill(TG('水平速度 {0}'), String(this.vxV))).fontSize(FontSize.xs).fontColor(this.skInk()).maxLines(1)
          }.width('100%').height(19).justifyContent(FlexAlign.Center)
          Canvas(this.ctx)
            .width(LU_CW).height(LU_CH)
            .backgroundColor('#0B1220')
            .borderRadius(12)
            .border({ width: 1, color: this.theme.line })
            .onReady(() => { this.ready = true; this.draw(); })

          Text(this.fill(TG('着陆坪 ×{0}'), '1 / 2 / 3')).fontSize(FontSize.micro).fontColor(this.skSoft()).textAlign(TextAlign.Center).width('100%').maxLines(1)

          Text(this.msg).fontSize(FontSize.sm).fontColor(this.overV ? this.accentInk() : this.skInk()).fontWeight(this.overV ? FontWeight.Bold : FontWeight.Normal).maxLines(2).textAlign(TextAlign.Center).width('100%').height(40)

          Row({ space: 6 }) {
            Button(TG('左转')).fontSize(FontSize.sm).fontWeight(FontWeight.Bold).fontColor(this.skInk()).backgroundColor(this.theme.surfaceAlt).height(44).layoutWeight(1).enabled(!this.overV)
              .onClick(() => { this.onRotate(-1); })
            Button(this.thrustV ? TG('熄火') : TG('点火')).fontSize(FontSize.sm).fontWeight(FontWeight.Bold).fontColor('#FFFFFF').backgroundColor(this.thrustV ? '#DC2626' : Palette.violet).height(44).layoutWeight(1.3).enabled(!this.overV)
              .onClick(() => { this.onThrust(); })
            Button(TG('右转')).fontSize(FontSize.sm).fontWeight(FontWeight.Bold).fontColor(this.skInk()).backgroundColor(this.theme.surfaceAlt).height(44).layoutWeight(1).enabled(!this.overV)
              .onClick(() => { this.onRotate(1); })
          }.width('100%')

          Row({ space: 6 }) {
            Button(TG('重开')).fontSize(FontSize.xs).fontWeight(FontWeight.Bold).fontColor('#FFFFFF').backgroundColor('#2563EB').height(36).layoutWeight(1)
              .onClick(() => { Haptics.tap(); this.reset(); })
            Button(TG('怎么玩') + (this.showHelp ? ' ▴' : ' ▾')).fontSize(FontSize.xs).fontWeight(FontWeight.Bold).fontColor('#FFFFFF').backgroundColor(Palette.violet).height(36).layoutWeight(1)
              .onClick(() => { Haptics.tick(); this.showHelp = !this.showHelp; })
          }.width('100%')

          if (this.showHelp) {
            Text(TG('目标：驾驶登月舱从高空缓缓降落在绿色着陆坪上。屏幕显示高度、垂直速度、水平速度、倾角与燃料；三个着陆坪的得分倍率分别为 ×1、×2、×3。') + '\n\n' + TG('操作：点「点火」开启推进器，再点一次「熄火」；点「左转」「右转」每次调整 12° 倾角（范围 −55° 到 55°）。推进器会消耗燃料，燃料用完就无法再点火；也可以随时点「重开」重新开始。') + '\n\n' + TG('着陆判定：只有落在绿色着陆坪内，且触地瞬间下降速度不超过 22、水平速度不超过 14、倾角不超过 12° 才算安全着陆；撞上崎岖地面、速度或倾角超标、飞出左右边界或飞得过高都会坠毁。得分 = 100×着陆坪倍率 + 柔和度 + 倾角 + 剩余燃料奖励。'))
              .fontSize(FontSize.xxs).fontColor(this.skSoft()).textAlign(TextAlign.Center).maxLines(34)
          }
        }
        .width('100%').constraintSize({ maxWidth: 430 })
        .padding({ left: Space.md, right: Space.md, top: Space.xs, bottom: Space.sm })
        .alignItems(HorizontalAlign.Center)
      }
      .width('100%').height('100%').scrollBar(BarState.Off).edgeEffect(EdgeEffect.Spring).align(Alignment.Top)
    }
    .width('100%').height('100%')
  }
}
