/**
 * Ambient —— 背景音乐（2026-12-06，4GB 资产第一步）
 *
 * 目标：把「包体预算花在高质量音频」这件事先跑通一条最小链路：
 *   · rawfile 里放 44.1kHz/16bit 立体声循环（ambient_calm.wav，~17MB）
 *   · AVPlayer 循环播放，不依赖 SoundPool（它只适合短音效）
 *   · 默认关闭，用户主动在设置里打开；任何异常都只记日志、不崩、不弹窗
 *
 * 隐私：纯本地文件，不联网、不采集。
 */
import { media } from '@kit.MediaKit';
import { common } from '@kit.AbilityKit';
import { hilog } from '@kit.PerformanceAnalysisKit';

const TAG: string = 'AMBIENT';
const RAW_DAY: string = 'ambient_calm.wav';
const RAW_NIGHT: string = 'ambient_night.wav';
const RAW_DUSK: string = 'ambient_focus.wav';

export class Ambient {
  private static player: media.AVPlayer | null = null;
  private static on: boolean = false;
  private static busy: boolean = false;

  static isOn(): boolean { return Ambient.on; }

  static async set(ctx: common.UIAbilityContext, on: boolean): Promise<void> {
    Ambient.on = on;
    if (!on) {
      Ambient.stop();
      hilog.info(0x0000, TAG, 'AMBIENT off');
      return;
    }
    if (Ambient.player !== null) { return; }
    if (Ambient.busy) { return; }
    Ambient.busy = true;
    try {
      const h: number = new Date().getHours();
      const track: string = (h >= 22 || h < 6) ? RAW_NIGHT : (h >= 18 ? RAW_DUSK : RAW_DAY);
      const fd = await ctx.resourceManager.getRawFd(track);
      hilog.info(0x0000, TAG, 'AMBIENT track=%{public}s', track);
      const p: media.AVPlayer = await media.createAVPlayer();
      Ambient.player = p;
      p.on('stateChange', (state: string) => {
        hilog.info(0x0000, TAG, 'AMBIENT state=%{public}s', state);
        if (state === 'initialized') {
          p.prepare();
        } else if (state === 'prepared') {
          p.loop = true;
          p.play();
        } else if (state === 'playing') {
          hilog.info(0x0000, TAG, 'AMBIENT playing bytes=%{public}d', fd.length);
        }
      });
      p.on('error', (err: Error) => {
        hilog.error(0x0000, TAG, 'AMBIENT error %{public}s', err.message);
        Ambient.stop();
      });
      p.fdSrc = { fd: fd.fd, offset: fd.offset, length: fd.length };
    } catch (e) {
      hilog.error(0x0000, TAG, 'AMBIENT start failed %{public}s', (e as Error).message);
      Ambient.stop();
    } finally {
      Ambient.busy = false;
    }
  }


  /** 自检：三条音轨都能从 rawfile 取到，并打印字节数（不播放） */
  static async probe(ctx: common.UIAbilityContext): Promise<void> {
    const names: string[] = [RAW_DAY, RAW_NIGHT, RAW_DUSK];
    let out: string = '';
    for (let i = 0; i < names.length; i++) {
      try {
        const fd = await ctx.resourceManager.getRawFd(names[i]);
        out += names[i] + '=' + String(fd.length) + ' ';
      } catch (e) {
        out += names[i] + '=ERR ';
      }
    }
    hilog.info(0x0000, TAG, 'AMBIENTTRACKS %{public}s', out);
  }

  static stop(): void {
    Ambient.on = false;
    const p: media.AVPlayer | null = Ambient.player;
    Ambient.player = null;
    if (p !== null) {
      try { p.pause(); } catch (e) { }
      try { p.release(); } catch (e) { }
    }
  }
}
