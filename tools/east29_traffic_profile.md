# 东岸车流、船与垂钓的独立复测

在 Godot 4.8 项目根目录执行。需要先有已导入的工程和烘好的资源。下列脚本使用独立 SceneTree、专用日志和测试角色，不打开主游戏，不写入玩家存档。

~~~powershell
godot --headless --path . --log-file "$env:TEMP\ember_driving.log" --script res://tools/east29_traffic_profile.gd -- --drive --resident
godot --headless --path . --log-file "$env:TEMP\ember_marine.log" --script res://tools/east29_traffic_marine_profile.gd
~~~

## 怎么看结果

随地图运行的步长为 1/60 秒。开车样本记录 traffic.step，行船样本记录 boat.step 与 fish.step。setup 是进入采样区的第一次调用，单列。交通脚本逐帧报告的单位为微秒，水面脚本为毫秒。带 --detail 的交通测量另行显式载入车组资源，分开统计模拟、车辆姿态与显示逻辑。--detail 会改变缓存与线程调度，宜和普通高速过境分开测。

--resident 模拟正式游戏中郊县和地图已共用的班车资产。--spikes 会输出各段前 12 个超过 1.3 毫秒的调用。

本地开发机的 3.0 道路样本和前一轮水面样本如下，资源经过操作系统缓存。观测量为脚本 CPU 毫秒，其他游戏正在运行，统计量会波动。

| 场景 | 样本帧数 | 中位 | 第 95 百分位 | 峰值 |
| --- | ---: | ---: | ---: | ---: |
| 西入口 64 m/s 向东 | 861 | 0.419 | 0.882 | 1.920 |
| 主干道 32 m/s 向东 | 1240 | 0.531 | 0.915 | 2.181 |
| 跨桥 24 m/s 向东 | 901 | 0.301 | 0.715 | 1.450 |
| 芦湾渡 55 m/s 向南 | 1101 | 0.029 | 0.059 | 0.426 |
| 芦湾渡自动领航 | 1903 | 0.132 | 0.263 | 0.880 |
| 海峡口收网 | 548 | 0.134 | 0.237 | 0.454 |

采样只计测试桩调用中的主线程耗时，不能外推整机帧率。物理射线、现场行人、浏览地图、主场景加载、场景树渲染、GPU 着色与显存占用须用完整游戏单独复核。

## 性能相关实现

- 进入城区外缘 429 米范围后，在后台读取街区路网与过街灯。每帧分配一条线路，15 条道路共 364 辆车。进入 257 米范围时启用车流。传送落点直接位于城区内时同步建立剩余部分，确保按 E 上车时立即响应。
- 车身、玻璃、地面接触、路口灯、灯光反射和车载屏幕从 road_materials.tres 取得材质，着色器参数表在载入脚本时初始化。各处使用独立材质参数，避免一辆船的雨量影响另一片车窗。附近有玩家轿车时再异步请求导航资源。
- 公交、出租和行人统一以路口信号为准。城市车流约每 0.13 秒读取一次附近居民位置，玩家开车时另读人行道与村镇行人。过街信号在入场窗结束后闪烁，留出走完 21.2 米斑马线的时间。车辆反光按天气开关，使用一个实例组，最多 28 辆。
- 东岸近场车流以 236 米为逻辑更新边界，车身渲染范围 208 米。远车使用精简网格，近车保留驾驶舱、车轮、灯光和乘员。车轮运动、近地阴影和门等仍由独立部件控制。
- 驶近城区时提前请求车辆资源。高速飞抵海岸的预取距离为 1084 米，到 652 米以内再装配渔排与近岸船只。之前未载入且瞬移到近处时会同步取得必要资产。
- 日常导航使用随路网烘焙的到站距离与转向索引。海上常用航线预先测深，途中仍会检查障碍和浅水。收网的网衣、鱼群水圈和浮球各自复用静态网格，网衣只上传 11 个浮球控制点。
- 查看更多水面操作与测试请读 [出海手册](east29_traffic_water.md)。

## 行程、路网与避让

~~~powershell
godot --headless --path . --log-file "$env:TEMP\ember_routing.log" --script res://tools/east29_traffic_route_test.gd
godot --headless --path . --log-file "$env:TEMP\ember_boarding.log" --script res://tools/east29_traffic_runtime_test.gd
godot --headless --path . --log-file "$env:TEMP\ember_passage.log" --script res://tools/east29_traffic_passage_test.gd
godot --headless --path . --log-file "$env:TEMP\ember_cab.log" --script res://tools/east29_traffic_cab_test.gd -- --long --detail
godot --headless --path . --log-file "$env:TEMP\ember_cab_other_phase.log" --script res://tools/east29_traffic_cab_test.gd -- --long --detail --offset
godot --headless --path . --log-file "$env:TEMP\ember_jobs.log" --script res://tools/east29_traffic_jobs_test.gd
godot --headless --path . --log-file "$env:TEMP\ember_city.log" --script res://tools/east29_traffic_test.gd -- --long
godot --headless --path . --log-file "$env:TEMP\ember_country.log" --script res://tools/east29_traffic_country_test.gd -- --long
godot --headless --path . --log-file "$env:TEMP\ember_safety.log" --script res://tools/east29_traffic_safety.gd -- --long
~~~

## 过街、上下车和读档

以下项目只用临时角色。过街回放按 east29_life.gd 的行走速度、信号相位、位置与入场条件构造测试角色。--late 改变行人的起步时间、方向、行程顺序和单帧时长。

~~~powershell
godot --headless --path . --log-file "$env:TEMP\ember_turn.log" --script res://tools/east29_traffic_lanes.gd
godot --headless --path . --log-file "$env:TEMP\ember_walk.log" --script res://tools/east29_traffic_crosswalk_test.gd -- --long
godot --headless --path . --log-file "$env:TEMP\ember_late.log" --script res://tools/east29_traffic_crosswalk_test.gd -- --long --late
godot --headless --path . --log-file "$env:TEMP\ember_yield.log" --script res://tools/east29_traffic_yield_test.gd
godot --headless --path . --log-file "$env:TEMP\ember_stops.log" --script res://tools/east29_traffic_boarding_test.gd
godot --headless --path . --log-file "$env:TEMP\ember_guide.log" --script res://tools/east29_traffic_guide_test.gd
godot --headless --path . --log-file "$env:TEMP\ember_tour.log" --script res://tools/east29_traffic_touring_test.gd
~~~

- 四个环线转向口，以 0.219 米间隔比较任意相位的公交、巡逻车与对向轿车，最小余隙 0.298 米。城西出口右转出租车与内侧巡逻车之间最小余隙 0.623 米。
- 两轮 13 路口回放共记录 73 次完整过街，13,803 帧红灯停车观察。两轮均无车体接触、行人接触、红灯越线或斑马线停车。
- 玩家开车的 36 种路况覆盖晴雨、两个步行方向、三种速度和三种帧长，测得最小车体余隙 0.90 米。另查村镇倒车、上下层车辆识别、人行道侧优先下车、车门被挡或岸边有深水时换侧。
- 16 次进站回放含全部市内站、4 条城际线路、快捷登车、等候取消、站牌、关门、拥挤站台和误停靠站区。引导测试核对 13 条班车、26 个换乘方向、机场接驳、车门开合时下车、右键标点、中途读档、停车步行及再次上车。9 处路口共检查 36 个过街信号杆的碰撞，远处关闭碰撞。旧 1 路按原站间里程比例恢复，108 路保留新增机场站前的预约目的地。引导和出租车的复测在内存中使用 Godot 的 Variant 二进制序列化后再还原，未读取玩家存档。
- 公路回放用 609 辆车累计模拟 5,943 秒。出租车以两组起始灯相位、目的地和物理步长运行 18 趟，均正常抵达。路线测试检查 2,256 对起终点，含 504 对需跨海换乘的组合。实地坡度、桥面与客运检查见 [双关公路](east30_viaduct.md)。民航、通勤船另见 [航邮](east30_air.md) 与 [潮汐 07](east30_shuttle.md)。

## 重新生成资产

调整 east29_sites.gd 到达坐标或 roads.trail 后，需重建 itinerary.res，再复跑导航、城乡班车和避让测试。如果道路变化还影响城际停靠坐标，必须复核并更新 corridors.res。

~~~powershell
godot --headless --path . --log-file "$env:TEMP\ember_network.log" --script res://tools/east29_traffic_network.gd
godot --headless --path . --log-file "$env:TEMP\ember_coach.log" --script res://tools/east29_traffic_corridors.gd -- --detail
~~~

班车线路编号随 corridors.res 中的元数据读取。城镇索引来自 east29_sites.gd。出租测试依次检查可招车位置、受阻退回、目的地组合、选座与搭车中途读档。--long 增加九个目的地的实际运行。--detail 展示里程、所需时间和最小间距。--offset 改用另一组相位、目的地和帧长。在调整车辆、乘客或站台模型的工具后按需重烘。日常测试无需重复烘焙。

~~~powershell
godot --headless --path . --log-file "$env:TEMP\ember_cars.log" --script res://tools/east29_traffic_bake.gd -- sedan bus station rider trike van crew halt walk
godot --headless --path . --log-file "$env:TEMP\ember_streets.log" --script res://tools/east29_traffic_blocks.gd
~~~
