# RC713 真机验收：抽乌龟困难电脑的合法记牌

> 2026-12-25｜最终包RC713｜只增强单人模式抽乌龟困难档AI；普通/简单档、发牌、抽牌、配对、计分、LAN协议、提示/文案/资源全部未改。

## 一、问题与改动

旧`GOldMaid.aiStep()`选择抽玩家第几张时只有`diff === 0 ? 0 : Math.floor(Math.random() * handP.length)`：简单档固定抽最左；**普通和困难档完全一样，都是从玩家隐藏手牌均匀随机**，困难档没有利用电脑本来就合法知道的信息。

RC713在`entry/src/main/ets/games/GOldMaid.ets`新增纯函数`oldMaidAiIndex(len, diff, jokerKnown, jokerIdx, roll)`：

- **简单（diff<=0）**：保持固定最左`0`，即使玩家有已知小丑也不改变；旧t6/t12仍通过。
- **普通（diff===1）**：保持旧行为，对全部位置均匀随机；不使用记牌信息。纯夹具`normal=2`证明已知小丑在中位时仍可随机到该位。
- **困难（diff>=2）**：只有当电脑**自己确定小丑在玩家手里的位置**且有其他牌时，才将随机数等概率映射到除该小丑外的`len-1`个位置；随机区间保持均匀、不偏向某一侧。若位置未知，或玩家手里只剩小丑这一张，则仍按原范围随机/唯一选择，不生造信息。

### 电脑凭什么合法知道位置

- 小丑是电脑自己的`handA`中的牌。玩家点击背面牌把它公开抽走后，它被追加到玩家手牌末尾；电脑知道自己交出了小丑，因此记下`aiJokerKnown=true, aiJokerIdx=handP.length-1`。这是从自己的手牌与公开转移得到的信息，不是读玩家隐藏牌面。
- 玩家之后抽到非小丑并打出对子，`stripP()`会移除两张牌；电脑只维护自己已知道的跟踪位置随之更新。电脑抽到安全牌并配对时同理，小丑下标随移除前移。
- 若电脑自己抽到了小丑，它不再位于玩家手牌，电脑立即清除该记忆；小丑以后若再次由玩家从电脑手里抽走，重新按公开转移记到玩家末尾。
- 电脑初始不知道玩家起手小丑的位置，不会根据发牌/数组内容猜测；若小丑从一开始或在未知状态下落在玩家手里，它不启用“避开”，仍随机。
- 真正的选牌函数只收到**手牌长度、难度、已知标志、已知下标、随机roll**，不接收`handP`/任何牌面；`aiStep`先算`idx`，之后才读取被抽的`card`来执行公开规则。静态护栏验证纯函数无`this`、无手牌参数、无`Math.random`/时间。
- 无新词条、无新图片、无新权限/联网/存档键；`hint()`和自动演示未改。日志`OLDMAIDAI`新增`rememberJoker=… jokerIdx=…`便于复算。

## 二、最终包与真机证据

- 最终包：[RC713 HAP](../release/onemore-2.1.0-rc713-debug-signed.hap)，**208,185,685 B≈198.541 MiB**，SHA-256 `045386AFA2DABEFD26B725A47EAD6D079BE982639D384C802E764EDCA83A218A`。构建06:35:10.86→06:57:55.15，约**22分44秒**，`HVIGOR_EXIT=0`，release与entry成品同SHA；较RC712增加**+10,533B**，仅代码/自测/门禁。
- onemore7安装成功；`bm dump`回读versionName `2.1.0`、versionCode `2100001`、`updateTime=1798153401848`。
- 以`gameId old_maid / lang zh / theme light / diff hard`冷启动，最终RC713真机实际日志：

```
OLDMAIDTEST self=PASS t1=true t2=true t3=true t4=true t5=true t6=true t7=true t8=true t9=true t10=true t11=true t12=true t13=true t14=true t15=true skip=3 low=0 high=4 normal=2
```

### 新增的3个可复算用例

- **t13 纯选择器**：长度5、困难、已知小丑在下标2、roll=0.5 ⇒ 在剩余4个安全位置等概率映射得`skip=3`；roll=0 ⇒ `low=0`；roll=0.999999 ⇒ `high=4`，没有一个等于2。未知位置时同roll仍得`unknown=2`；普通档已知小丑也仍可`normal=2`；简单档仍`0`；长度3小丑在下标0、roll0.99 ⇒ 映射到2；只剩一张小丑时返回0（不可避免）。
- **t14 公开转移与立即避开**：固定夹具玩家`[♠5]`、电脑`[🃏,♥5]`；玩家公开抽下标0得到小丑，手牌变`[♠5,🃏]`，电脑真实记录`aiJokerKnown=true, aiJokerIdx=1`。随后困难`aiStep()`选了安全位置，真机日志：`OLDMAIDAI diff=2 draw=♠5 paired=true pairsA=1 rememberJoker=true jokerIdx=0 handA=0 handP=1`——电脑配对清空自己手牌获胜，玩家只剩小丑。
- **t15 连续两抽与位置维护**：固定夹具玩家`[♥5,🃏,♥9]`、电脑`[♠5,♠9]`，电脑已知小丑在中间（下标1）。困难档连续两抽都避开小丑，真机日志：
  - `OLDMAIDAI diff=2 draw=♥5 paired=true pairsA=1 rememberJoker=true jokerIdx=0 handA=1 handP=2`（先抽走一张安全牌，玩家剩两张，小丑左移到下标0）
  - `OLDMAIDAI diff=2 draw=♥9 paired=true pairsA=2 rememberJoker=true jokerIdx=0 handA=0 handP=1`（再避开下标0的小丑，抽走最后安全牌并清空电脑手牌获胜）

旧t6/t12的简单档真实日志仍为`OLDMAIDAI diff=0 … rememberJoker=false jokerIdx=-1`；t1..t15全通过，配对/非法小丑配对/抽走最后一张的胜负边界/三张同点数只消一对等旧规则未回退。

## 三、界面与运行态

- 真实截图为最终RC713中文浅色困难档抽乌龟开局：`out/verify/rc713_oldmaid_zh_light.png`（253,071B）。可见标题、困难档、玩家5张/电脑4张、对子11:11、真正自然发到玩家手里的`🃏`与背面按钮；只读查看，没有代替玩家抽牌或结算。
- 本轮没有新增或修改任何用户可见文案/布局，所以没有重拍18语或三语文本；新增的是困难档AI行为及日志。真机证据是对局组件实际执行`aiStep()`的固定夹具日志（t14/t15），不是声称在随机自然对局中恰好走到该局面。
- 自动重启回中文浅色首页，UIA仍为**LV1、XP23、23%、连续1天**；首页截图`rc713_restored_home.png`（545,909B）。没有完成对局、领取或改账本。
- 清日志后的运行段共4568行hilog，`THREAD_BLOCK_3S=0`；单次PSS **265,254KiB≈259.0MiB**，不是峰值或时延基准。模拟器已停，配置恢复`hw.ramSize=3072`。
- 门禁：永久自检**RC713 62/62**（新增独立抽乌龟公平记牌契约）；AICHECK57/57、ADVISORY3/3、AIDISPLAY57、最终**GATES 51/51**；I18NPH keys7180/placeholderKeys2036/mismatches0/langs18与上轮一致（未改字库）。证据`out/verify/rc713_final_evidence.json`、`out/rc713_meta.json`。

## 四、边界

- 困难档增强的是**小丑位置已知时的规避**，不是全知求解器：电脑初始不知道玩家起手小丑的位置；若小丑一直在玩家手里且未从电脑手里转出，困难档跟普通档一样随机。它也不会预测玩家下一次会抽哪一张，普通/简单档维持原强度。
- 电脑的记牌仅限从自己手牌公开转出的那张小丑；不推断其他玩家的牌面顺序、不读取隐藏手牌选下标。若小丑在电脑自己手里，它当然知道这一点，但抽玩家任意一张都安全，因此无需也不使用避开分支。
- 仅在单人固定夹具真机验证，未声称在真机随机自然对局中手走到t14/t15；LAN逻辑与AI互斥未受影响。大目标保持active。
