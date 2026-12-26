# 余烬防线 · Emberwatch

**你走得再远，雪松镇都有人给你留灯。**

[![余烬防线 · 从白鹿河畔到雪松镇。点击下载实机预告](docs/emberwatch.gif)](https://github.com/Senrian/Emberwatch/releases/download/v2.5/Emberwatch-v2.5-Trailer.mp4)

[**下载 Windows 版**](https://github.com/Senrian/Emberwatch/releases/download/v2.5/Emberwatch-v2.5-Win64.zip)　 · 　[**看实机预告**](https://github.com/Senrian/Emberwatch/releases/download/v2.5/Emberwatch-v2.5-Trailer.mp4)　 · 　[中文手册](玩法说明.txt)　 · 　[版本说明和校验值](https://github.com/Senrian/Emberwatch/releases/tag/v2.5)

预告在 Godot 内录制，部分镜头使用独立场景，安排了机位、动物位置和事件触发。

出城时，把墙头交给哨兵。顺着白鹿河往下游走，听水声找瀑布，摇醒河对岸停摆的水轮机。也可以在林子里架起自己的前哨，让无人机盯着身后，腾出双手钓鱼、拍照。入夜后回家，把路上的一张相片挂在床头。

解压 Windows 压缩包，双击 **余烬防线.exe**。按 **O** 回家，**R** 去河谷，**F9** 从上次停留处继续。想直接试火力，按 **F8** 开爽局。存档保存在本机。

这是用 **Godot 4.8** 制作的单人离线 3D 生存与守城游戏。当前版本面向 Windows x86_64，使用 Forward+ 渲染。人物、动物和武器使用带贴图的模型，地形、聚落、森林、天空和动态交互在运行时构建。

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
- **M** 查看 25 个地点。在辉晶石门、雾泉谷、群星台分别按 E 互动可以升级守备。三处景点东南方向都有一只可以结缘的极光灵鹿。
- **F12** 手动存档。标题的 **F9** 从上次远行位置继续，**O** 回到同一远行档的雪松镇。剧情、生存、爽局也可以通过局内的 O 面板回家。

## 2.1 新玩法

| 雨中扎营 | 长垣初雪 |
| --- | --- |
| ![营地和集水桶](docs/raincamp.png) | ![雪中的长垣](docs/snowfall.png) |

- **巡航搜救**　飞离跑道后按 J，靠近橙色信号后按住右键，稳定识别 2.4 秒，再按 F 通报。五个求救点一共能救回六位居民。
- **战地救援**　长垣守军受击倒地时，在他身边按 E 包扎。没有医疗包时仍能施救，需要守住更久。
- **追踪与安抚**　步行按 N 观察蹄印或爪印。骑马停稳后按 H 轻拍马颈，恢复坐骑体力。
- **风雨和营火**　M 查看目的地天气。剧情或远行模式下按 B 扎营，雨水会积存在营地。按 U 装取生水，按 I 用滤芯过滤。

2.5 沿用前几个版本的本地存档。建议升级前手动保存进度，升级后避免用旧版覆盖同一档位。切换版本前先保存并退出，以免两个版本同时写入同一个档位。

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

![北岸全境地图](docs/worldmap.png)

## 从源码运行

1. 使用 Git 克隆本仓库，或解压 GitHub 的源码包。素材已包含在项目中，首次导入需要额外磁盘空间。
2. 准备 Godot **4.8 stable 标准版**。在项目管理器中导入根目录的 `project.godot`，等待首次资源导入完成。
3. 按 F5 启动主场景。命令行也可在项目根目录运行下列 PowerShell 命令。把示例路径换成实际 Godot 控制台程序路径。

```powershell
$godot = 'C:\Tools\Godot\Godot_v4.8-stable_win64_console.exe'
& $godot --headless --path . --editor --import
& $godot --path .
```

建议使用支持 Vulkan 的独立显卡和中文系统字体。第一次进入远野会加载整片地形、植被与聚落。Esc 菜单里可以调低画质，F11 切换全屏。

## 构建 Windows 版本

使用与编辑器相同版本的导出模板。在 Godot 的「编辑器 → 管理导出模板」中安装 **4.8 stable** 模板。根目录已提供 `Windows` 导出预设，资源内嵌到可执行文件。

```powershell
.\build.ps1 -Godot $godot
```

脚本依次导入资源、执行城防、远野、雪松镇、商铺、河谷、摄影与屋舍七组回归测试、生成发行版，并复制中文说明和署名文件。默认写入项目同级的 `Emberwatch-Windows` 目录。可用 `-Output` 指定项目之外的目录，`-TestOnly` 仅运行导入与测试。也可在 Godot 的「项目 → 导出」选择 Windows，或直接执行以下命令。

```powershell
New-Item -ItemType Directory -Force ..\Emberwatch-Windows | Out-Null
& $godot --headless --path . --export-release Windows '..\Emberwatch-Windows\余烬防线.exe'
```

手动分发时请附带 `玩法说明.txt`、`CREDITS.txt`、`GODOT-LICENSES.txt`。自定义预设要保留 `*.land` 和 `*.trail`，它们存放地形与道路数据。

## 运行测试

完成首次导入后，在项目根目录运行。七组测试只使用专门的验证存档与相册。完成标记中的 `failures 0` 表示全部通过。

```powershell
& $godot --headless --path . --fixed-fps 60 --quit-after 9000 -- --verify=tests
& $godot --headless --path . --fixed-fps 60 --quit-after 9000 -- --verify=wtests
& $godot --headless --path . --fixed-fps 60 --quit-after 9000 -- --verify=ctests
& $godot --headless --path . --fixed-fps 60 --quit-after 9000 -- --verify=ttests
& $godot --headless --path . --fixed-fps 60 --quit-after 9000 -- --verify=rtests
& $godot --headless --path . --fixed-fps 60 --quit-after 9000 -- --verify=ftests
& $godot --headless --path . --fixed-fps 60 --quit-after 9000 -- --verify=htests
```

## 存档

默认目录为 `%APPDATA%\Godot\app_userdata\余烬防线\`。剧情、生存、爽局和开放世界远行使用四个独立档位。F12 手动存档，Esc 菜单读取手动或自动记录。手动记录不会被自动存档覆盖。主记录损坏时会尝试上一份备份。守城、剧情外勤和遗迹战斗期间保留最近的安全进度。

标题 **R** 与 **O** 都沿用远行档，分别从白鹿河谷和雪松镇继续游玩。要保留之前的落脚点，可在局内先用 F12 保存。野外相册在存档目录下的 `field_album`。原图、缩略图和拍摄记录由不同进度共用，墙上挂的照片和收集进度随档保存。备份或迁移时请连同相册一起复制。

## 项目结构

| 路径 | 用途 |
| --- | --- |
| `main.tscn`、`scripts/game.gd` | 入口、输入、战斗、存档和场景切换 |
| `city.gd`、`sanctuary.gd`、`fort.gd`、`swarm.gd` | 城区、居民区、建造与尸潮 |
| `campaign.gd`、`story.gd`、`pack.gd`、`sortie.gd` | 剧情、社区经营、物品和外勤 |
| `frontier.gd`、`landscape.gd`、`places.gd`、`woodland.gd` | 大地图、地貌、聚落和植被 |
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
| `assets/` | 网格、动画、纹理、声效、配乐和地形数据 |

表内的 GDScript 文件位于 `scripts/`。如需改地貌，可用安装了 NumPy、SciPy 和 Pillow 的 Python 运行 `tools/land.py`。在有图形环境的 Godot 中用 `--script res://tools/orchard.gd` 可重新生成树木模型和远景图。如需重建河谷，依次运行 `tools/watershed.py`、`tools/footchart.py`、`tools/crags.py` 和 `tools/hollow.py`。这些命令会覆盖派生资源，普通构建可以直接使用已提交的文件。

## 素材和许可

第三方模型、动作、贴图、音效和修改说明见 [CREDITS.txt](CREDITS.txt)，引擎及其组件见 [GODOT-LICENSES.txt](GODOT-LICENSES.txt)。各素材适用各自的许可条款。
