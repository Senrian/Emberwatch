# 余烬防线 · Emberwatch

**三岛灯航　/　2.8**

沿着雾笛屿的栈桥走到尽头，值班室里传来三声短音。依次按亮铜面板上的灯，等第一道光束扫过海面。向东还有两座岛，天黑以后，船尾会拖出两道蓝色的光。

![夕阳下的雾笛屿和木栈桥，Godot 实机画面](docs/isles.png)

[**下载游戏**](https://github.com/Senrian/Emberwatch/releases)　 · 　[**玩法说明**](玩法说明.txt)　 · 　[**构建 macOS**](#构建-macos-版本)　 · 　[**构建 Windows**](#构建-windows-版本)　 · 　[**2.6 实机预告**](https://github.com/Senrian/Emberwatch/releases/download/v2.6/Emberwatch-v2.6-Trailer.mp4)

单人离线的 3D 开放世界生存与守城游戏，用 Godot 4.8 和 Forward+ 渲染。macOS 版解压后打开 **余烬防线.app**，Windows 版打开 **余烬防线.exe**。第一次进入全境会显示地形、森林、聚落等 15 个加载步骤。标题页可直接选出发地点，按 **?** 查看操作指南。

| 你想去哪里 | 在标题页按 | 到了以后 |
| --- | --- | --- |
| 雾笛屿 | **D** | 走到引航台接收灯号，点亮灯塔，回船参加试航 |
| 风铃牧谷 | **W** | 进面包坊、割麦磨粉，乘缆车翻越白岩山口 |
| 日暮坂 | **S** | 调一只玻璃风铃，坐电车去海萤港收鱼，给船员煮面 |
| 雪松镇 | **O** | 回墙内的松火小屋，找陆岚聊聊，去暗房洗一张照片 |
| 白鹿河谷 | **R** | 沿河读信，找林火瞭望站，搭缆渡去地下水文站 |
| 上次远行的位置 | **F9** | 以上入口共用远行进度，F12 可另存手动档 |
| 北岸守城 | **Enter** 或 **F8** | Enter 进入剧情，F8 单开爽局。玩的时候按 F8 设置规则 |

## 2.8 三岛灯航

**第一盏灯**　标题页按 **D**，向正前方走。在引航台前按 **E**，记住闪烁的数字。等最后一声响过，按原顺序输入 **1、2、3**。按 **R** 重播，按 **E** 合上值班簿。每座岛的引航灯只发一次奖励，三处全部接通后额外获得一点技能。

| 从栈桥望向灯塔 | 引航台收信 |
| --- | --- |
| ![在栈桥上靠岸](docs/pier.png) | ![按灯号顺序回传](docs/signal.png) |
| **南岸海图** | **穿岛试航** |
| ![三座新灯岛和原有港口](docs/seachart.png) | ![手动通过浮标门](docs/slalom.png) |

**去另一座岛**　回栈桥按 **E** 上船。外海航行时按 **1 / 2 / 3** 分别巡航到雾笛屿、千帆洲和鲸落岬。自动抛锚后按 **E** 上岸，或者按 **Q** 切回手动。徒步时按 **M** 再按 **D** 打开南岸海图，可以直接去三座岛。落水后游回泊位按 **E** 上栈桥。

**挑战金帆**　雾笛屿点灯后，在该岛泊位的船上按 **J** 报名，**W** 起航开始计时。依次穿过 14 对红绿浮标，**A / D** 控舵，**Shift** 加速，**S** 收帆。漏过一道需要绕回，从正面通过。按 **J** 退出。首次完航奖励零件，之后可以挑战个人最佳和分段成绩。存档保留已点亮的灯和完航纪录，正在接收的灯号与未结束的试航在读档后需重新开始。

| 鲸落岬的引航光束 | 入夜后的发光尾流 |
| --- | --- |
| ![海岬和透镜灯](docs/east.png) | ![船尾浪花中的蓝光](docs/nocturne.png) |

雨水会让码头木板和石墙变暗，侧光下能看到木纹和凹凸。看向栈桥下方，海浪会绕着打进水中的木桩起泡，桩身留着一圈潮痕。夜里到外海扬帆，船速越快，尾流里的蓝光越明显。

新增岛屿位于原有海域内，单独记录灯航进度，原有 35 个勘测点和邮件编号保持不变。截图由 Godot 测试场景拍摄，使用了预设机位、时间和灯塔状态。

## 2.7 雨夜回声

**第一份外勤**　标题页按 F9，打开舆图 M，选金穗风车原。到磨坊烤房柜台按 **J → 5**。34 处驿站与邮亭都能派单。跟随蓝色标记去找闪黄灯的设备，带上工具钳可以扩大校准范围。

| 雨中的野外接收机 | 校准信号时留意身后 |
| --- | --- |
| ![黄灯附近的游荡者](docs/rainpost.png) | ![找到绿区，点按 E](docs/calibrate.png) |
| **从驻站簿选一份委托** | **强启后守住设备** |
| ![外勤和建设](docs/dispatch.png) | ![感染者从两侧逼近](docs/perimeter.png) |

- 白线进入绿区时点按 **E** 三次可以安静地取回物资。长按 **E** 会触发警报，需要在设备周围 18 米内徒步坚守 18 秒。绿灯亮后按 **E** 取件，回原柜台按 **J → 5** 交货。每三单奖励一个技能点。
- **Ctrl** 放轻脚步，**L** 向空地投掷响饵。准星边缘的弧线显示来袭方向，面向敌人按 **V** 打断扑击，或退到攻击范围外。亲手击倒后，靠近低头按住 **E** 搜身。长垣主防段的 L 仍是炮击。
- 按 **Q** 切换无人机。近身救急会打断扑击，受伤时还击。想专心赶路可以打开主动清场，想独自作战就收起无人机。驻站哨机只守附近的边界。
- 摩托前进时车头跟随视线，按住鼠标右键可自由环顾。**8** 回正视线，倒车用 **A / D**。行驶途中不再临时读取野生动物模型，驿站居民也能复用已处理的衣物网格。
- 雨打草地、树冠和木屋顶有独立的声音。进屋后，室外的高频声音逐渐变弱。上方的预告拍摄于 2.6，本节图片使用 2.7 的测试场景。

## 2.6 山海来信

| 海萤渔港的落日 | 风铃牧谷的麦田 |
| --- | --- |
| ![渔港、渔船和水面反光](docs/port.png) | ![麦圃、钟楼与约瑟面包坊](docs/bakery.png) |
| **海岸线的晚班车** | **面包坊里的石炉** |
| ![车厢里的乘客](docs/passengers.png) | ![烤面包的约瑟](docs/oven.png) |

**先去看看世界。** 35 个舆图地点，5 座机场，地图边界内约 25.64 平方公里，含水面。按 **M** 后反复按 **W**、**S** 或 **A** 依次选择西境、南境或区际机场，回车出发。想自己飞，先在舆图设定目的机场，按住 W 起飞，升空后按 G 由塔台引导降落。

**骑摩托过河。** 到室外空地按 **8** 调车，**E** 上下车，**I** 整理 180 千克的货箱。第一人称骑行，燃油无限，遇水放下浮筒。Shift 加速，空格刹车，F 车灯，V 后视镜。雪地会多滑一段，满载时也要早点收油。

| 第一人称驶上白鹿桥 | 山脊上的烬岭长垣 |
| --- | --- |
| ![摩托实机视角，后视镜里能看到来路](docs/bridge_ride.png) | ![城墙随山脊延伸](docs/ridge.png) |
| **湖边等小水獭换气** | **林下跟着欧獾找菌子** |
| ![水獭](docs/otters.png) | ![欧獾](docs/badger.png) |

**把守城交给驻军。** 长垣沿地形延伸约 5.27 公里。主防段仍要提防冲门和攀爬，东西两关能自动开闭。城外按 **O** 管理自动守备，**Q** 切换随行无人机，**X** 架设野外哨戒炮。技能扩为 12 项，后期升级需要更多技能点。

**进站就能歇脚。** 34 处有人值守的驿站与邮亭，各有两位居民。面向居民按 **E** 领物资或接信。按 **J** 打开驻站簿，交物资、点夜灯、装第二座哨机，或请人指路到附近的客房。带着家信可从舆图直接前往收信站。每送五封，多得一点技能。

**在喜欢的地方住下来。** 14 处聚落有 30 间挂牌客房。开门进去，在火炉旁取暖、煮鱼汤、修理装备或过夜。进屋按 **J** 添置设备，架起天线后，在舆图按 **H** 回到登记的房间。对准床头相框按 **E**，在相册选中自己的照片按 **V** 换上。人物交流使用文字、表情与动作，没有角色语音。

| 深夜的磨坊烤房 | 金麦屋的炉火 |
| --- | --- |
| ![点亮夜灯后的驿站](docs/mill_market.png) | ![可以修缮的旅舍](docs/castiron.png) |
| **南门的陆岚** | **东街的松影照相馆** |
| ![雪夜里的巡路员](docs/lan.png) | ![暗房与冲印台](docs/darkroom.png) |

[查看 2.6 全境舆图](docs/atlas26.png)　·　[翻开驻站簿](docs/registry.png)　·　[登上西境缆车](docs/cable.png)　·　[去海萤商店街](docs/arcade.png)

预告和图片来自 Godot 运行画面。部分镜头使用独立场景、预设机位、设定的动物出场位置和隐藏界面，预告另做了剪辑、字幕和声音混合。预告中的电车镜头拍摄于添加乘客之前，水獭镜头拍摄于加入甩毛动作之前。模型、姿势与室内结构有复用，挂牌客房和特定商店可以进入。

## 2.5 河对岸那盏灯

想先回家，标题按 **O**。松火小屋在雪松镇中央，沿路灯走，推开门就能看见炉火。到茶桌旁按 **P** 坐下，按 **E** 调小油灯，按住 **R** 看窗外的光线慢慢变暗。松开就恢复正常时间。坐着也能用 **T** 拍照。退出取景后按空格起身。

![垂柳下游过的苍鹭](docs/willow.png)

想去河谷，标题按 **R**。在野外按 **M** 再按 **R**，选 **06 双瀑潭** 和「沿步道引路」。沿着金色路标走到红信箱，面向水面找木栈桥。

1. 走上甲板按 **E** 放开绞盘。船停在对岸时，站在码头上按 **E** 把它召回来。途中能转身看瀑布、拍照和存档。落水时游回船边，按 **E** 爬梯。
2. 北岸左边有盏提灯。进洞按 **F** 开手电，沿电缆走到天井。对着红色手轮按住 **E**，等指针升起，廊灯亮起后往里走。
3. 在值班桌前按 **E**。左右箭头微调，上下箭头粗调，或直接点刻度。把频率调到墙上的数字，再按 **E** 收听。首次接通可得 42 零件、140 经验，护卫无人机与林间前哨的回充速度提高 35%。

| 双瀑水文站 | 雪松镇南门 |
| --- | --- |
| ![北岸电台](docs/receiver.png) | ![雪夜归家](docs/town_gate.png) |

南门内侧有两座木梯，沿巡廊可以走到四角哨塔。六处墙哨会在夜里扫灯，拦截追来的感染者和变异兽，射界受阻时停火。门灯琥珀色表示落锁，暖白表示升降中，青绿色表示能通过。镇外探索时，**Q** 切换无人机护卫，**X** 布设或回收便携哨戒炮，**G** 规划林间前哨。

想找个安静的地方看天气，可以在暖雨过后背向低斜的太阳，远处有时会出现两圈彩虹。晴夜朝南看银河，朝北找极光。雷暴里先见电光，隔几秒才听见雷声。

## 2.4 来自上游的信

标题按 **R**，会从白鹿桥北岸出发。走过桥，在右手边的红信箱取出第一封家书。沿河向西，经过鹿鸣滩，上坡去看雾落潭。向东顺流而下，能听到双瀑潭的水声。天黑前挑一处干地，搭一间带哨机的小木屋。

![白鹿河谷傍晚的山坡](docs/autumn.png)

| 林间前哨 | 拉开观景窗 |
| --- | --- |
| ![前哨炉火与卧榻](docs/wayhouse.png) | ![前哨室外雪景](docs/window.png) |
| **山腰的巡林站** | **西窗测向镜** |
| ![林火瞭望站](docs/lookout.png) | ![测向镜和电台](docs/west.png) |

- **M 再按 R** 展开步道图。沿着罗盘上的金色圆点找七座邮亭，靠近按 **E** 取信。到过的邮亭可直接返回。七封信集齐后能拿到搭一座前哨的零件和两点技能。
- **G** 在野外选址，**Q** 旋转，**E** 确认。第一座前哨用 75 零件，搬迁用 12 零件，门廊工作台用 35 零件再加一台哨机。前哨建好后可从大地图回到屋内，在茶炉前烧水，打开窗看天色。
- **Y** 在浅水边抛竿。鱼漂下沉后按左键或空格提竿，张力过高就放线。**U** 装取溪水，过滤或煮沸后饮用。
- **T** 举起相机。左键拍照，右键锁焦，滚轮变焦。**Tab** 进影集，打开一张照片按 **V** 挂到雪松镇松火小屋的床头。河道上有苍鹭、绿头鸭和翠鸟，山脊上会有金雕盘旋。八处景观和四种飞鸟各有图鉴奖励。
- **M** 点选林火瞭望站。沿着木梯上楼，在绿门前按 **E**。修理电台、开窗、转动测向镜，找到山间烟柱并报告火情。每日完成巡查可领 22 零件。

## 2.3 冬日来客

标题按 **O** 到雪松镇。西北角的伐木工坊里，靠近锯台俯身看手锯，按 **E** 将 10 个零件做成 2 个松木构件。做两次，在商铺里按 **B**，就能给镇北添一座观星廊。等到天黑，沿木梯上墙，转动望远镜寻找星潮鳐。

| 北地食堂 | 北墙观星廊 |
| --- | --- |
| ![北地食堂](docs/dining.png) | ![北墙观星廊](docs/belvedere.png) |
| **火炉旁的摇椅** | **极光下的天文镜** |
| ![松火小屋](docs/reading.png) | ![天文镜](docs/telescope.png) |

- 两条街上的六间店都有可开关的门、透光的霜窗和各自的店主。看店主可以聊天，看柜台可以干活，窗边还备着物资、图纸和电台。
- 在食堂煮汤、领路粮，去驿站给雪靴打蜡，到药草铺研药，去供暖站灌热水。守夜人帮你校准罗盘，标出尚未记录的景点。
- 用构件搭建阅读角、花窗、药草烘架和观星廊。建成后可以坐下看书、增加补给、敲响星铃，或转动镜筒观星。
- 踩过雪面会留下鞋底纹路，降雪会逐渐填平足迹。室内外炉火重新制作了燃烧的木柴、炭缝、火星和轻烟。

## 2.2 雪松镇

标题按 **O** 进入远行档，直接抵达长垣东侧的雪松镇。门廊下按 E 开门，床边选择醒来的时间，壁炉旁可以烤鱼。到了晚上，带着望远镜去屋外寻找星潮鳐。

![雪松镇上空的星潮鳐](docs/winter_home.png)

| 松火小屋 | 辉晶石门的极光灵鹿 |
| --- | --- |
| ![小屋](docs/hearth.png) | ![灵鹿](docs/guardian.png) |
| **雾泉谷** | **群星台** |
| ![温泉](docs/springs.png) | ![星台](docs/orrery.png) |

- **O** 管理守军、回家、建设温室和灯道。长垣自动防守时可移交战斗，自由探索。北岸四门也有自动哨塔。
- **Q** 在野外步行时切换无人机护卫模式。**X** 在缓坡或平台架设可随时转移的哨戒炮。
- **M** 查看 35 个地点。在辉晶石门、雾泉谷、群星台分别按 E 互动可以升级守备。三处景点东南方向都有一只可以结缘的极光灵鹿。
- **F12** 手动存档。标题的 **F9** 从上次远行位置继续，**O** 回到同一远行档的雪松镇。剧情、生存、爽局也可以通过局内的 O 面板回家。

## 2.1 新玩法

| 雨中扎营 | 长垣初雪 |
| --- | --- |
| ![营地和集水桶](docs/raincamp.png) | ![雪中的长垣](docs/snowfall.png) |

- **巡航搜救**　飞离跑道后按 J，靠近橙色信号后按住右键，稳定识别 2.4 秒，再按 F 通报。五个求救点一共能救回六位居民。
- **战地救援**　长垣守军受击倒地时，在他身边按 E 包扎。没有医疗包时仍能施救，需要守住更久。
- **追踪与安抚**　步行按 N 观察蹄印或爪印。骑马停稳后按 H 轻拍马颈，恢复坐骑体力。
- **风雨和营火**　M 查看目的地天气。剧情或远行模式下按 B 扎营，雨水会积存在营地。按 U 装取生水，按 I 用滤芯过滤。

2.6 沿用前几个版本的本地存档。建议升级前手动保存进度，升级后避免用旧版覆盖同一档位。切换版本前先保存并退出，以免两个版本同时写入同一个档位。

## 游戏实机

| 驾驶海燕 709 飞越雪线 | 扬帆前往湖心岛 |
| --- | --- |
| ![侦察飞行](docs/airborne.png) | ![航行](docs/voyage.png) |
| **观察野生动物** | **在栈桥垂钓** |
| ![林地马鹿](docs/stag.png) | ![垂钓](docs/fishing.png) |
| **金穗风车原** | **烬岭长垣** |
| ![风车原](docs/mill.png) | ![长垣](docs/longwall.png) |

实机画面取自验证场景和脚本控制的游玩过程，部分画面隐藏了界面。

## 第一次玩

- **Enter** 开始北岸纪事。先读电台消息，再按 F5 回到社区。T 打开指挥台，I 查看背包。
- **F9** 从标题进入独立远行档。E 登上侦察机，按住 W 直到升空。M 标记静水湖港，Q 巡航，B 空投，G 自动返航。
- **F10** 在游戏内前往烬岭长垣。J 点燃烽火，K 点燃壕沟，L 呼叫炮火，E 操作绞盘。夜里向北看，有机会看到极光。
- **F8** 在标题开启爽局，局内可独立切换无敌、无限弹药、免费建造、一击必杀等规则。Q 快速布防，G 开始迎战。
- 城外用 N 观察野生动物，在机场东侧用 E 喂马，P 召回。到栈桥按 E 驾帆船，F 寻找漂流箱。也可以留在码头，Y 抛竿钓鱼，按住空格收线。详见[中文玩法说明](玩法说明.txt)。

![2.6 北岸全境地图](docs/atlas26.png)

## 从源码运行

1. 使用 Git 克隆本仓库，或解压 GitHub 的源码包。素材已包含在项目中，首次导入需要额外磁盘空间。
2. 准备 Godot **4.8 stable 标准版**。在项目管理器中导入根目录的 `project.godot`，等待首次资源导入完成。
3. 按 F5 启动主场景。命令行也可在项目根目录运行下列 PowerShell 命令。把示例路径换成实际 Godot 控制台程序路径。

```powershell
$godot = 'C:\Tools\Godot\Godot_v4.8-stable_win64_console.exe'
& $godot --headless --path . --editor --import
& $godot --path .
```

macOS 通过 MoltenVK 使用 Metal，Windows 使用 Vulkan。首次启动需要编译着色器并加载整个地形、植被和聚落。按 **F11** 切换全屏，按 **Esc** 切换画质。高分屏默认使用自动模式，界面和文字始终保留窗口分辨率。

| 画质 | 3D 场景 |
| --- | --- |
| 自动 | 默认以约 210 万像素为目标，最低为原尺寸的 50%。连续 4 秒平均低于 43 帧时降低开销，稳定在 58 帧以上约 24 秒后恢复 |
| 高清 | 使用原分辨率，保留远景阴影和环境光遮蔽 |
| 流畅 | 默认用不超过原尺寸 72% 的宽高渲染，缩短远景阴影、减少远处模型细节、关闭环境光遮蔽 |

## 构建 macOS 版本

在 Mac 上使用 Godot **4.8 stable 标准版**及同版本导出模板。根目录运行以下命令。也可以通过 `GODOT` 指定编辑器的可执行文件路径。

```sh
GODOT=/Applications/Godot.app/Contents/MacOS/Godot bash ./build-macos.sh
```

脚本会执行资源导入、航线、全境和外勤测试，导出通用应用，检查签名和两种架构，再用导出的程序跑一遍灯岛测试。默认目录为项目同级的 `Emberwatch-macOS`，ZIP 内含应用、玩法和署名文件。预设采用本地临时签名，未做 Apple 公证。

### 画质与灯岛配置

离线客户端启动时读取画质设置，首次装载全境时读取灯岛设置。两者均使用 `user://apollo.application.json`。文件采用 Apollo Config Service 的 application 命名空间响应格式，从部署端导出到存档目录即可。缺失、非数字或越界的字段回退到 `scripts/apollo.gd` 中对应的默认值或 `scripts/display_profile.gd` 中的画质默认值。游戏不需要联网，也不在安装包中保存服务凭据。

```json
{
  "configurations": {
    "emberwatch.display.frameLimitFps": "120",
    "emberwatch.display.sampleSeconds": "4",
    "emberwatch.display.recoverySeconds": "24",
    "emberwatch.display.reduceBelowFps": "43",
    "emberwatch.display.recoverAboveFps": "58",
    "emberwatch.display.automaticMegapixels": "2.1",
    "emberwatch.display.fastRenderScale": "0.72",
    "emberwatch.display.fastLodPixels": "2.4",
    "emberwatch.display.fastFieldShadowMeters": "112",
    "emberwatch.display.stationDrawMeters": "720",
    "emberwatch.display.dockedShipsMeters": "615",
    "emberwatch.display.rockDrawMeters": "223",
    "emberwatch.display.beachGrassMeters": "109",
    "emberwatch.islands.pierFoamMeters": "96",
    "emberwatch.islands.mooringMeters": "14.5",
    "emberwatch.islands.flashSeconds": "0.65",
    "emberwatch.islands.gapSeconds": "0.27",
    "emberwatch.islands.sweepSeconds": "14",
    "emberwatch.islands.consoleReachMeters": "3.25",
    "emberwatch.islands.gateWidthMeters": "50",
    "emberwatch.islands.goldSeconds": "205",
    "emberwatch.islands.partsPerLamp": "24",
    "emberwatch.islands.xpPerLamp": "90",
    "emberwatch.islands.firstFinishParts": "60",
    "emberwatch.islands.shoreGuideMeters": "120",
    "emberwatch.islands.wakeIntensity": "1"
  }
}
```

## 构建 Windows 版本

使用与编辑器相同版本的导出模板。在 Godot 的「编辑器 → 管理导出模板」中安装 **4.8 stable** 模板。根目录已提供 `Windows` 导出预设，资源内嵌到可执行文件。

```powershell
.\build.ps1 -Godot $godot
```

脚本依次导入资源、执行十五组回归测试、生成发行版，并复制中文说明和署名文件。默认写入项目同级的 `Emberwatch-Windows` 目录。可用 `-Output` 指定项目之外的目录，`-TestOnly` 仅运行导入与测试。也可在 Godot 的「项目 → 导出」选择 Windows，或直接执行以下命令。

```powershell
New-Item -ItemType Directory -Force ..\Emberwatch-Windows | Out-Null
& $godot --headless --path . --export-release Windows '..\Emberwatch-Windows\余烬防线.exe'
```

手动分发时请附带 `玩法说明.txt`、`CREDITS.txt`、`GODOT-LICENSES.txt`。自定义预设要保留 `*.land` 和 `*.trail`，它们存放地形与道路数据。

## 运行测试

完成首次导入后，在项目根目录运行。十五组测试只使用专门的验证存档与相册。完成标记中的 `failures 0` 表示全部通过。

```powershell
& $godot --headless --path . --fixed-fps 60 --quit-after 9000 -- --verify=tests
& $godot --headless --path . --fixed-fps 60 --quit-after 9000 -- --verify=wtests
& $godot --headless --path . --fixed-fps 60 --quit-after 9000 -- --verify=ctests
& $godot --headless --path . --fixed-fps 60 --quit-after 9000 -- --verify=ttests
& $godot --headless --path . --fixed-fps 60 --quit-after 9000 -- --verify=rtests
& $godot --headless --path . --fixed-fps 60 --quit-after 9000 -- --verify=ftests
& $godot --headless --path . --fixed-fps 60 --quit-after 9000 -- --verify=htests
& $godot --headless --path . --fixed-fps 60 --quit-after 9000 -- --verify=ntests
& $godot --headless --path . --fixed-fps 60 --quit-after 9000 -- --verify=stests
& $godot --headless --path . --fixed-fps 60 --quit-after 9000 -- --verify=btests
& $godot --headless --path . --fixed-fps 60 --quit-after 9000 -- --verify=ltests
& $godot --headless --path . --fixed-fps 60 --quit-after 9000 -- --verify=trtests
& $godot --headless --path . --fixed-fps 60 --quit-after 9000 -- --verify=atests
& $godot --headless --path . --fixed-fps 60 --quit-after 9000 -- --verify=dispatch
& $godot --headless --path . --fixed-fps 60 --quit-after 9000 -- --verify=islands
```

## 存档

macOS 存档位于 `~/Library/Application Support/Godot/app_userdata/余烬防线/`。Windows 默认目录为 `%APPDATA%\Godot\app_userdata\余烬防线\`。剧情、生存、爽局和开放世界远行使用四个独立档位。F12 手动存档，Esc 菜单读取手动或自动记录。手动记录不会被自动存档覆盖。主记录损坏时会尝试上一份备份。守城、剧情外勤和遗迹战斗期间保留最近的安全进度。

标题 **D、W、S、R、O** 都沿用远行档，依次前往雾笛屿、风铃牧谷、日暮坂、白鹿河谷和雪松镇。要保留之前的落脚点，可在局内先用 F12 保存。野外相册在存档目录下的 `field_album`。原图、缩略图和拍摄记录由不同进度共用，墙上挂的照片和收集进度随档保存。备份或迁移时请连同相册一起复制。

## 项目结构

| 路径 | 用途 |
| --- | --- |
| `main.tscn`、`scripts/game.gd` | 入口、输入、战斗、存档和场景切换 |
| `city.gd`、`sanctuary.gd`、`fort.gd`、`swarm.gd` | 城区、居民区、建造与尸潮 |
| `campaign.gd`、`story.gd`、`pack.gd`、`sortie.gd` | 剧情、社区经营、物品和外勤 |
| `frontier.gd`、`landscape.gd`、`places.gd`、`woodland.gd` | 大地图、地貌、聚落和植被 |
| `light_isles.gd`、`light_station.gd`、`island_watch.gd`、`channel_race.gd` | 灯岛地形、灯塔与引航台、海图、灯号与试航 |
| `flight.gd`、`sailing.gd`、`angling.gd`、`wildlife.gd`、`rider.gd`、`ecology.gd` | 空中巡航、航海、垂钓、坐骑和生态 |
| `bastion.gd`、`relics.gd` | 长垣守夜、裂谷与墓地 |
| `trades.gd`、`shop_art.gd`、`belvedere.gd`、`snowprints.gd`、`logfire.gd` | 商铺、工艺、扩建、雪印和炉火 |
| `hearth.gd`、`outpost.gd`、`wallbattery.gd` | 雪松镇、家园建设、护卫与自动防守 |
| `pilgrimage.gd`、`aurora_stag.gd`、`skyray.gd` | 北境探索、灵鹿和星潮鳐 |
| `whitehart.gd`、`river_mail.gd`、`avian.gd`、`fish_art.gd` | 白鹿河、河邮、飞鸟和渔获 |
| `river_ferry.gd`、`hollow.gd`、`riparian.gd` | 缆渡、水文站和河岸生态 |
| `fireside.gd`、`watchwall.gd` | 炉边休息、巡廊和自动哨位 |
| `wayhouse.gd`、`lookout.gd`、`field_camera.gd` | 前哨、瞭望站和摄影 |
| `atmosphere.gd`、`shoreline.gd`、`understory.gd` | 天空、波浪、潮间带与林下植被 |
| `recovery_job.gd`、`road_threat.gd` | 驿站外勤、静默行动、扑击和搜身 |
| `trailbike.gd`、`rainbird.gd`、`tireprint.gd` | 摩托、骑行和车辙 |
| `airways.gd`、`ridgewall.gd`、`range_limits.gd` | 机场、长垣与世界边界 |
| `relay_network.gd`、`relay_ledger.gd`、`wayfarer.gd` | 驿站居民、守备、委托与客房 |
| `alpine.gd`、`southtown.gd`、`riverfolk.gd` | 西境山村、南岸电车与野生动物 |
| `homecoming.gd`、`neighbors.gd`、`studio.gd` | 雪松镇人物、灯牌与暗房 |
| `assets/` | 网格、动画、纹理、声效、配乐和地形数据 |

表内的 GDScript 文件位于 `scripts/`。如需改地貌，可用安装了 NumPy、SciPy 和 Pillow 的 Python 运行 `tools/land.py`。在有图形环境的 Godot 中用 `--script res://tools/orchard.gd` 可重新生成树木模型和远景图。如需重建河谷，依次运行 `tools/watershed.py`、`tools/footchart.py`、`tools/crags.py` 和 `tools/hollow.py`。重建南境、西境和跑道还要依次运行 `tools/southern.py`、`tools/west.py`、`tools/airregion.py`。雨燕模型可由 `tools/trailbike.py` 生成，需要 NumPy 和 trimesh。这些命令会覆盖派生资源，普通构建可以直接使用已提交的文件。

## 素材和许可

第三方模型、动作、贴图、音效和修改说明见 [CREDITS.txt](CREDITS.txt)，引擎及其组件见 [GODOT-LICENSES.txt](GODOT-LICENSES.txt)。各素材适用各自的许可条款。
