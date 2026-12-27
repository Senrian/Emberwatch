# 双关公路

## 沿途走法

从雾岭天文台往北到天文台北站，坐 108 路向松林门关出发。先过山谷，经过雪廊，到高原湖区后沿白帆湖北岸和牧场行驶，过杉谷口岸下山，最后在北岸杉谷南站下车。也可从杉谷南站反向乘坐。需要换车时看站牌两面标注的下一站和附近接驳。

| 支线 | 换乘点 | 目的地 |
| --- | --- | --- |
| 109 木桥线 | 木桥东口或木桥西口 | 河畔木桥 |
| 110 葡园线 | 葡园路口 | 海崖葡园 |
| 111 钟楼线 | 钟楼路口 | 峡谷钟楼 |

1 路及 101 至 113 路的乘车方法见 [东岸搭车手册](east29_traffic_roads.md)。从白帆水上机场下车可沿栈桥走向水面，换乘水上飞机，详见 [航邮](east30_air.md)。

## 高程与车辆接触面

| 高架 | 起点 X / Z | 终点 X / Z | 全长 | 最大纵坡 |
| --- | --- | --- | ---: | ---: |
| 雾岭段 fog | 11642 / −262.62 | 11872 / −1088 | 877.7 米 | 7.72% |
| 杉谷段 cedar | 3328 / −910.90 | 4160 / −2320 | 1907.6 米 | 6.45% |

scripts/east30_viaduct.gd 读取预烘的桥面、横坡、护栏、桥墩与路侧设施。车轮接地高度和物理碰撞使用同一组测点。在桥面下方超过 2.85 米时，高度查询保留下层地面。雾岭段雪廊需要修改 74 个岩层采样，仅调整内存中的东岸高程，原始地形文件保留。构造高架对象应早于生成东岸地形纹理和碰撞网格。

## 复测

在项目根目录用 Godot 4.8 执行。第一项检测两条桥的连续性、桥下通行、护栏和坡度，附带 --drive 时用实际轿车和摩托移动逻辑，分别以每秒 6、23.3 和 37.5 米双向跑完全程。第二项按真实地形核对 108 至 113 路站牌、下客点、路网覆盖、桥面与车辆横坡。

~~~powershell
godot --headless --path . --log-file "$env:TEMP\ember_bridges.log" --script res://tools/east30_viaduct_test.gd -- --drive
godot --headless --path . --log-file "$env:TEMP\ember_crossings.log" --script res://tools/east30_viaduct_transport.gd
~~~

## 离线生成

修改线路走向或地形后再按以下顺序执行。首步需要 NumPy 和 SciPy，读取北岸、东岸和湖山实测网格。其余为 Godot 工具。桥面建模与测试不依赖游戏存档。

~~~powershell
python tools/east30_viaduct.py
godot --headless --path . --log-file "$env:TEMP\ember_survey.log" --script res://tools/east30_viaduct_survey.gd
godot --headless --path . --log-file "$env:TEMP\ember_slabs.log" --script res://tools/east30_viaduct_bake.gd
~~~

若公路中心线、接驳点或站表有变，随后按照 [交通测试说明](east29_traffic_profile.md) 重新生成导航、城际客运及站牌。在临时目录比对新线路时可设置环境变量 EMBER_VIADUCT_TEST 为已有目录，对导航、客运、站牌和验收脚本附加 --staged 参数，避免覆盖当前使用的资产。
