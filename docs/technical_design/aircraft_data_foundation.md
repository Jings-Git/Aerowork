# Aircraft Data Foundation

首版仅建立 AW-R 平台、AW-R90 默认组件组合及可编辑配置。所有尺寸、推力、质量、油耗和价格均为**虚构的原型游戏平衡值**，不代表真实飞机。当前 `docs/game_design` 只有占位文件；本模块依据根目录规划文档的设计基线及本次功能要求实现。

## 文件与职责

| 文件 | 内容 |
|---|---|
| `resources/components/fuselage_definition.gd` | 机身分段尺寸、舷窗/座椅间距及固定座椅布局 |
| `resources/components/wing_definition.gd` | 机翼分段半展长及固定双发动机安装变换 |
| `resources/components/engine_definition.gd` | 预设发动机参数、接口和可选模型引用 |
| `resources/aircraft/aircraft_platform_definition.gd` | 平台标识、固定尾翼/起落架标识及预留型号标识 |
| `resources/aircraft/aircraft_variant_definition.gd` | 默认组件组合及配置创建入口 |
| `resources/aircraft/aircraft_configuration.gd` | 可保存的独立可编辑配置 |
| `resources/aircraft/aircraft_performance_data.gd` | 三类独立性能记录及声明的 Estimated 标记 |
| `data/aircraft/platforms/aw_r.tres` | AW-R 平台实例 |
| `data/aircraft/variants/aw_r90.tres` | AW-R90 变体实例 |
| `data/components/fuselages/aw_r90_fuselage.tres` | 默认机身 |
| `data/components/wings/aw_r_standard_wing.tres` | 默认机翼 |
| `data/components/engines/awe_65.tres` | 虚构 AWE-65 发动机 |
| `tests/integration/test_aircraft_data_foundation.gd` | 独立 headless 集成检查 |

AW-R110、AW-R90LR 仅作为 `reserved_variant_ids` 存在，没有可加载的完整变体。尾翼与起落架的固定标识仅表达配置选择，尚无对应模型或完整部件系统。

## 创建与编辑

```gdscript
var variant := load("res://data/aircraft/variants/aw_r90.tres") as AircraftVariantDefinition
var configuration := variant.create_configuration()
configuration.fuselage.central_length_m += 1.0
# 用户设计保存在 user://，不要保存回 data/ 下的目录定义。
var error := ResourceSaver.save(configuration, "user://my_aw_r90.tres")
```

Godot 会缓存共享 Resource。应通过 `create_configuration()` 编辑配置；该方法复制平台与三个组件，并创建全新性能记录。直接修改 `load()` 返回的目录定义仍会修改内存中的共享对象，不能将它当作玩家设计。目录定义不是强制只读对象。

数据单位：长度/间距为 m，推力为 kN，质量为 kg，基础燃油消耗为每台发动机 kg/h，采购成本为游戏 credits。机身 `length_m = nose_length_m + central_length_m + tail_length_m`；机翼 `span_m = 2 × (root_half_span_m + extension_half_span_m + tip_half_span_m)`，其中翼根半展长从机身中心线起算。两项仅为结构尺寸求和，不是气动性能公式。客舱前后留白从中央段内扣除；窗户和座位生成留待后续模块。

统一坐标为 +X 向右、+Y 向上、-Z 向前，原点为固定机身参考点。`right_engine_mount_m` 相对该参考点，修改翼展不改变它。安装方法返回左、右两个变换，均为 `Basis.IDENTITY`，只改变 X 坐标符号。未来预览应对两侧实例化同一个 `configuration.engine.model_scene`，使用这些变换；不得使用负缩放。当前模型引用为空，不创建几何。

## 性能计算扩展

机翼新增从中心线到翼尖的四个工程弦长（m），发动机新增巡航 TSFC（kg/(N·s)）。AWE-65 和 AWE-72 的目录参考流量仍按每台 kg/h 保存。性能服务根据机身配置估算固定布局座位数量，不创建座位模型。

使用 [Aircraft Performance Service](aircraft_performance_service.md) 计算设计摘要或指定工况的巡航需求。新模型配置和工况是独立资源，服务不修改下列性能记录。设计器适配器仅同步三项原有预测。

## 性能记录边界

`predicted`、`measured`、`declared` 为三个独立的 `Dictionary[StringName, float]`，指标键包含单位。缺失键表示未知，不以 0 代替。仅完成测试的指标才能写入 `measured`；同时存在预测值和实测值时才有比较前提。本模块不计算差异或航程，也不自动用预测值填充实测值或声明值。`declared_estimated_metrics` 保存声明仍为估计值的指标键，后续声明编辑者需同步维护。

这些记录均为可编辑设计数据，不是交付批次历史快照；未来交付模块必须另行建立冻结快照，不能直接引用这里的可变数据。

## 可复现检查

在项目根目录运行（将 `godot` 替换为本机 Godot 4.8 可执行文件路径）：

```powershell
godot --headless --path . --editor --import
godot --headless --path . --script res://tests/integration/test_aircraft_data_foundation.gd
```

第一条用于完成导入与全局 Resource 类注册。第二条应输出全部 PASS 和 `Aircraft Data Foundation: 0 failure(s)` 并以 0 退出；失败时以 1 退出。检查覆盖全部 `.tres` 加载、AW-R90 创建、组件/嵌套数组/性能隔离、固定安装点、正缩放和配置存取。测试仅在 `user://` 创建带进程号的临时设计文件并清理，不改写原始定义。

编辑器手动验收：打开 AW-R90 `.tres` 检查平台及组件引用；运行上述脚本检查。按 F5 检查原主界面导航和推进一周按钮。数据模块无需修改主场景或 UI。
