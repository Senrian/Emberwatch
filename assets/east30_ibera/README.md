# 西屿环湾

海岸覆盖 X −4096 至 0、Z 4096 至 7168。北侧共享北岸高程网格的最后一行，东侧共享东岸高程网格的第一列。海面固定在 Y −8 米。水磨村附近两条溪流和蓄水潭使用独立水位。

## 场地与通路

| 编号 | 社区 | 地基中心 X、Y、Z（米） | 主要地貌 |
|---|---|---|---|
| 241 | 白城港 | −2936，2，4936 | 北部内湾与渡轮岸线 |
| 242 | 落帆崖 | −3296，23，5920 | 向西下行的海蚀洞步道 |
| 243 | 葡萄酒村 | −1984，95，4936 | 橄榄林、等高线葡萄梯田、北坡峰台 |
| 244 | 水磨绿洲 | −1200，45，5264 | 溪谷、老桥和水潭 |
| 245 | 暖流港 | −768，2，6128 | 东侧海滩、南部跨海桥与机场公路 |

- 白城港的岸线在 X −2936、Z 4780。暖流港的岸线在 X −560、Z 6128。码头和船舶由交通模块布置。
- 西南机场沿东西向展开，跑道中心为 X −1112、Y 2.6、Z 6608。地形和林带均按进近净空裁剪。
- 海蚀洞入口位于 X −3648、Y −4.115、Z 6080。洞室中有天然采光孔，向西可见离岸石拱。峰台位于 X −2104、Y 266、Z 4544。
- 玩家站位及果串挂点由 `east30_ibera_trellis.gd` 记录。城内采摘点由 `east30_valley.gd` 的 `grapes` 和 `pluck` 控制。外围梯田按距离显示，独立于存档中的作物顺序。

## 运行数据

- `ibera.land` 按 Z 行、X 列储存 769 × 1025 个小端 float32 世界高程，间距 4 米。紧随其后的同尺寸无符号字节图记录离道路中心的距离，每单位 0.25 米。
- `paint.land` 先记录 16 × 12 个地块的高程上下界与临水标记，再记录独立压缩的路面、河面和河岸数据。`roads.trail` 为 JSON，包含地基、道路与三座桥梁。
- `trails.land` 按约 1 米间距保存两条步道的 X、踏面高程、Z、是否铺木、横坡。步道路面与梯田印迹分别写入 `trailmarks.land` 和 `vine_marks.land`。木阶与跨海桥的脚底高度均由 `deck(p,floor_y)` 提供。
- `verges.res` 保存路边护栏、转向标、挂索、步道、坡台及碰撞。外围葡萄梯田使用 `terraces.res`，与步道共用分块加载程序。
- `karst.res` 记录两座海蚀岩体的位置和 8 米碰撞分块。`karst_编号_层级.res` 是地貌的三级显示网格。远景仅加载低精度网格，靠近洞口后按需替换与生成碰撞。
- `wrack.land` 记录海蚀洞滩面的潮痕、石片、海藻、漂木和贻贝落点。洞内灯号到救援船的视线留空，不受岸石和燕鸥遮挡。
- `woodland.land`、`strata.land`、`streambanks.land` 与湖山边境共用数据格式。近景树种包括伞松、栓皮栎、橄榄、意大利柏和海枣。树下草甸沿用东岸的近景分块机制。酒庄庄园、机场、码头和洞内活动地面均预留净空。

## 重新生成与验证

1. 准备好 `assets/highroad/cordillera.land`、`assets/east29/delta.land` 和东岸已有网格。使用带 NumPy 与 SciPy 的 Python，在工程根目录依次执行 `tools/east30_ibera.py`、`tools/east30_ibera_paths.py`、`tools/east30_ibera_greens.py`、`tools/east30_ibera_wetlands.py`、`tools/east30_ibera_cavern.py` 和 `tools/east30_ibera_strand.py`。首个脚本调用 `east30_ibera_relief.py` 刻出山脊与冲沟，同时保护住宅、机场、道路和步道。
2. 使用 Godot 4.8 执行 `--headless --path . --script res://tools/east30_ibera_名称.gd`。名称依次为 `rockcache`、`trees`、`flora`、`wrack`、`vines`、`verge`、`terraces`。其中 `rockcache` 完成后，中间文件 `caverns.land` 可以移出发布目录。
3. 树冠变更后，执行 `--headless --path . --script res://tools/east30_ibera_projection.gd`，由 CPU 按真实叶片轮廓与深度生成每种树的侧面、斜上方与正上方图集。末尾追加 `-- proof=完整路径.png` 可以输出预览。带图形渲染的环境可另用 `east30_ibera_stands.gd` 拍摄图集。
4. 使用 `--headless --path . --fixed-fps 60 --script res://tools/east30_ibera_check.gd` 检查接缝、道路、桥面、机场、洞穴、脚底高度、树冠与局部碰撞的加载、释放。追加 `-- short` 跳过长距离移动测试。各测试不访问玩家存档。
5. 地形或道路更新后，用 `tools/world_chart.py` 同步更新舆图，复核站牌、码头和进近路线。

## 素材

半岛、河谷、天然洞室和石拱、桥梁、步道、木阶、植物、果串及近景叶片均由本项目脚本生成。树皮、部分树梢与草甸材质复用项目中已有的 Poly Haven CC0 素材，包括 Tree Small 02、Rock Face 03、Grass Ground、Rocky Trail 02、Low Tide Rocks、Worn Asphalt、Concrete Pavement 02、Weathered Brown Planks 等。原始来源见项目根目录 `CREDITS.txt`、`assets/shoreline/CREDITS.txt`、`assets/east29_fields/README.md` 和 `assets/east30_marches/README.md`。
