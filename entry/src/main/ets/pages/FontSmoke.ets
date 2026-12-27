/**
 * RC761 · C 批「字体先行」—— 字体冒烟页（debug-only）
 *
 * 为什么有这一页（i18n_expansion_plan.md §4.3）：
 *   C 批 7 语（mr 天城文 / th 泰文 / bn 孟加拉文 / ta 泰米尔文 / te 泰卢固文 / gu 古吉拉特文 / pa 古木基文）
 *   都是工程从未上过屏的文字，全仓 0 随包字体、全靠系统字体 fallback；且 19 个 Canvas 游戏 27 处
 *   `ctx.font = '… sans-serif'` 的 Canvas 回退与 ArkUI Text 不一定一致。
 *   ⇒ 先用与正式 UI 相同的控件/字号/固定高按钮/单行省略样式渲染每种文字的样张 + Canvas 样张，真机实拍，
 *     逐文字判定「系统字体够用」还是「必须打包 Noto 子集 + registerFont」。
 *
 * 入口：只由 `aa start … --ps fontSmoke 1`（EntryAbility 写 AppStorage 'fontSmoke' = '1' → Index 首页跳转本页）。
 *   正常启动永远不会到达本页（不在任何导航/按钮里）；页面文案为调试样张（各文字自身 + 英文标注），
 *   不属于用户界面，故不进入 DICT 词条体系。
 */
import { Back } from '../core/Back';

interface FsSample {
  code: string;
  name: string;
  head: string;
  line: string;
  btn: string;
  para: string;
  canvasTxt: string;
}

const SAMPLES: FsSample[] = [
  {
    code: 'mr', name: 'Marathi · Devanagari',
    head: 'शुरू करें · संकेत · सेटिंग्स',
    line: 'स्तर १ · कर्म क्षेत्र · श्रीराम',
    btn: 'खेलना शुरू करें',
    para: 'सेटिंग्स में भाषा बदलें और नया खेल शुरू करें।',
    canvasTxt: 'शुरू करें · संकेत'
  },
  {
    code: 'th', name: 'Thai',
    head: 'เริ่มเกม · คำใบ้ · ตั้งค่า',
    line: 'ระดับ ๑ · กำลังใจ · ผู้เล่น',
    btn: 'เริ่มเล่นเกม',
    para: 'เปลี่ยนภาษาในการตั้งค่าแล้วเริ่มเล่นเกมได้ทันที',
    canvasTxt: 'เริ่มเกม · คำใบ้'
  },
  {
    code: 'bn', name: 'Bengali',
    head: 'শুরু করুন · ইঙ্গিত · সেটিংস',
    line: 'স্তর ১ · বাংলা লিপি · খেলা',
    btn: 'খেলা শুরু করুন',
    para: 'সেটিংসে ভাষা পরিবর্তন করে নতুন খেলা শুরু করুন।',
    canvasTxt: 'শুরু করুন · ইঙ্গিত'
  },
  {
    code: 'ta', name: 'Tamil',
    head: 'தொடங்கு · குறிப்பு · அமைப்புகள்',
    line: 'நிலை 1 · தமிழ் · விளையாட்டு',
    btn: 'விளையாட்டைத் தொடங்கு',
    para: 'அமைப்புகளில் மொழியை மாற்றி புதிய விளையாட்டைத் தொடங்குங்கள்.',
    canvasTxt: 'தொடங்கு · குறிப்பு'
  },
  {
    code: 'te', name: 'Telugu',
    head: 'ప్రారంభించు · సూచన · సెట్టింగ్‌లు',
    line: 'స్థాయి 1 · తెలుగు · ఆట',
    btn: 'ఆటను ప్రారంభించు',
    para: 'సెట్టింగ్‌లలో భాషను మార్చి కొత్త ఆటను ప్రారంభించండి.',
    canvasTxt: 'ప్రారంభించు · సూచన'
  },
  {
    code: 'gu', name: 'Gujarati',
    head: 'શરૂ કરો · સંકેત · સેટિંગ્સ',
    line: 'સ્તર 1 · ગુજરાતી · રમત',
    btn: 'રમત શરૂ કરો',
    para: 'સેટિંગ્સમાં ભાષા બદલો અને નવી રમત શરૂ કરો.',
    canvasTxt: 'શરૂ કરો · સંકેત'
  },
  {
    code: 'pa', name: 'Punjabi · Gurmukhi',
    head: 'ਸ਼ੁਰੂ ਕਰੋ · ਸੰਕੇਤ · ਸੈਟਿੰਗਾਂ',
    line: 'ਪੱਧਰ 1 · ਪੰਜਾਬੀ · ਖੇਡ',
    btn: 'ਖੇਡ ਸ਼ੁਰੂ ਕਰੋ',
    para: 'ਸੈਟਿੰਗਾਂ ਵਿੱਚ ਭਾਸ਼ਾ ਬਦਲੋ ਅਤੇ ਨਵੀਂ ਖੇਡ ਸ਼ੁਰੂ ਕਰੋ।',
    canvasTxt: 'ਸ਼ੁਰੂ ਕਰੋ · ਸੰਕੇਤ'
  }
];

@Entry
@Component
struct FontSmoke {
  @StorageProp('themeDark') private dark: boolean = false;
  private ctxA: CanvasRenderingContext2D = new CanvasRenderingContext2D(new RenderingContextSettings(true));
  private ctxB: CanvasRenderingContext2D = new CanvasRenderingContext2D(new RenderingContextSettings(true));

  private bg(): string { return this.dark ? '#0D1320' : '#F4F5F9'; }
  private ink(): string { return this.dark ? '#F1F5F9' : '#141821'; }
  private inkSoft(): string { return this.dark ? '#9AA6B8' : '#5B6475'; }
  private card(): string { return this.dark ? '#1B2233' : '#FFFFFF'; }

  private drawStrip(ctx: CanvasRenderingContext2D, bold: boolean): void {
    ctx.clearRect(0, 0, 360, 240);
    ctx.fillStyle = this.dark ? '#F1F5F9' : '#111827';
    ctx.textBaseline = 'middle';
    for (let i = 0; i < SAMPLES.length; i++) {
      const s: FsSample = SAMPLES[i];
      ctx.font = (bold ? 'bold 20px sans-serif' : '17px sans-serif');
      const y: number = 20 + i * 32;
      ctx.fillText(s.canvasTxt, 12, y);
    }
  }

  @Builder
  block(s: FsSample) {
    Column({ space: 4 }) {
      Row({ space: 6 }) {
        Text(s.code.toUpperCase()).fontSize(11).fontWeight(FontWeight.Bold).fontColor('#0E7490')
        Text(s.name).fontSize(11).fontColor(this.inkSoft())
      }
      .width('100%')
      // ① 大标题（粗体）
      Text(s.head).fontSize(20).fontWeight(FontWeight.Bold).fontColor(this.ink()).width('100%')
      // ② 单行小字 + 省略号（真实卡片/说明行样式）
      Text(s.line).fontSize(12).fontColor(this.inkSoft()).maxLines(1).textOverflow({ overflow: TextOverflow.Ellipsis }).width('100%')
      // ③ 固定高度单行按钮（真实按钮/胶囊样式）
      Row() {
        Text(s.btn).fontSize(14).fontWeight(FontWeight.Bold).fontColor('#FFFFFF').maxLines(1).textOverflow({ overflow: TextOverflow.Ellipsis })
      }
      .height(38)
      .width('100%')
      .justifyContent(FlexAlign.Center)
      .backgroundColor('#0E7490')
      .borderRadius(10)
      // ④ 段落正文（两行省略，真实 HowTo 段落样式）
      Text(s.para).fontSize(12).fontColor(this.inkSoft()).width('100%').maxLines(2).textOverflow({ overflow: TextOverflow.Ellipsis })
    }
    .width('100%')
    .padding(10)
    .backgroundColor(this.card())
    .borderRadius(12)
  }

  build() {
    Column() {
      Row({ space: 8 }) {
        Text('‹').fontSize(24).fontWeight(FontWeight.Bold).fontColor(this.ink())
          .width(36).height(36).textAlign(TextAlign.Center)
          .backgroundColor(this.card()).borderRadius(18)
          .onClick(() => { Back.go('pages/Index'); })
        Text('FONT SMOKE · C 批文字样张（debug）').fontSize(15).fontWeight(FontWeight.Bold).fontColor(this.ink()).layoutWeight(1)
      }
      .width('100%')
      .height(48)
      .padding({ left: 12, right: 12 })

      Scroll() {
        Column({ space: 8 }) {
          Text('系统字体 fallback 真机冒烟：ArkUI Text / 固定高按钮 / 单行省略 + Canvas ctx.font sans-serif').fontSize(11).fontColor(this.inkSoft()).width('100%')
          ForEach(SAMPLES, (s: FsSample) => {
            this.block(s)
          }, (s: FsSample) => s.code)
          Text('Canvas A · ctx.font = "17px sans-serif"（Canvas 字体回退验证）').fontSize(11).fontColor(this.inkSoft()).width('100%')
          Canvas(this.ctxA)
            .width('100%').height(240).backgroundColor(this.card()).borderRadius(12)
            .onReady(() => { this.drawStrip(this.ctxA, false); })
          Text('Canvas B · ctx.font = "bold 20px sans-serif"').fontSize(11).fontColor(this.inkSoft()).width('100%')
          Canvas(this.ctxB)
            .width('100%').height(240).backgroundColor(this.card()).borderRadius(12)
            .onReady(() => { this.drawStrip(this.ctxB, true); })
          Text('debug-only · --ps fontSmoke 1 · 不在正常导航中').fontSize(10).fontColor(this.inkSoft()).width('100%').margin({ bottom: 16 })
        }
        .width('100%')
        .padding({ left: 12, right: 12 })
      }
      .layoutWeight(1)
      .scrollBar(BarState.Off)
    }
    .width('100%').height('100%').backgroundColor(this.bg())
  }
}
