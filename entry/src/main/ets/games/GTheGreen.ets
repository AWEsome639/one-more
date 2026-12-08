/**
 * 果岭 / The Green —— 程序化数字高尔夫（2026-12-06，第 372 款）
 *
 * 规则：
 *  · 7×7 网格，每格一个数字 1–3；约 8% 是沙坑（不可越过/不可落）；
 *  · 发球台 S 固定在 (3,0)，洞 H 由生成器放在离 S 曼哈顿距离 ≥5 的格子；
 *  · 一杆：选 8 个方向之一，从当前格出发「恰好走 d 格」（d=当前格数字）；
 *    路径与落点都不能是沙坑，必须落在盘内；必须正好落在 H 才进洞；
 *  · 每洞标准杆 par = 从 S 到 H 的最短杆数（BFS）；预算 = par+3；
 *    预算内进洞算过，超预算该洞失败；9 洞至少过 7 洞才算通关；
 *  · 得分 = 每过一洞 100 +（预算−实际杆数）×10。
 */

import { FontSize, Space, Radius, Palette, Theme, Accent } from '../core/Design';
import { Bp } from '../core/Bp';
import { Haptics } from '../core/Haptics';
import { TG } from '../core/GameI18n';
import { GameResult } from '../core/GameRegistry';
import { Skin } from '../core/Skin';
import { LanRace } from '../core/LanRace';

const N: number = 7;
const S: number = 3 * N + 0;      // 发球台 (3,0) → 行 3、列 0
const HOLES: number = 9;
const DIRS: number[][] = [[-1, -1], [-1, 0], [-1, 1], [0, -1], [0, 1], [1, -1], [1, 0], [1, 1]];

@Component
export struct GTheGreen {
  @StorageProp('lang') langCode: string = 'zh';
  @Prop theme: Theme = Theme.light();
  @Prop @Watch('onRestart') restartToken: number = 0;
  onFinish: (r: GameResult) => void = () => {};

  @State private nums: number[] = [];
  @State private sand: boolean[] = [];
  @State private hole: number = 0;
  @State private par: number = 4;
  @State private budget: number = 7;
  @State private strokes: number = 0;
  @State private ball: number = S;
  @State private holeIdx: number = 0;
  @State private passed: number = 0;
  @State private score: number = 0;
  @State private over: boolean = false;
  @State private msg: string = '';
  @State private tick: number = 0;

  private cs: number = 44;
  private startedAt: number = 0;

  aboutToAppear(): void {
    LanRace.noteStart();
    this.cs = Math.min((Bp.width - 40) / N, (Bp.height - 320) / N, 64);
    this.startedAt = Date.now();
    this.newRound(true);
    this.runSelfTest();
  }

  onRestart(): void { this.startedAt = Date.now(); this.newRound(true); }
  aboutToDisappear(): void { }

  private inb(r: number, c: number): boolean { return r >= 0 && r < N && c >= 0 && c < N; }
  private idx(r: number, c: number): number { return r * N + c; }

  private newRound(fresh: boolean): void {
    if (fresh) {
      this.holeIdx = 0; this.passed = 0; this.score = 0; this.over = false;
    }
    this.genHole();
    this.strokes = 0;
    this.ball = S;
    this.msg = TG('点方向落点：脚下数字=这一杆码数');
    this.tick = this.tick + 1;
    this.draw();
  }

  private genHole(): void {
    let par: number = 0;
    for (let attempt = 0; attempt < 120 && (par < 4 || par > 7); attempt++) {
      const nums: number[] = [];
      for (let i = 0; i < N * N; i++) { nums.push(1 + Math.floor(Math.random() * 3)); }
      const sand: boolean[] = [];
      for (let i = 0; i < N * N; i++) { sand.push(Math.random() < 0.08); }
      sand[S] = false;
      let h: number = -1;
      for (let k = 0; k < 80; k++) {
        const r: number = Math.floor(Math.random() * N);
        const c: number = Math.floor(Math.random() * N);
        const i: number = this.idx(r, c);
        if (i === S) { continue; }
        if (Math.abs(r - 3) + Math.abs(c - 0) < 5) { continue; }
        if (sand[i]) { continue; }
        h = i; break;
      }
      if (h < 0) { continue; }
      par = this.bfsPar(nums, sand, h);
      if (par >= 4 && par <= 7) {
        this.nums = nums; this.sand = sand; this.hole = h;
        this.par = par; this.budget = par + 3;
        return;
      }
    }
    // 极端兜底：直线 6 格、无沙
    this.nums = [];
    for (let i = 0; i < N * N; i++) { this.nums.push(1); }
    this.sand = [];
    for (let i = 0; i < N * N; i++) { this.sand.push(false); }
    this.hole = this.idx(3, 6);
    this.par = 6; this.budget = 9;
  }

  private canFly(nums: number[], sand: boolean[], from: number, to: number): boolean {
    if (from === to) { return false; }
    const r0: number = Math.floor(from / N);
    const c0: number = from % N;
    const r1: number = Math.floor(to / N);
    const c1: number = to % N;
    const dr: number = r1 - r0; const dc: number = c1 - c0;
    if (dr !== 0 && dc !== 0 && Math.abs(dr) !== Math.abs(dc)) { return false; }
    const dist: number = Math.max(Math.abs(dr), Math.abs(dc));
    if (dist !== nums[from]) { return false; }
    const sr: number = dr === 0 ? 0 : (dr > 0 ? 1 : -1);
    const sc: number = dc === 0 ? 0 : (dc > 0 ? 1 : -1);
    for (let k = 1; k <= dist; k++) {
      const rr: number = r0 + sr * k;
      const cc: number = c0 + sc * k;
      if (!this.inb(rr, cc)) { return false; }
      if (sand[this.idx(rr, cc)]) { return false; }
    }
    return true;
  }

  private bfsPar(nums: number[], sand: boolean[], hole: number): number {
    const dist: number[] = [];
    for (let i = 0; i < N * N; i++) { dist.push(-1); }
    dist[S] = 0;
    const q: number[] = [S];
    let head: number = 0;
    while (head < q.length) {
      const cur: number = q[head]; head++;
      if (cur === hole) { return dist[cur]; }
      const d: number = nums[cur];
      for (let k = 0; k < DIRS.length; k++) {
        const r: number = Math.floor(cur / N) + DIRS[k][0] * d;
        const c: number = cur % N + DIRS[k][1] * d;
        if (!this.inb(r, c)) { continue; }
        const nx: number = this.idx(r, c);
        if (dist[nx] >= 0 || sand[nx]) { continue; }
        let clear: boolean = true;
        for (let s = 1; s <= d; s++) {
          const rr: number = Math.floor(cur / N) + DIRS[k][0] * s;
          const cc: number = cur % N + DIRS[k][1] * s;
          if (sand[this.idx(rr, cc)]) { clear = false; break; }
        }
        if (!clear) { continue; }
        dist[nx] = dist[cur] + 1;
        q.push(nx);
      }
    }
    return -1;
  }

  private tapCell(r: number, c: number): void {
    if (this.over) { return; }
    const to: number = this.idx(r, c);
    if (!this.canFly(this.nums, this.sand, this.ball, to)) {
      this.msg = TG('这一杆打不到：方向或码数不对');
      this.tick++;
      return;
    }
    Haptics.tap();
    this.ball = to;
    this.strokes = this.strokes + 1;
    if (to === this.hole) {
      this.passed = this.passed + 1;
      this.score = this.score + 100 + Math.max(0, this.budget - this.strokes) * 10;
      this.msg = TG('进洞！') + ' ' + String(this.strokes) + TG('杆');
      this.tick++;
      this.draw();
      setTimeout(() => { this.nextHole(); }, 700);
      return;
    }
    if (this.strokes >= this.budget) {
      this.msg = TG('超出预算，本洞失败');
      this.tick++;
      this.draw();
      setTimeout(() => { this.nextHole(); }, 700);
      return;
    }
    this.msg = TG('第') + String(this.holeIdx + 1) + '/' + String(HOLES) + ' · ' +
      String(this.strokes) + '/' + String(this.budget) + TG('杆');
    this.tick++;
    this.draw();
  }

  private nextHole(): void {
    this.holeIdx = this.holeIdx + 1;
    if (this.holeIdx >= HOLES) { this.finish(); return; }
    this.newRound(false);
  }

  private finish(): void {
    this.over = true;
    const solved: boolean = this.passed >= 7;
    this.msg = TG('通关') + ' ' + String(this.passed) + '/' + String(HOLES) +
      ' · ' + TG('得分') + ' ' + String(this.score);
    this.tick++;
    this.draw();
    const r: GameResult = {
      gameId: 'the_green', solved: solved,
      score: this.score + (solved ? 300 : 0),
      durationMs: Date.now() - this.startedAt
    };
    if (this.testing) { return; }
LanRace.noteDone();
        this.onFinish(r);
  }

  private testing: boolean = false;

  private runSelfTest(): void {
    let ok: boolean = true;
    this.testing = true;
    // 生成器：每洞可解、par 在 4..7
    for (let k = 0; k < 30; k++) {
      this.genHole();
      if (this.par < 4 || this.par > 7) { ok = false; }
      if (this.bfsPar(this.nums, this.sand, this.hole) !== this.par) { ok = false; }
      if (this.sand[S]) { ok = false; }
    }
    // 移动规则：恰好 d 格、路径不能有沙
    const nums: number[] = [];
    for (let i = 0; i < N * N; i++) { nums.push(2); }
    const sand: boolean[] = [];
    for (let i = 0; i < N * N; i++) { sand.push(false); }
    const a: number = this.idx(3, 0);
    if (!this.canFly(nums, sand, a, this.idx(3, 2))) { ok = false; }
    if (this.canFly(nums, sand, a, this.idx(3, 1))) { ok = false; }
    sand[this.idx(3, 1)] = true;
    if (this.canFly(nums, sand, a, this.idx(3, 2))) { ok = false; }
    this.testing = false;
    this.newRound(true);
    console.log('GREENTEST self=' + (ok ? 'PASS' : 'FAIL'));
  }

  private draw(): void {
    if (!this.ready) { return; }
    const ctx = this.ctx;
    const sk = Skin.def();
    const s: number = this.cs * N;
    ctx.clearRect(0, 0, s, s);
    for (let r = 0; r < N; r++) {
      for (let c = 0; c < N; c++) {
        const i: number = this.idx(r, c);
        ctx.fillStyle = this.sand[i] ? Palette.amber : ((r + c) % 2 === 0 ? sk.boardLight : sk.boardDark);
        ctx.fillRect(c * this.cs, r * this.cs, this.cs, this.cs);
        if (i === this.hole) {
          ctx.fillStyle = Palette.rose;
          ctx.beginPath();
          ctx.arc(c * this.cs + this.cs / 2, r * this.cs + this.cs / 2, this.cs * 0.2, 0, Math.PI * 2);
          ctx.fill();
        } else if (i === S) {
          ctx.fillStyle = Palette.primary;
          ctx.fillRect(c * this.cs + 4, r * this.cs + 4, this.cs - 8, this.cs - 8);
        }
        ctx.fillStyle = sk.line;
        ctx.font = Math.floor(this.cs * 0.34) + 'px sans-serif';
        ctx.textAlign = 'center';
        ctx.textBaseline = 'middle';
        ctx.fillText(String(this.nums[i]), c * this.cs + this.cs / 2, r * this.cs + this.cs / 2);
      }
    }
    // 球
    const br: number = Math.floor(this.ball / N);
    const bc: number = this.ball % N;
    ctx.fillStyle = '#FFFFFF';
    ctx.strokeStyle = Palette.primary;
    ctx.lineWidth = 3;
    ctx.beginPath();
    ctx.arc(bc * this.cs + this.cs / 2, br * this.cs + this.cs / 2, this.cs * 0.16, 0, Math.PI * 2);
    ctx.fill();
    ctx.stroke();
  }

  private ready: boolean = false;
  private ctx: CanvasRenderingContext2D = new CanvasRenderingContext2D(new RenderingContextSettings(true));

  build() {
    Column({ space: Space.sm }) {
      Text(TG('果岭')).fontSize(FontSize.lg).fontWeight(FontWeight.Bold)
        .fontColor(Skin.inkColor(this.theme.ink))
      Text(this.msg).fontSize(FontSize.xs).fontColor(Skin.inkSoftColor(this.theme.inkSoft)).textAlign(TextAlign.Center)
      Text(TG('洞') + ' ' + String(Math.min(HOLES, this.holeIdx + 1)) + '/' + String(HOLES) +
        ' · ' + TG('标准杆') + ' ' + String(this.par) +
        ' · ' + TG('已过') + ' ' + String(this.passed) +
        ' · ' + TG('得分') + ' ' + String(this.score))
        .fontSize(FontSize.xxs).fontColor(Skin.inkSoftColor(this.theme.inkSoft))
      Canvas(this.ctx)
        .width(this.cs * N).height(this.cs * N)
        .backgroundColor(Skin.def().boardLight)
        .borderRadius(Radius.sm)
        .border({ width: 1, color: this.theme.line })
        .onReady(() => { this.ready = true; this.draw(); })
        .onTouch((e: TouchEvent) => {
          if (e.type === TouchType.Up && e.changedTouches.length > 0) {
            const c: number = Math.floor(e.changedTouches[0].x / this.cs);
            const r: number = Math.floor(e.changedTouches[0].y / this.cs);
            if (this.inb(r, c)) { this.tapCell(r, c); }
          }
        })
      Text(TG('点一个落点：方向 + 脚下数字必须刚好到；沙坑不能过。'))
        .fontSize(FontSize.xxs).fontColor(Skin.inkSoftColor(this.theme.inkSoft)).textAlign(TextAlign.Center)
      if (this.over) {
        Text(TG('再来一局')).fontSize(FontSize.xs).fontColor(Accent.inkOn(Palette.primary))
          .padding({ left: Space.md, right: Space.md, top: Space.xs, bottom: Space.xs })
          .backgroundColor(Palette.primary).borderRadius(Radius.full)
          .onClick(() => { Haptics.tap(); this.newRound(true); })
      }
    }
    .width('100%').height('100%')
    .justifyContent(FlexAlign.Center)
    .padding({ left: Space.md, right: Space.md, top: Space.sm, bottom: Space.sm })
    .alignItems(HorizontalAlign.Center)
  }
}
