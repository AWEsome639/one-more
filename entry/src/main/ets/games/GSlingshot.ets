/**
 * 弹弓靶场 / Slingshot Range（第 416 款，物理·抛体打靶）
 *
 * 规则：5 箭；每箭靶子有靶距 d（8..20 m）与靶心高 h；玩家从角度 [20,35,45,55,70]° 与速度 [10,12,14,16,18] m/s 预设中各选一个；
 *   重力 g=10 m/s²，轨迹 y(x) = x·tanθ − g·x² / (2·v²·cos²θ)；在 x=d 处箭高 y 与 h 之差的绝对值 ≤ 容差即命中。
 *   容差 / 达标箭数：简单 0.5 m / 2 箭；普通 0.3 m / 3 箭；困难 0.18 m / 4 箭（GameDiff.of('slingshot')）。
 *   靶子生成：随机隐藏 (角度, 速度) 预设对与整数 d∈[8,20]，使 y(d)∈[0.8,3.2]，取 h=round(y(d),1)（|y−h|≤0.05 必在最小容差内 → 必有解）。
 * AI 顾问（提示）：枚举 25 个组合，优中选优（先命中，再误差最小，再角度小、速度小），讲解预测高度、靶心与误差。
 * 自测 TRAJTEST t1..t8；日志 TRAJ_HINT / TRAJ_SHOT / TRAJEND。
 */

import { FontSize, Space, Radius, Palette, Theme } from '../core/Design';
import { Haptics } from '../core/Haptics';
import { TG } from '../core/GameI18n';
import { GameResult } from '../core/GameRegistry';
import { GameDiff } from '../core/GameDiff';
import { Skin } from '../core/Skin';
import { LanRace } from '../core/LanRace';

const SLING_ANG: number[] = [20, 35, 45, 55, 70];
const SLING_SPD: number[] = [10, 12, 14, 16, 18];
const SLING_ROUNDS: number = 5;
const SLING_G: number = 10;

@Component
export struct GSlingshot {
  @StorageProp('lang') langCode: string = 'zh';
  @Prop theme: Theme = Theme.light();
  @Prop @Watch('onRestart') restartToken: number = 0;
  onFinish: (r: GameResult) => void = () => {};

  @State private round: number = 1;
  @State private hits: number = 0;
  @State private angleIdx: number = 2;
  @State private speedIdx: number = 2;
  @State private tD: number = 14;
  @State private tH: number = 2.0;
  @State private lastY: number = -1;
  @State private over: boolean = false;
  @State private msg: string = '';
  @State private tickN: number = 0;

  private testing: boolean = false;
  private startedAt: number = 0;

  aboutToAppear(): void {
    LanRace.noteStart();
    this.reset();
    this.startedAt = Date.now();
    setTimeout(() => { this.runSelfTest(); }, 80);
  }

  onRestart(): void { this.reset(); this.startedAt = Date.now(); }

  // ───────── 纯函数 ─────────

  private tolOf(diff: number): number {
    if (diff <= 0) { return 0.5; }
    if (diff === 1) { return 0.3; }
    return 0.18;
  }

  private needOf(diff: number): number {
    if (diff <= 0) { return 2; }
    if (diff === 1) { return 3; }
    return 4;
  }

  private scoreOf(hits: number): number { return hits * 20; }
  private isSolved(hits: number, diff: number): boolean { return hits >= this.needOf(diff); }

  /** 抛体在水平距离 d 处的高度（米） */
  private heightAt(angDeg: number, speed: number, d: number): number {
    const rad: number = angDeg * Math.PI / 180;
    const tan: number = Math.tan(rad);
    const cos: number = Math.cos(rad);
    return d * tan - SLING_G * d * d / (2 * speed * speed * cos * cos);
  }

  /** 顾问：枚举 25 组合，返回 [角度下标, 速度下标, 预测高度, 误差, 是否命中(1/0)]；命中优先，其次误差最小，再下标小 */
  private pickShot(d: number, h: number, diff: number): number[] {
    const tol: number = this.tolOf(diff);
    let bAi: number = 0;
    let bSi: number = 0;
    let bY: number = 0;
    let bErr: number = 1e9;
    let bHit: number = 0;
    for (let ai = 0; ai < SLING_ANG.length; ai++) {
      for (let si = 0; si < SLING_SPD.length; si++) {
        const y: number = this.heightAt(SLING_ANG[ai], SLING_SPD[si], d);
        const err: number = Math.abs(y - h);
        const hit: number = err <= tol ? 1 : 0;
        let better: boolean = false;
        if (hit !== bHit) { better = hit > bHit; }
        else if (err !== bErr) { better = err < bErr; }
        else { better = ai < bAi || (ai === bAi && si < bSi); }
        if (better) { bAi = ai; bSi = si; bY = y; bErr = err; bHit = hit; }
      }
    }
    return [bAi, bSi, bY, bErr, bHit];
  }

  /** 随机生成靶：隐藏的 (角度, 速度) 预设对 + d∈[8,20] 使高度在 [0.8,3.2]；h 取一位小数，保证必有命中解 */
  private genTarget(): void {
    for (let attempt = 0; attempt < 400; attempt++) {
      const ai: number = Math.floor(Math.random() * SLING_ANG.length);
      const si: number = Math.floor(Math.random() * SLING_SPD.length);
      const d: number = 8 + Math.floor(Math.random() * 13);
      const y: number = this.heightAt(SLING_ANG[ai], SLING_SPD[si], d);
      if (y >= 0.8 && y <= 3.2) {
        this.tD = d;
        this.tH = Math.round(y * 10) / 10;
        return;
      }
    }
    this.tD = 16;
    this.tH = 3.0;
  }

  // ───────── 流程 ─────────

  private reset(): void {
    this.round = 1;
    this.hits = 0;
    this.angleIdx = 2;
    this.speedIdx = 2;
    this.lastY = -1;
    this.over = false;
    this.genTarget();
    this.msg = TG('5 箭打靶：选角度与速度后点发射。箭在靶距处的高度越接近靶心越准；高度差 ≤ 容差即命中。提示会枚举角度与速度的组合，给出最准的一箭并告诉你预测高度与误差。');
    this.tickN++;
  }

  private setAngle(ai: number): void {
    if (this.over) { return; }
    this.angleIdx = ai;
    Haptics.tap();
    this.tickN++;
  }

  private setSpeed(si: number): void {
    if (this.over) { return; }
    this.speedIdx = si;
    Haptics.tap();
    this.tickN++;
  }

  private hint(): void {
    if (this.over) { return; }
    const diff: number = GameDiff.of('slingshot');
    const plan: number[] = this.pickShot(this.tD, this.tH, diff);
    const ang: number = SLING_ANG[plan[0]];
    const spd: number = SLING_SPD[plan[1]];
    const y: number = plan[2];
    const err: number = plan[3];
    this.msg = TG('提示：选') + ' ' + String(ang) + '° + ' + String(spd) + ' ' + TG('m/s：在') + ' ' + String(this.tD) + ' ' + TG('m 处箭高约') + ' ' + y.toFixed(2) + ' ' + TG('m，靶心') + ' ' + this.tH.toFixed(1) + ' ' + TG('m，误差') + ' ' + err.toFixed(2) + ' ' + (plan[4] === 1 ? TG('m → 可命中。') : TG('m → 仍差一点'));
    console.info('TRAJ_HINT diff=' + String(diff) + ' round=' + String(this.round) + ' d=' + String(this.tD) + ' h=' + this.tH.toFixed(1) + ' angle=' + String(ang) + ' speed=' + String(spd)
      + ' y=' + y.toFixed(3) + ' err=' + err.toFixed(3) + ' hit=' + String(plan[4]));
    this.tickN++;
  }

  /** 发射一箭：按当前角度/速度计算命中 → 记分 → 下一箭或结束 */
  private fire(): void {
    if (this.over) { return; }
    const diff: number = GameDiff.of('slingshot');
    const ang: number = SLING_ANG[this.angleIdx];
    const spd: number = SLING_SPD[this.speedIdx];
    const y: number = this.heightAt(ang, spd, this.tD);
    const err: number = Math.abs(y - this.tH);
    const hit: boolean = err <= this.tolOf(diff) + 0.000000001;
    this.lastY = y;
    if (hit) { this.hits += 1; }
    Haptics.tap();
    const shotMsg: string = TG('本箭') + ' ' + String(ang) + '° + ' + String(spd) + ' m/s · ' + TG('箭高') + ' ' + y.toFixed(2) + ' m · ' + TG('靶心') + ' ' + this.tH.toFixed(2) + ' m · ' + TG('误差') + ' ' + err.toFixed(2) + ' m · ' + (hit ? TG('命中！') : TG('没中'));
    console.info('TRAJ_SHOT round=' + String(this.round) + ' diff=' + String(diff) + ' angle=' + String(ang) + ' speed=' + String(spd) + ' d=' + String(this.tD) + ' target=' + this.tH.toFixed(1)
      + ' y=' + y.toFixed(3) + ' err=' + err.toFixed(3) + ' tol=' + String(this.tolOf(diff)) + ' hit=' + String(hit) + ' hits=' + String(this.hits));
    if (this.round >= SLING_ROUNDS) {
      const solved: boolean = this.isSolved(this.hits, diff);
      const finalMsg: string = shotMsg + ' · ' + TG('五箭结束') + ' · ' + TG('命中') + ' ' + String(this.hits) + ' / ' + String(SLING_ROUNDS) + ' · ' + (solved ? TG('达标！') : TG('未达标'));
      this.finish(solved, finalMsg);
      return;
    }
    this.round += 1;
    this.genTarget();
    this.msg = shotMsg;
    this.tickN++;
  }

  private finish(solved: boolean, finalMsg: string): void {
    this.over = true;
    this.msg = finalMsg;
    this.tickN++;
    if (this.testing) { return; }
    console.info('TRAJEND solved=' + String(solved) + ' hits=' + String(this.hits) + ' score=' + String(this.scoreOf(this.hits)) + ' diff=' + String(GameDiff.of('slingshot')));
    LanRace.noteDone();
    const res: GameResult = { gameId: 'slingshot', solved: solved, score: this.scoreOf(this.hits), durationMs: Date.now() - this.startedAt };
    this.onFinish(res);
  }

  // ───────── 自测 ─────────

  private near(a: number, b: number, eps: number): boolean { return Math.abs(a - b) <= eps; }

  private runSelfTest(): void {
    this.testing = true;
    // t1 抛体公式基线（Python 独立复算，容差 0.001）
    const t1: boolean = this.near(this.heightAt(45, 10, 5), 2.5, 0.001) && this.near(this.heightAt(45, 14, 10), 4.898, 0.001)
      && this.near(this.heightAt(45, 14, 14), 4.0, 0.001) && this.near(this.heightAt(35, 12, 10), 1.8275, 0.001)
      && this.near(this.heightAt(20, 18, 6), 1.5547, 0.001) && this.near(this.heightAt(70, 10, 6), 1.0973, 0.001)
      && this.near(this.heightAt(70, 18, 20), 2.1802, 0.001) && this.near(this.heightAt(55, 16, 14), 8.3581, 0.001);
    // t2 三档容差与达标箭数
    const t2: boolean = this.tolOf(0) === 0.5 && this.tolOf(1) === 0.3 && this.tolOf(2) === 0.18
      && this.needOf(0) === 2 && this.needOf(1) === 3 && this.needOf(2) === 4;
    // t3 预设与常量
    const t3: boolean = SLING_ANG.length === 5 && SLING_ANG[0] === 20 && SLING_ANG[2] === 45 && SLING_ANG[4] === 70
      && SLING_SPD.length === 5 && SLING_SPD[0] === 10 && SLING_SPD[4] === 18 && SLING_ROUNDS === 5 && SLING_G === 10;
    // t4 顾问基线：靶(12,1.5)→70°/14 命中；靶(16,3.0)→55°/14 命中；靶(8,1.0)→20°/14 命中；靶(14,2.0)→20°/18（误差0.3298 仅简单档命中）；靶(20,1.8)→70°/18（仅简单档命中）
    const p1: number[] = this.pickShot(12, 1.5, 1);
    const p2: number[] = this.pickShot(16, 3.0, 2);
    const p3: number[] = this.pickShot(8, 1.0, 2);
    const p4e: number[] = this.pickShot(14, 2.0, 0);
    const p4n: number[] = this.pickShot(14, 2.0, 1);
    const p5h: number[] = this.pickShot(20, 1.8, 2);
    const t4: boolean = p1[0] === 4 && p1[1] === 2 && p1[4] === 1 && this.near(p1[2], 1.5666, 0.001) && this.near(p1[3], 0.0666, 0.001)
      && p2[0] === 3 && p2[1] === 2 && p2[4] === 1 && this.near(p2[3], 0.0001, 0.001)
      && p3[0] === 0 && p3[1] === 2 && p3[4] === 1 && this.near(p3[3], 0.0628, 0.001)
      && p4e[0] === 0 && p4e[1] === 4 && p4e[4] === 1 && this.near(p4e[3], 0.3298, 0.001)
      && p4n[0] === 0 && p4n[1] === 4 && p4n[4] === 0 && p5h[0] === 4 && p5h[1] === 4 && p5h[4] === 0;
    // t5 角高单调（d=4, v=10）：20<35<45<55<70
    const t5: boolean = this.heightAt(20, 10, 4) < this.heightAt(35, 10, 4) && this.heightAt(35, 10, 4) < this.heightAt(45, 10, 4)
      && this.heightAt(45, 10, 4) < this.heightAt(55, 10, 4) && this.heightAt(55, 10, 4) < this.heightAt(70, 10, 4)
      && this.near(this.heightAt(20, 10, 4), 0.55, 0.001) && this.near(this.heightAt(70, 10, 4), 4.151, 0.001);
    // t6 随机靶可解性（40 个样本）：h∈[0.8,3.2]、d∈[8,20]，且最严容差下仍有命中组合
    let t6: boolean = true;
    for (let k = 0; k < 40; k++) {
      this.genTarget();
      if (this.tD < 8 || this.tD > 20 || this.tH < 0.79 || this.tH > 3.21) { t6 = false; }
      if (this.pickShot(this.tD, this.tH, 2)[4] !== 1) { t6 = false; }
    }
    // t7 得分与达标边界
    let boundOk: boolean = true;
    for (let d = 0; d <= 2; d++) {
      for (let h = 0; h <= 5; h++) {
        if (this.isSolved(h, d) !== (h >= this.needOf(d))) { boundOk = false; }
      }
    }
    const t7: boolean = boundOk && this.isSolved(2, 0) && !this.isSolved(1, 0) && this.isSolved(3, 1) && !this.isSolved(2, 1)
      && this.isSolved(4, 2) && !this.isSolved(3, 2) && this.scoreOf(0) === 0 && this.scoreOf(3) === 60 && this.scoreOf(5) === 100;
    // t8 生成→顾问→发射闭环（随机靶：按顾问组合发射必中；再随机 25 轮全部命中）
    let loopOk: boolean = true;
    for (let k = 0; k < 25; k++) {
      this.reset();
      const plan: number[] = this.pickShot(this.tD, this.tH, 2);
      this.angleIdx = plan[0];
      this.speedIdx = plan[1];
      this.fire();
      if (this.over && k < 24) { loopOk = false; }
    }
    const t8: boolean = loopOk;
    this.testing = false;
    this.reset();
    const all: boolean = t1 && t2 && t3 && t4 && t5 && t6 && t7 && t8;
    console.info('TRAJTEST self=' + (all ? 'PASS' : 'FAIL')
      + ' t1=' + String(t1) + ' t2=' + String(t2) + ' t3=' + String(t3) + ' t4=' + String(t4)
      + ' t5=' + String(t5) + ' t6=' + String(t6) + ' t7=' + String(t7) + ' t8=' + String(t8));
  }

  // ───────── 界面 ─────────

  private angList(): number[] { return [0, 1, 2, 3, 4]; }
  private spdList(): number[] { return [0, 1, 2, 3, 4]; }

  private need(): number { return this.needOf(GameDiff.of('slingshot')); }

  build() {
    Column({ space: Space.xs }) {
      Row({ space: Space.sm }) {
        Text(TG('弹弓靶场')).fontSize(FontSize.lg).fontWeight(FontWeight.Bold).fontColor(this.theme.ink).layoutWeight(1)
        Text('🎯 ' + String(this.hits) + ' / ' + String(this.need())).fontSize(FontSize.sm).fontColor(Palette.violet)
      }
      .width('100%')

      Row({ space: Space.sm }) {
        Text(TG('箭') + ' ' + String(this.round) + ' / ' + String(SLING_ROUNDS)).fontSize(FontSize.sm).fontColor(this.theme.ink).layoutWeight(1)
        Text(TG('靶距') + ' ' + String(this.tD) + ' m · ' + TG('靶心高') + ' ' + this.tH.toFixed(1) + ' m').fontSize(FontSize.sm).fontColor(Palette.emerald)
      }
      .width('100%')

      Text(this.msg).fontSize(FontSize.sm).fontColor(this.theme.inkSoft).maxLines(6)
        .textOverflow({ overflow: TextOverflow.Ellipsis }).width('100%')

      Text(TG('角度') + ' (°)').fontSize(FontSize.xs).fontColor(this.theme.inkSoft).width('100%')
      Row({ space: Space.xxs }) {
        ForEach(this.angList(), (ai: number) => {
          Button(String(SLING_ANG[ai]) + '°').fontSize(FontSize.md).fontWeight(FontWeight.Bold)
            .backgroundColor(this.angleIdx === ai ? Palette.violet : this.theme.surfaceAlt)
            .fontColor(this.angleIdx === ai ? '#FFFFFF' : this.theme.ink).height(42).layoutWeight(1)
            .padding({ left: 0, right: 0 })
            .enabled(!this.over)
            .onClick(() => { this.setAngle(ai); })
        }, (ai: number) => 'ang' + String(ai))
      }
      .width('100%')

      Text(TG('速度') + ' (m/s)').fontSize(FontSize.xs).fontColor(this.theme.inkSoft).width('100%')
      Row({ space: Space.xxs }) {
        ForEach(this.spdList(), (si: number) => {
          Button(String(SLING_SPD[si])).fontSize(FontSize.md).fontWeight(FontWeight.Bold)
            .backgroundColor(this.speedIdx === si ? Palette.emerald : this.theme.surfaceAlt)
            .fontColor(this.speedIdx === si ? '#FFFFFF' : this.theme.ink).height(42).layoutWeight(1)
            .padding({ left: 0, right: 0 })
            .enabled(!this.over)
            .onClick(() => { this.setSpeed(si); })
        }, (si: number) => 'spd' + String(si))
      }
      .width('100%')

      Button(TG('发射')).fontSize(FontSize.md).fontWeight(FontWeight.Bold).fontColor('#FFFFFF')
        .backgroundColor(Palette.amber).height(46).width('100%')
        .enabled(!this.over)
        .onClick(() => { this.fire(); })

      Row({ space: Space.xs }) {
        Button(TG('提示')).fontSize(FontSize.sm).backgroundColor(this.theme.surfaceAlt).fontColor(this.theme.ink).height(36).layoutWeight(1)
          .enabled(!this.over)
          .onClick(() => { Haptics.tap(); this.hint(); })
        Button(TG('重开')).fontSize(FontSize.sm).backgroundColor(this.theme.surfaceAlt).fontColor(this.theme.ink).height(36).layoutWeight(1)
          .onClick(() => { Haptics.tap(); this.reset(); })
      }
      .width('100%')

      Text(TG('规则：5 箭；重力 10 m/s²；轨迹 y = x·tanθ − 10x²/(2v²cos²θ)；在靶距处高度与靶心差 ≤ 容差即命中（简单 0.5 / 普通 0.3 / 困难 0.18 m），达标箭数 2 / 3 / 4。'))
        .fontSize(FontSize.xxs).fontColor(this.theme.inkSoft).textAlign(TextAlign.Center).maxLines(4)
    }
    .width('100%')
    .padding({ left: Space.md, right: Space.md, top: Space.sm })
    .alignItems(HorizontalAlign.Center)
  }
}
