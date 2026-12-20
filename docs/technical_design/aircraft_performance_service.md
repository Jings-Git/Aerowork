# Aircraft Performance Service MVP

AW-R 模型 1.0 用于虚构游戏设计比较。系数和参考工况均未针对真实飞机校准。服务计算给定工况下的**需求**，不保证可飞、满足载荷限制或能够持续供油。

## 调参快速指南

在 Godot FileSystem 中复制要试验的资源，在 Inspector 编辑副本，保存后显式传入服务。保留正式基线以便复现测试。不要直接编辑运行时 load 返回的共享对象。模型 ID 和版本是人工维护的标签，不参与公式选择。Inspector 的滑动范围用于方便编辑，实际计算还会校验有限性和数学约束。

| 要改的内容 | 资源路径 | 参数、有效范围和控制变量下的作用 |
|---|---|---|
| 固定设备及结构 | `data/aircraft/performance/aw_r_performance_model.tres` | Mass Model 分组中 fixed_mass_kg ≥ 0，直接加到空重。fuselage_mass_factor_kg_m2 和 wing_mass_factor_kg_m > 0，控制尺寸增加时的质量代价 |
| 气动 | 同一模型的 Aerodynamic Model 分组 | equivalent_skin_friction_coefficient > 0，按比例增加寄生阻力。0 < span_efficiency_factor ≤ 1，提高后诱导阻力降低 |
| 巡航条件 | `data/aircraft/performance/conditions/aw_r_reference_cruise.tres` | air_density_kg_m3 和 true_airspeed_m_s > 0。payload_mass_kg 和 fuel_mass_kg ≥ 0，分别独立增加重力 |
| 机翼 | `data/components/wings/aw_r_standard_wing.tres` | Planform 分组的四个弦长均 > 0 m。按从中心线到翼尖顺序设置。各弦长增加会增大相邻翼段面积 |
| 发动机 | `data/components/engines/awe_65.tres`、`awe_72.tres` | Cruise 分组的 cruise_tsfc_kg_per_n_s > 0。每小时单位值除以 3600 再输入。固定推力时油耗正比于 TSFC。单台质量 kg 和额定推力 kN 均 > 0 |
| 机身和客舱 | `data/components/fuselages/aw_r90_fuselage.tres` | 使用已有机身配置。只伸缩中央段。更长的机身带来额外浸润面积、质量和可能新增的座位 |

示例在内存中只改变一个效率系数。使用磁盘副本时可以直接加载副本替代 duplicate。

```gdscript
var variant := load("res://data/aircraft/variants/aw_r90.tres") as AircraftVariantDefinition
var design := variant.create_configuration()
var point := load("res://data/aircraft/performance/conditions/aw_r_reference_cruise.tres") as AircraftFlightCondition
var model := load("res://data/aircraft/performance/aw_r_performance_model.tres") as AircraftPerformanceModelConfig
var baseline := AircraftPerformanceService.calculate(design, point, model)
var trial := model.duplicate(true) as AircraftPerformanceModelConfig
trial.span_efficiency_factor = 0.85
var changed := AircraftPerformanceService.calculate(design, point, trial)
for run in [baseline, changed]:
	print(run.get_metric(&"induced_drag_n"), run.get_metric(&"cruise_fuel_flow_kg_h"))
	print(run.errors, run.warnings)
```

更改正式参数后，固定基准断言可能失败。先用独立计算验证变动，再有意更新基准、版本和文档。不要为通过测试直接照抄程序输出。

## 接口和隔离

- `calculate_design(configuration, model, capture_steps = false)` 给无工况调用方提供几何、空重和目录数据。巡航键以 `performance.no_flight_condition` 标记。
- `calculate(configuration, condition, model, capture_steps = false)` 使用同一设计路径，随后计算载重、气动、发动机需求和燃油。没有自动加载的默认工况。缺失必需资源返回错误。
- 每次新建 AircraftPerformanceResult。metrics 是带单位键的 Dictionary[StringName, float]。intermediate_values 含尺寸、分项面积、质量、发动机数、参考力、分项阻力、SI 油耗等。has_metric 检查存在性，get_metric 缺失时返回 null。unavailable_metrics 给出原因，invalid_dependency 时查 errors 中的具体输入错误。warnings 表示仍有结果但模型存在限制。is_valid 表示没有计算错误，不等于适航。
- 缺失或非正翼弦使翼面积及下游巡航计算不可用，旧设计仍能计算原有三项。缺少 TSFC 保留所需推力。无效座椅布局产生警告，零座或未知座位不生成每座指标。非有限数值不进入结果。计算不改写旧档。
- 仅 design_estimates.gd 将 empty_mass_kg、total_thrust_kn、fuel_flow_kg_h 同步至可编辑草稿 predicted。缺值移除对应旧键并显示破折号。不写 measured、declared、declared_estimated_metrics，不生成差异或历史快照。
- 服务不读取场景、语言、存档或随机状态。组件参数随设计副本保存。替换目录资源后，旧档内嵌的组件不会自动更新。

## 模型与步骤依赖

以下步骤 ID 与实际 publish 调用一致。输出键后缀 m、m2、kg、n、pa、kn、kg_h、kg_km、kg_seat_km 分别表示米、平方米、千克、牛、帕、千牛、千克每小时、千克每公里、千克每可用座公里。比值和系数无量纲，座位和发动机数量为计数。

### Geometry Model

- `geometry.dimensions` 读取现有 L、d、b，分别限 29–36、3.0–3.6、22–30 m。机头、中央和机尾长度均为正。半径 r=d/2，迎风面积 πr²。用圆柱加两个圆锥侧面估算机身浸润面积 Sf=πr[2Lc+√(Ln²+r²)+√(Lt²+r²)]。不含连接面，忽略真实头尾曲率。增加直径会按平方增加迎风面积。迎风面积不再另计阻力。
- `geometry.planform` 依赖 dimensions。半翼三段投影长度 l0、l1、l2，翼根至少覆盖 r，延伸段非负，翼尖为正。工程弦长 c0…c3 采用基准预览比例折算的 6.08、4.24、1.6、0.768 m，独立于机身。双翼梯形面积 S=Σ li(ci+cᵢ₊₁)，包含中心线。线性插值 c(r)=c0+(c1−c0)r/l0。外露面积 Se=S−r[c0+c(r)]，薄翼近似 Sw=2Se，展弦比 AR=b²/S。忽略厚度、翼身交界曲面和上反角。预览仍按机身半径绘制翼弦，改变直径后可能与工程形状有差异。
- `geometry.seats` 依赖 dimensions。可用长度为中央段减前后留白，留白及可用长度非负，排距 > 0。完整排数取可用长度除排距的下整，允许浮点舍入误差，再乘每排座位数。固定布局容量不推算乘客质量或客座率。

### Engine Performance Model 与 Aircraft Mass Model

- `engine.installation` 读取兼容接口、固定双发安装点和正额定值。总额定推力为 N 台 × 单台 kN，换算牛乘 1000。`engine.reference_flow` 用 N × 单台目录参考 kg/h，仅用于旧设计摘要。目录流量不推导 TSFC。
- `mass.empty` 依赖 dimensions 和 installation。沿用原设计器的虚构预算。结构估算 ms=kfLd+kwb，空重 me=mfixed+ms+N meng。默认 78 kg/m²、185 kg/m、6500 kg 均来自旧公式，固定项包含未拆分设备，不含发动机和已建模结构。未模拟材料、弯矩及弦长对质量的影响。缺机组等明细，不报告严格 OEW。
- `mass.loaded` 依赖 empty。m=me+mpayload+mfuel，W=mg₀，标准重力 g₀=9.80665 m/s²。当前燃油只影响质量，零燃油工况仍可估算所需流量。无油箱容量、MTOW 或续航判断。

### Aerodynamic Model

限定静风、清洁构型、稳定直线平飞、未失速且无明显波阻的亚声速条件。密度与真空速由调用方给出，无马赫数或失速包线校验。

- `aero.dynamic_pressure` 计算 q=ρV²/2。速度加倍时动压为四倍。
- `aero.lift` 依赖 dynamic_pressure、planform 和 loaded。平飞升力等于 W，要求 CL=W/(qS)。
- `aero.drag` 使用 lift、dimensions 和 planform 的同一参考面积。机身与机翼寄生阻力分别为 q Cfe Sf 和 q Cfe Sw。合计 D0，CD0=D0/(qS)。等效摩擦法使用 [HAW Hamburg Aircraft Design 第 13 章表 13.2](https://www.fzt.haw-hamburg.de/pers/Scholz/HOOU/AircraftDesign_13_Drag.pdf#page=7) 的 0.0030 作为运输机量级参考。统一分配给两个部件为未校准近似。警告 incomplete_parasite_drag 表示省略尾翼、短舱、吊架、干扰和波阻，可能低估阻力。
- 有限翼近似 CDi=CL²/(πeAR)，Di=qS CDi。e=0.80 是游戏假设。模型合计 D=D0+Di，CD=D/(qS)，升阻比 W/D。固定重力与翼展时，诱导阻力正比于 1/q，寄生阻力正比于 q。改变翼展还会改变质量与面积，综合油耗无固定单调性。参见 [NASA 展弦比与诱导阻力](https://www1.grc.nasa.gov/beginners-guide-to-aeronautics/induced-drag-coefficient/)。

### 推力需求与 Fuel Consumption Model

- `engine.required_thrust` 依赖 drag 和 installation。[稳态力平衡](https://www1.grc.nasa.gov/beginners-guide-to-aeronautics/airplane-cruise-balanced-forces/) 给出总需求 T=D，单台 T/N。cruise_feasibility_unknown 表示缺少推力图。需求超过目录额定值另报 demand_exceeds_catalogue_rating，保留理论需求，不将额定值当作巡航可用推力。
- `engine.fuel_rate` 依赖 required_thrust。燃油质量流率 f=T × TSFC，kg/s，使用总推力一次。两种发动机初值均取 0.051 kg/(N·h) ÷ 3600，按 [NASA TSFC 教学示例](https://www.grc.nasa.gov/www/k-12/VirtualAero/BottleRocket/airplane/sfc.html) 的量级选取。恒定 TSFC 是未校准游戏假设，忽略高度、速度和油门效应。
- `fuel.cruise` 依赖 fuel_rate 与 dynamic_pressure。巡航小时流量 F=3600f，静风每公里耗油 F/(3.6V)。`fuel.per_seat` 依赖 cruise 和 seats，再除以可用座位数。没有滑行、爬升、下降、备份油或任务积分，不输出 Block Fuel、航程、可用巡航推力、裕度和失速速度。

## 验证和后续追踪

传入最后一个参数 true 时，steps 才记录成功发布的步骤 ID、依赖和实际数值快照。错误和警告保留在结果层。以上各节给出步骤名称、参数来源、单位和公式。未来可在同一边界补充输入快照与步骤级诊断，禁止由展示层重算。当前无追踪框架或开发者 UI。

AW-R90 搭配双 AWE-65，在 0.4 kg/m³、200 m/s、载荷 8000 kg、余油 4000 kg 的虚构测试点，预期面积 85.712 m²、空重 21312.2 kg、总质量 33312.2 kg、动压 8000 Pa、寄生阻力 9436.3804 N、诱导阻力 8492.5501 N、流量 914.37545 kg/h。独立交叉检查可使用 Di=W²/(πeqb²)。设计器仍显示目录流量 1400 kg/h。

在项目根目录运行 Godot 4.8。Windows 图形版可执行文件通过管道等待退出。所有测试按脚本分别返回退出码，另检查输出中的脚本异常。

```powershell
$godot = "$env:USERPROFILE\Desktop\Godot_v4.8-stable_win64.exe"
& $godot --headless --path . --editor --import | Out-Host
& $godot --headless --path . --check-only --script res://scripts/aircraft/performance/aircraft_performance_service.gd | Out-Host
& $godot --headless --path . --quit | Out-Host
Get-ChildItem tests/unit,tests/integration -Filter 'test*.gd' | ForEach-Object {
    $script = "res://tests/" + $_.Directory.Name + "/" + $_.Name
    & $godot --headless --path . --script $script | Out-Host
    Write-Output "$script exit $LASTEXITCODE"
}
```
