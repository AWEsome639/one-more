/**
 * RC812 · CandleChart —— 共享蜡烛走势图（One More 图表统一形态）
 *
 * 奥森 2027-01-01 深夜：「我最喜欢 K 线了……在 One More 里之类的地方多放呗，就别放别的形式了
 *   （当然……K 线两个字多余，One More 里不用写出来~）」
 *   → 全 App 图表只用这种蜡烛走势形态；界面文案绝不出现那两个字。
 *
 * 用法：values[i] = 第 i 格的值（局数），open = 前一格值（首格 0）、close = 本格值；
 *   labels[i] = 下方刻度文字（空串占位；showLabels=false 时整行不画）；chartH 默认 50。
 * 画法：可画区高 chartH-10（基线 y=chartH-4），上下影线各 4vp；
 *   上涨珊瑚红 #E0565F、下跌翠绿 #2FA57A；平盘（open=close 且有值）画短横线，零值画淡横线。
 * 复用方：RecapPanel 的周/月/年节奏卡、StatsTab「近 7 天」卡片的每日走势。
 */

@Component
export struct CandleChart {
  @Prop values: number[] = [];
  @Prop labels: string[] = [];
  /** 含刻度行的整体高度（蜡烛画布 = chartH；刻度行另加 3vp 间距） */
  @Prop chartH: number = 50;
  @Prop spacing: number = 2;
  @Prop showLabels: boolean = true;
  /** RC817：可点选（统计页三行蜡烛用）—— 选中的那根加半透明高亮，并回调 onPick(i) */
  @Prop pickable: boolean = false;
  @Prop selIdx: number = -1;
  onPick: (i: number) => void = () => {};
  @StorageProp('themeDark') private dark: boolean = false;

  private idx(): number[] {
    const out: number[] = [];
    for (let i = 0; i < this.values.length; i++) {
      out.push(i);
    }
    return out;
  }

  private mx(): number {
    let m: number = 1;
    for (let i = 0; i < this.values.length; i++) {
      if (this.values[i] > m) {
        m = this.values[i];
      }
    }
    return m;
  }

  private o(i: number): number {
    return i <= 0 ? 0 : this.values[i - 1];
  }

  private c(i: number): number {
    return this.values[i];
  }

  private active(i: number): boolean {
    return this.o(i) > 0 || this.c(i) > 0;
  }

  private flat(i: number): boolean {
    return this.o(i) === this.c(i);
  }

  private color(i: number): string {
    const o: number = this.o(i);
    const c: number = this.c(i);
    if (c > o) {
      return '#FFE0565F';
    }
    if (c < o) {
      return '#FF2FA57A';
    }
    return this.dark ? '#FFD0D7E4' : '#FF5B6B80';
  }

  private hO(i: number): number {
    return this.o(i) / this.mx() * (this.chartH - 10);
  }

  private hC(i: number): number {
    return this.c(i) / this.mx() * (this.chartH - 10);
  }

  private bodyTop(i: number): number {
    const ho: number = this.hO(i);
    const hc: number = this.hC(i);
    const hi: number = Math.max(ho, hc);
    const lo: number = Math.min(ho, hc);
    const base: number = this.chartH - 4;
    if (hi === lo) {
      return base - 1 - hi;
    }
    const h: number = Math.max(2, hi - lo);
    return base - lo - h;
  }

  private bodyH(i: number): number {
    const ho: number = this.hO(i);
    const hc: number = this.hC(i);
    const hi: number = Math.max(ho, hc);
    const lo: number = Math.min(ho, hc);
    if (hi === lo) {
      return 2;
    }
    return Math.max(2, hi - lo);
  }

  private wickTop(i: number): number {
    const ho: number = this.hO(i);
    const hc: number = this.hC(i);
    let top: number = this.chartH - 4 - Math.max(ho, hc) - 4;
    if (top < 0) {
      top = 0;
    }
    return top;
  }

  private wickH(i: number): number {
    return this.bodyH(i) + 8;
  }

  private labelAt(i: number): string {
    if (i < this.labels.length && this.labels[i].length > 0) {
      return this.labels[i];
    }
    return ' ';
  }

  build() {
    Row({ space: this.spacing }) {
      ForEach(this.idx(), (i: number) => {
        Column({ space: 2 }) {
          Stack({ alignContent: Alignment.Top }) {
            if (this.active(i)) {
              Column()
                .width(1.5)
                .height(this.wickH(i))
                .borderRadius(1)
                .backgroundColor(this.color(i))
                .translate({ y: this.wickTop(i) })
            }
            if (this.flat(i) && this.active(i)) {
              Column()
                .width('56%')
                .height(2)
                .borderRadius(1)
                .backgroundColor(this.color(i))
                .translate({ y: this.bodyTop(i) })
            } else if (this.active(i)) {
              Column()
                .width('64%')
                .height(this.bodyH(i))
                .borderRadius(1.5)
                .backgroundColor(this.color(i))
                .translate({ y: this.bodyTop(i) })
            } else {
              Column()
                .width('52%')
                .height(1.5)
                .borderRadius(1)
                .backgroundColor(this.dark ? '#40FFFFFF' : '#303B5E8C')
                .translate({ y: this.chartH - 5 })
            }
          }
          .width('100%')
          .height(this.chartH)
          if (this.showLabels) {
            Text(this.labelAt(i))
              .fontSize(8.5)
              .fontColor(this.dark ? '#8899B0' : '#8A99AD')
              .maxLines(1)
          }
        }
        .layoutWeight(1)
        .alignItems(HorizontalAlign.Center)
        .borderRadius(5)
        .backgroundColor(this.pickable && i === this.selIdx ? (this.dark ? '#24FFFFFF' : '#146366F1') : '#00000000')
        .onClick(() => { if (this.pickable) { this.onPick(i); } })
        .id(this.pickable ? ('candle_' + String(i)) : '')
      }, (i: number) => String(i) + '|' + String(this.values[i]) + '|' + String(i > 0 ? this.values[i - 1] : 0) + '|' + String(this.chartH) + '|' + String(this.showLabels) + '|' + String(this.pickable ? this.selIdx : -9) + '|' + String(this.pickable))
    }
    .width('100%')
    .alignItems(VerticalAlign.Bottom)
  }
}
