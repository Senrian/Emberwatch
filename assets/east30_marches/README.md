# 湖山边境

这里的 4 米高程网格覆盖 X 4096–14336、Z −4096 至 −1024。北部山脊接续原有远景，西和南边界逐点复用相邻地形的末列与首行。七个镇和一座口岸共用道路、桥梁、草地与水位的实测坐标。

## 数据文件

- `alps.land` 按 Z 行、X 列保存 769 × 2561 个小端 float32 世界高程，单位米。紧随其后的同尺寸字节图保存离公路中心的距离，单位 0.25 米，限幅 63.75 米。
- `paint.land` 包含每个 256 米分块的高程上下界、是否临水、路面标线、湖河水位和岸边距离。水面和地面高度独立采样，桥面另由 `deck(p,floor_y)` 判定。
- `roads.trail` 用 JSON 存储公路中心线、三座桥梁的起讫与拱高，以及八块地基的中心、半宽、半深和高程。两座口岸的高架由独立的交通模块负责。
- `woodland.land` 与东岸共用分块树冠、树根碰撞和分层实例格式。每 256 米一组远景，近处按 64 米分块唤醒树木和倒木。山岩 `strata.land` 共享东岸九种侵蚀岩层的渲染和碰撞模型。
- `streambanks.land` 根据河岸线单独存储 144 米一组的水草、泥滩、鸢尾与浅水卵石。 `verges.res` 保留按地块划分的公路设施、崖边石栏、金属护栏和木栅栏，与其碰撞壳一同按距离激活。
- 湖山与西屿共用 `tools/east30_marches_cache.py` 生成林带与河岸缓存。岸石和泥滩实例的第三个自定义分量存储本地水位减去基点高程，负值表示露出水面。白帆湖栈桥、通往水上机场的通道和起降区均预留通行空间。
- `east30_marches_tiles.gd` 负责近处地面碰撞和地貌网格，`east30_marches_profile.gdshaderinc` 让内侧顶点在切换前逐渐贴合下一档三角面。每边固定共享原始的 65 个高程点。碰撞和地图都读取原始高程。
- `fescue.res`、`marguerite.res`、`gentian.res` 和 `buttercup.res` 为真实茎叶与花瓣构成的多级细节网格。人物、车辆经过时沿用现有的风和踩踏纹理。

## 生成顺序与检查

1. 先准备 `assets/highroad/cordillera.land`、`assets/east29/delta.land`、`assets/east29_fields/far_range.land`。
2. 在工程根目录用带 NumPy、SciPy 的 Python 依次运行 `python tools/east30_marches.py`、`python tools/east30_marches_greens.py` 与 `python tools/east30_marches_wetlands.py`。主脚本同时检查站点水平度、道路坡度、接缝高度与两条河流的连通性。
3. 用 Godot 4.8 运行 `--headless --path . --script res://tools/east30_marches_botany.gd` 生成野花，以相同方式运行 `east30_marches_verge.gd` 生成路旁设施。
4. 用 `--headless --path . --fixed-fps 60 --script res://tools/east30_marches_check.gd` 检查共享边界、公路、桥梁射线、路旁障碍、碰撞分块和植物的加载与释放。末尾加 `-- short` 只检查静态道路和地形。检查程序使用独立场景，不访问玩家存档。
5. 备齐西屿数据后，运行 `--headless --path . --fixed-fps 60 --script res://tools/east30_marches_profile_check.gd`。它逐三角形检查投影、边界和过渡过程中的面朝向，并核对两地的河口水位、植被显示范围和海蚀洞灯号视线。
6. 变更主地形后用 `tools/world_chart.py` 同步更新地图，并确认两条引桥和渡运路线的净空。

## 素材来源

谷地、曲线公路、桥梁、路旁设施和草甸花卉均由本项目脚本生成。复用的树冠、湿地植物、石块及山岩来自 `assets/east29_fields`、`assets/garden29`、`assets/north`。材质复用项目现有的 Poly Haven CC0 素材，包括 Rocky Trail 02、Grass Ground、Rock Face 03、Snow 02、Low Tide Rocks、Weathered Brown Planks、Worn Asphalt、Concrete Pavement 02 和 Cracked Concrete Wall。原始来源与作者见根目录 `CREDITS.txt`、`assets/shoreline/CREDITS.txt` 及 `assets/east29_fields/README.md`。
