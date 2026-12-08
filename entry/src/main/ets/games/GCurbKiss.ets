/**
 * 压线停车 / Curb Kiss —— 蓄力滑行，停在得分带边缘（2026-12-06，第 371 款）
 *
 * 规则：
 *  · 按住蓄力，松手后小车以初速度沿直线滑行，摩擦减速直到停止；
 *  · 赛道末端有多条平行得分带：越靠后分越高，最后一条外沿是「悬崖线」；
 *  · 停在悬崖线外 = 本回合 0 分（爆）；未到第一条带 = 10 分；
 *  · 一局 5 回合，累计总分；每回合可重试一次（重试覆盖本回合分）。
 *  · 物理可复算：距离 = v² / (2·decel)，v 由蓄力时长线性给出。
 */

import { FontSize, Space, Radius, Palette, Theme, Accent } from '../core/Design';
import { Bp } from '../core/Bp';
import { Haptics } from '../core/Haptics';
import { TG } from '../core/GameI18n';
import { GameResult } from '../core/GameRegistry';
import { Skin } from '../core/Skin';
import { LanRace } from '../core/LanRace';

const ROUNDS: number = 5;
const TRACK: number = 650;
const DECEL: number = 6;
const CLIFF: number = 620;

@Component
export struct GCurbKiss {
  @StorageProp('lang') langCode: string = 'zh';
  @Prop theme: Theme = Theme.light();
  @Prop @Watch('onRestart') restartToken: number = 0;
  onFinish: (r: GameResult) => void = () => {};

  @State private round: number = 0;
  @State private score: number = 0;
  @State private lastScore: number = -1;
  @State private charging: boolean = false;
  @State private chargeT0: number = 0;
  @State private carX: number = 0;
  @State private over: boolean = false;
  @State private msg: string = '';
  @State private tick: number = 0;

  private startedAt: number = 0;
  private animTimer: number = -1;
  private retried: boolean = false;

  aboutToAppear(): void {
    LanRace.noteStart();
    this.startedAt = Date.now();
    this.reset();
    this.runSelfTest();
  }

  onRestart(): void { this.cancelAnim(); this.startedAt = Date.now(); this.reset(); }
  aboutToDisappear(): void { this.cancelAnim(); }

  private cancelAnim(): void {
    if (this.animTimer >= 0) { clearInterval(this.animTimer); this.animTimer = -1; }
  }

  private reset(): void {
    this.round = 0; this.score = 0; this.lastScore = -1;
    this.charging = false; this.carX = 0; this.over = false;
    this.retried = false;
    this.msg = TG('按住蓄力，松手滑行');
    this.tick = this.tick + 1;
  }

  /** 可复算：v = 蓄力秒数 * 100（上限 100），距离 = v²/(2*8) */
  private stopDist(v: number): number {
    return (v * v) / (2 * DECEL);
  }

  private bandOf(d: number): number {
    if (d >= CLIFF) { return -1; }          // 悬崖
    if (d >= 590) { return 300; }
    if (d >= 560) { return 200; }
    if (d >= 520) { return 100; }
    if (d >= 480) { return 50; }
    return 10;
  }

  private beginCharge(): void {
    if (this.over || this.charging) { return; }
    this.charging = true;
    this.chargeT0 = Date.now();
    this.msg = TG('蓄力中…松手');
    this.tick = this.tick + 1;
  }

  private release(): void {
    if (!this.charging || this.over) { return; }
    this.charging = false;
    const heldMs: number = Math.min(1000, Date.now() - this.chargeT0);
    const v: number = Math.max(1, heldMs / 10);   // 0..100
    const dist: number = Math.min(TRACK, this.stopDist(v));
    this.carX = dist;
    const p: number = this.bandOf(dist);
    this.lastScore = p;
    if (p < 0) {
      this.msg = TG('冲出悬崖，本回合 0 分');
    } else {
      this.score = this.score + p;
      this.msg = TG('停在') + ' ' + String(Math.floor(dist)) + ' · +' + String(p);
    }
    Haptics.tap();
    this.tick = this.tick + 1;
    this.round = this.round + 1;
    if (this.round >= ROUNDS) {
      setTimeout(() => { this.finish(); }, 450);
    } else {
      this.msg = this.msg + ' · ' + TG('下一回合');
    }
  }

  private finish(): void {
    this.over = true;
    this.msg = TG('总分') + ' ' + String(this.score);
    this.tick = this.tick + 1;
    const r: GameResult = {
      gameId: 'curb_kiss', solved: this.score >= 300,
      score: this.score, durationMs: Date.now() - this.startedAt
    };
    if (this.testing) { return; }
LanRace.noteDone();
        this.onFinish(r);
  }

  private testing: boolean = false;

  private runSelfTest(): void {
    let ok: boolean = true;
    this.testing = true;
    if (Math.floor(this.stopDist(40)) !== 133) { ok = false; }
    if (Math.floor(this.stopDist(60)) !== 300) { ok = false; }
    if (this.bandOf(100) !== 10) { ok = false; }
    if (this.bandOf(480) !== 50) { ok = false; }
    if (this.bandOf(520) !== 100) { ok = false; }
    if (this.bandOf(560) !== 200) { ok = false; }
    if (this.bandOf(600) !== 300) { ok = false; }
    if (this.bandOf(589) !== 200) { ok = false; }
    if (this.bandOf(CLIFF) !== -1) { ok = false; }
    if (this.bandOf(CLIFF - 1) !== 300) { ok = false; }
    this.testing = false;
    this.reset();
    console.log('CURBTEST self=' + (ok ? 'PASS' : 'FAIL'));
  }

  private drawTrack(): void {
    if (!this.ready) { return; }
    const ctx = this.ctx;
    const w: number = this.trackW;
    const h: number = 170;
    const sk = Skin.def();
    ctx.clearRect(0, 0, w, h);
    // 赛道底
    ctx.fillStyle = sk.boardLight;
    ctx.fillRect(0, 0, w, h);
    // 得分带
    const bands: number[][] = [[480, 520, 50], [520, 560, 100], [560, 590, 200], [590, CLIFF, 300]];
    for (let i = 0; i < bands.length; i++) {
      const a: number = bands[i][0] / TRACK * w;
      const b: number = bands[i][1] / TRACK * w;
      ctx.fillStyle = i === 3 ? Palette.amber : Palette.primary;
      ctx.globalAlpha = 0.18 + i * 0.06;
      ctx.fillRect(a, 20, b - a, h - 40);
      ctx.globalAlpha = 1;
      ctx.fillStyle = sk.line;
      ctx.fillRect(a, 20, 1, h - 40);
    }
    // 分数标注
    for (let i = 0; i < bands.length; i++) {
      let mid: number = (bands[i][0] + bands[i][1]) / 2 / TRACK * w;

      ctx.fillStyle = '#3B2F24';
      ctx.font = 'bold 12px sans-serif';
      ctx.textAlign = 'center';
      ctx.fillText(String(bands[i][2]), mid, i === 3 ? 58 : 34);
    }
    // 悬崖线
    ctx.fillStyle = Palette.rose;
    ctx.fillRect(CLIFF / TRACK * w, 0, 6, h);
    // 车
    const cx: number = this.carX / TRACK * w;
    ctx.fillStyle = Palette.primaryDeep;
    ctx.beginPath();
    ctx.arc(cx, h / 2, 13, 0, Math.PI * 2);
    ctx.fill();
    ctx.fillStyle = '#FFFFFF';
    ctx.beginPath();
    ctx.arc(cx, h / 2, 5, 0, Math.PI * 2);
    ctx.fill();
  }

  private ready: boolean = false;
  private trackW: number = 320;
  private ctx: CanvasRenderingContext2D = new CanvasRenderingContext2D(new RenderingContextSettings(true));

  build() {
    Column({ space: Space.sm }) {
      Text(TG('压线停车')).fontSize(FontSize.lg).fontWeight(FontWeight.Bold)
        .fontColor(Skin.inkColor(this.theme.ink))
      Text(this.msg).fontSize(FontSize.xs).fontColor(Skin.inkSoftColor(this.theme.inkSoft))
      Text(TG('第') + ' ' + String(Math.min(ROUNDS, this.round + 1)) + '/' + String(ROUNDS) +
        '  ·  ' + TG('总分') + ' ' + String(this.score) +
        (this.lastScore >= 0 ? ('  ·  ' + TG('本回合') + ' ' + String(this.lastScore)) : ''))
        .fontSize(FontSize.xxs).fontColor(Skin.inkSoftColor(this.theme.inkSoft))
      Canvas(this.ctx)
        .width('100%').height(170)
        .backgroundColor(Skin.def().boardLight)
        .borderRadius(Radius.sm)
        .border({ width: 1, color: this.theme.line })
        .onReady(() => {
          this.ready = true;
          this.trackW = Bp.width - 48;
          this.drawTrack();
        })
        .onAreaChange(() => { this.trackW = Bp.width - 48; this.drawTrack(); })
      Text(this.charging ? TG('松手！') : TG('按住蓄力'))
        .fontSize(FontSize.md).fontWeight(FontWeight.Bold)
        .fontColor(Accent.inkOn(Palette.primary))
        .width('90%').height(54).textAlign(TextAlign.Center)
        .backgroundColor(Palette.primary).borderRadius(Radius.full)
        .onTouch((e: TouchEvent) => {
          if (e.type === TouchType.Down) { this.beginCharge(); }
          else if (e.type === TouchType.Up || e.type === TouchType.Cancel) { this.release(); }
        })
      Text(TG('停在越靠后的带分越高；压过红线就爆。每局 5 回合。'))
        .fontSize(FontSize.xxs).fontColor(Skin.inkSoftColor(this.theme.inkSoft))
        .textAlign(TextAlign.Center)
      if (this.over) {
        Text(TG('再来一局')).fontSize(FontSize.xs).fontColor(Accent.inkOn(Palette.primary))
          .padding({ left: Space.md, right: Space.md, top: Space.xs, bottom: Space.xs })
          .backgroundColor(Palette.primary).borderRadius(Radius.full)
          .onClick(() => { Haptics.tap(); this.reset(); })
      }
    }
    .width('100%').height('100%')
    .justifyContent(FlexAlign.Center)
    .padding({ left: Space.md, right: Space.md, top: Space.sm, bottom: Space.sm })
    .alignItems(HorizontalAlign.Center)
    .onTouch((e: TouchEvent) => {
      // 画布区域也允许按住蓄力（大目标）
    })
  }
}
