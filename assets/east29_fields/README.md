# 东岸田园、林地、海滩与观景步道

本目录的作物、树木、花池、大棚、湿地植物、海蚀岩、观景步道、普通燕鸥和碰撞网格都由项目内的脚本生成。游戏启动时直接读取生成好的网格与地形数据。

## 来源与署名

- 本目录的网格由 `tools/east29_crops_*.gd` 中的枝条、曲面、茎叶与岩层生成程序创建。预生成的树冠图集也采用项目内已有的四种北境树冠（`assets/north/grove_0.res` 至 `grove_3.res`）。
- 着色器和周边摆设复用项目已有的 Poly Haven 素材（CC0 1.0）。素材包括 Tree Small 02、Concrete Pavement 02、Rocky Trail 02、Aerial Grass Rock、Rock Face 03、Snow 02、Medieval Wood、Weathered Brown Planks、Worn Asphalt、Exterior Aircon Unit、Boulder 01、Fern 02、Rock Moss Set 01、Dead Tree Trunk，以及 Dimitrios Savva 制作的 Low Tide Rocks。原始来源见项目根目录 `CREDITS.txt` 和 `assets/shoreline/CREDITS.txt`。
- 水塘、藕田、茶园与海滩使用项目内 `assets/garden29` 的荷花、浮叶、睡莲、香蒲、茶树、浅滩与贝壳等模型。金雕、苍鹭、白鹭与绿头鸭共用原有 `avian` 系列的骨架、姿态与羽毛网格，普通燕鸥使用独立的网格和翅膀动画。

## 重新生成

1. 在工程根目录使用 Godot 4.8 的 `--headless --path . --script res://tools/east29_crops_名称.gd` 分别运行网格脚本。名称为 `berm`、`canopy`、`coast`、`food`、`grain`、`palms`、`shelter`、`wayside`、`plaza`、`beds`、`meadow`、`marsh`、`seabird` 和 `outcrops`。`writer` 提供共用的网格生成方法。
2. 修改树木形状或尺寸后，使用带有图形渲染的 Godot 执行 `--path . --script res://tools/east29_crops_stands.gd`。该脚本从侧面、斜上方和正上方渲染 11 组树冠，并生成运行时使用的 `silhouettes.land`。
3. 修改地形、道路、桥梁、村镇地块或 `easements.land` 的预留范围后，先更新 `assets/east29/delta.land` 和 `assets/east29/roads.trail`，然后运行 `python tools/east29_crops_forest.py`。它依赖 NumPy 和 SciPy，输出 `woodland.land` 和 `strata.land`，包含树冠投影、地形纹理、林木和岩层的摆放记录。
4. 运行 Godot 网格脚本 `faces` 生成贴合陡坡的 `lips.res`，运行 `pavilions` 生成六条步道、观景设施、植物群、互动位置和碰撞网格 `lookouts.res`。后者依次复用 `fieldwork`、`verges`、`joinery` 中的制作方法。地形高程变化后需要同步更新这两个文件。
5. 东岸扩展到 X 14336 时，`python tools/east29_crops_forest.py --retain-before 8960` 会保留原有 X 8960 以西的摆放记录。只在该范围的地形和道路未改变、且本地保留旧数据时使用此选项。另由 `python tools/east29_crops_skyline.py` 生成北部山脊 `far_range.land`，用于远景和湖山边境的高程参考。
6. 修改农田布局、作物网格或道路净空后，运行 `res://tools/east29_crops_store.gd` 生成可选的农田索引 `plots.land`。索引中缺失或已更改的地块会在游戏中按原始参数生成。
7. 用 `python tools/east29_crops_humus.py` 生成林下腐殖质、落叶、苔斑和表面坡向纹理 `humus.land`。用 Godot 网格脚本 `litter` 生成九种林下草木、倒枝、松果、菌菇与枯叶簇。三地共用这些网格，按玩家周围的 20 米格加载。
8. 可用同一 Godot 的 `--headless --path . --script` 运行 `res://tools/east29_fields_check.gd` 和 `res://tools/east29_crops_名称_check.gd`。名称包括 `stream`、`coast`、`planting`、`geology`、`lookouts`、`hike`、`flights`、`marsh`、`yield` 和 `transit`。这些检查覆盖分批加载、采摘与恢复、视距切换、树木、船只通航、建筑净空、山岩碰撞、传送位置、沿步道双向行走和鸟类识别。检查不读取玩家存档。
9. 备齐湖山与西屿数据后，运行 `litter_check` 和 `handoff_check`。前者检查三地草木的道路净空和贴地高度，后者往返穿过湖山与西屿各镇，验证两档画质下枝干与远景树冠的切换。每组 256 米的远景树冠分别记录十六个 64 米格的近景加载进度，远景随同格的枝叶逐渐退出。更换树木的量化精度后，需要重新检查树根落在哪一格。

## 接入

`east29_fields` 先接收村镇的田地、植被带和预留区域，随后 `east29_canopy` 注册远景树冠。此时生成 `east29_planting` 的行道树、庭院边缘与入口花池。正式场景执行 `fields.schedule()` 和 `fields.load_near()`，按距离分批建立作物和岸线。完整生成检查可使用 `fields.finish()`。田地的中心、长宽和变换均采用世界坐标，单位为米。田块内的 `points`、`produce` 和可采位置沿用相同的索引。`fields.harvest(plan,index,true)` 标记采摘，传入 `false` 会恢复这一位置，`fields.restore_harvest()` 会恢复全部已采位置。

观景点按编号保存在 `canopy.views.sites` 中。`start` 是步道入口，`at` 为观景台地面，`seat` 为座位前的地面，`face` 使用弧度，`focus` 为远处景物。读取存档或切换地点时，保留甲板上独立于地形的高度。鸟类识别沿用 `fields.observed(camera)` 和 `fields.observed_distance`。
