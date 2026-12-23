# Aircraft Performance Service MVP

AW-R 模型 2.1 用于虚构游戏设计比较。系数和参考工况均未针对真实飞机校准。服务计算给定工况下的**需求**，不保证可飞、满足载荷限制或能够持续供油。

## 调参快速指南

在 Godot FileSystem 中复制要试验的资源，在 Inspector 编辑副本，保存后显式传入服务。保留正式基线以便复现测试。不要直接编辑运行时 load 返回的共享对象。模型 ID 和版本是人工维护的标签，不参与公式选择。Inspector 的滑动范围用于方便编辑，实际计算还会校验有限性和数学约束。

| 要改的内容 | 资源路径 | 参数、有效范围和控制变量下的作用 |
|---|---|---|
| 固定设备及结构 | `data/aircraft/performance/aw_r_performance_model.tres` | Mass Model 分组中 fixed_mass_kg ≥ 0，直接加到空重。fuselage_mass_factor_kg_m2 和 wing_mass_factor_kg_m > 0，控制尺寸增加时的质量代价 |
| 气动 | 同一模型的 Aerodynamic Model 分组 | equivalent_skin_friction_coefficient > 0，按比例增加寄生阻力。0 < span_efficiency_factor ≤ 1，提高后诱导阻力降低 |
| 材料 | `data/components/materials/*.tres` 的 Performance | structural_mass_factor 为有限正数。铝合金 1.0，碳纤维 0.8 |
| 组件技术 | `data/components/technologies/*.tres` 的 Performance | structural_mass_factor 和 parasite_drag_factor 为有限正数，当前均为 1。机翼另用 wave_drag_onset_mach，范围 (0, 1]，标准 0.75，超临界 0.80 |
| 波阻增长 | 性能模型的 Aerodynamic Model | wave_drag_factor 为有限正数，默认 20。指数固定为 4 |
| 巡航条件 | `data/aircraft/performance/conditions/aw_r_reference_cruise.tres` | cruise_altitude_ft 默认为 35000 ft（换算后限 0–20000 m），cruise_mach > 0，默认 0.85。payload_mass_kg 和 fuel_mass_kg ≥ 0，分别独立增加重力 |
| 机翼 | `data/components/wings/aw_r_standard_wing.tres` | Planform 分组的四个弦长均 > 0 m。按从机身外壁到翼尖顺序设置。各弦长增加会增大相邻翼段面积 |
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
- `calculate(configuration, condition, model, capture_steps = false)` 使用同一设计路径，随后计算载重、标准大气、速度、气动、发动机需求和燃油。没有自动加载的默认工况。缺失必需资源返回错误。
- 每次新建 AircraftPerformanceResult。metrics 是带单位键的 Dictionary[StringName, float]。intermediate_values 含尺寸、分项面积、质量、发动机数、参考力、分项阻力、SI 油耗等。has_metric 检查存在性，get_metric 缺失时返回 null。unavailable_metrics 给出原因，invalid_dependency 时查 errors 中的具体输入错误。warnings 表示仍有结果但模型存在限制。is_valid 表示没有计算错误，不等于适航。
- 缺失或非正翼弦使翼面积及下游巡航计算不可用，旧设计仍能计算原有三项。缺少 TSFC 保留所需推力。无效座椅布局产生警告，零座或未知座位不生成每座指标。非有限数值不进入结果。计算不改写旧档。
- 仅 design_estimates.gd 将 empty_mass_kg、total_thrust_kn、fuel_flow_kg_h 和 cruise_fuel_flow_kg_h 同步至可编辑草稿 predicted。摘要取 cruise_fuel_flow_kg_h，按 kg/h 取整。缺值移除对应旧键并显示破折号。不写 measured、declared、declared_estimated_metrics，不生成差异或历史快照。
- 服务不读取场景、语言、存档或随机状态。组件参数随设计副本保存。设计器在选择材料或技术后重新计算预测和制造估算，保留相机和预览节点。新配置通过 has_component_performance 标记已包含性能字段。载入无标记的旧档时，先补齐缺失选项，再按材料 ID 或技术 ID 与组件族补齐已知预设的性能参数。未知选择沿用资源默认值，保留旧成本和工时。迁移仅在读入副本上执行，显式保存后生效。此后即使目录改变也保留已存参数。

## 模型与步骤依赖

以下步骤 ID 与实际 publish 调用一致。输出键后缀 m、m2、kg、n、pa、kn、kg_h、kg_km、kg_seat_km 分别表示米、平方米、千克、牛、帕、千牛、千克每小时、千克每公里、千克每可用座公里。比值和系数无量纲，座位和发动机数量为计数。

### Geometry Model

- `geometry.dimensions` 读取机身长度 L（29–36 m）与直径 d（3.0–3.6 m）。外露展长 be=2Σli（18.8–26.8 m），总翼展 b=be+d。输出 exposed_wing_span_m 和 wing_span_m。旧草稿的合法边界例外见 [数据基础文档](aircraft_data_foundation.md)。机头、中央和机尾长度均为正。半径 r=d/2，迎风面积 πr²。用圆柱加两个圆锥侧面估算机身浸润面积 Sf=πr[2Lc+√(Ln²+r²)+√(Lt²+r²)]。不含连接面，忽略真实头尾曲率。增加直径会按平方增加迎风面积。迎风面积不再另计阻力。
- `geometry.planform` 依赖 dimensions。半翼三段外露投影长度 l0、l1、l2，翼根及翼尖为正，延伸段非负。与预览共用四个弦长 c0…c3（默认 5.344、4.24、1.6、0.768 m）。两侧外露梯形面积 Se=Σ li(ci+cᵢ₊₁)，薄翼上下浸润面积 Sw=2Se。忽略曲面、厚度和上反角。
- 方案 2A 将翼根前后缘直线外推到中心线。中心弦 cc=c0+(c0−c1)r/l0，理论延伸面积 Sv=r(c0+cc)，气动参考面积 S=Se+Sv，展弦比 AR=b²/S。Sv 只用于气动参考，不生成网格，也不进入质量或浸润面积。直径增大时 b 和 S 改变，Se、Sw 和外露翼重保持不变。当前公式以总翼展近似有效展长，未模拟翼身升力分布。
- `geometry.seats` 依赖 dimensions。可用长度为中央段减前后留白，留白及可用长度非负，排距 > 0。完整排数取可用长度除排距的下整，允许浮点舍入误差，再乘每排座位数。固定布局容量不推算乘客质量或客座率。

### Engine Performance Model 与 Aircraft Mass Model

- `engine.installation` 依赖 dimensions，根据直径与翼根固定偏移计算两个安装点。检查安装接口、偏移位于翼根、短舱半径为正且小于偏移量，输出 right_engine_x_m 与 nacelle_clearance_m。总额定推力为 N 台 × 单台 kN，换算牛乘 1000。`engine.reference_flow` 用 N × 单台目录参考 kg/h，保留目录参考值。目录流量不推导 TSFC。
- `mass.empty` 依赖 dimensions 和 installation。沿用原设计器的虚构预算。结构估算 ms=(kfLd)·Mf·Tf+(kw·be)·Mw·Tw，空重 me=mfixed+ms+N meng。机身系数 78 kg/m²、固定项 6500 kg 保持不变，机翼系数从 185 kg/m（按总翼展）换算为 4625/21.8 ≈ 212.1559633 kg/m（按外露展长），保持基准翼重 4625 kg，固定项包含未拆分设备，不含发动机和已建模结构。Mf、Mw 为机身和机翼各自的材料系数，Tf、Tw 为各自的技术系数。系数只作用于对应的结构项。未模拟弯矩及弦长对质量的影响。缺机组等明细，不报告严格 OEW。
- 碳纤维系数 0.8 是游戏平衡值，参考[运输机机身研究](https://ntrs.nasa.gov/citations/19870019186)的民用机身 16.4% 减重估算和[翼盒研究](https://ntrs.nasa.gov/api/citations/19890005816/downloads/19890005816.pdf#page=4)约 20% 的设计目标。统一系数简化了两个组件的差异，无密度换算。材料缺失、技术族不匹配或无效结构系数使空重和依赖值不可用，仍允许保存草稿。
- `mass.loaded` 依赖 empty。m=me+mpayload+mfuel，W=mg₀，标准重力 g₀=9.80665 m/s²。当前燃油只影响质量，零燃油工况仍可估算所需流量。无油箱容量、MTOW 或续航判断。

### Atmosphere Model 与 Flight Speed Model

- `atmosphere.isa` 将巡航高度从英尺换算为位势米 h=ft×0.3048，逆转换除以 0.3048。采用干燥标准大气，R=287.05287 J/(kg·K)，递减率 λ=0.0065 K/m，H=min(h,11000)。温度 T=288.15−λH（K），气压 p=101325(T/288.15)^(g₀/(Rλ))（Pa）。超过 11 km 后温度恒定为 216.65 K，气压在 11 km 结果上乘 exp[−g₀(h−11000)/(RT)]，确保层界连续。参考 [标准大气表](https://www.pdas.com/bigtables.html)，比较时注意区分位势高度与几何高度。
- `atmosphere.density` 使用理想气体关系 ρ=p/(RT)，单位 kg/m³。高度增大使密度降低，在固定速度下寄生阻力下降、诱导阻力上升。不加入温度偏差。
- `speed.true_airspeed` 独立使用固定参考速度 340 m/s。V=340×cruise_mach，km/h=3.6V，kt=3600V/1852。mach_number 是该游戏倍率。高度不会改变给定倍率的真空速。警告 speed.fixed_reference_no_compressibility 提醒调用方，尤其是默认高速工况，未模拟当地音速及完整压缩性效应，不能由此推断真实马赫数或可飞性。
- 独立测试可在工况副本上设置 `use_explicit_inputs = true`，同时传入有限正数 air_density_kg_m3 和 true_airspeed_m_s。此时跳过 ISA 及给定 Mach，反算参考倍率 V/340，高度、温度和压力标记为不可用。此模式仅存在于运行时。Inspector 修改参考工况后保存，重新运行设计器即可看到新预测。

### Aerodynamic Model

限定静风、清洁构型、稳定直线平飞、未失速的亚声速巡航条件。波阻公式仅用于比较游戏中的高速巡航设计，不适用于超声速飞行。无失速包线校验。

- `aero.dynamic_pressure` 依赖 atmosphere.density 和 speed.true_airspeed，计算 q=ρV²/2。速度加倍时动压为四倍。
- `aero.lift` 依赖 dynamic_pressure、planform 和 loaded。平飞升力等于 W，要求 CL=W/(qS)。
- `aero.wave_drag` 从 speed.true_airspeed 读取游戏倍率 M（显式输入时为 V/340），使用 aero.lift 中的参考力 qS（N）。机翼技术给出起始倍率 M₀。excess_mach=max(0,M−M₀)，wave_drag_coefficient=wave_drag_factor × excess_mach⁴，wave_drag_n=qS × wave_drag_coefficient。增长形状参考 [Mason 第 7 章的 Lock 公式](https://archive.aoe.vt.edu/mason/Mason_f/ConfigAeroTransonics.pdf#page=18)。用单个游戏阈值近似全翼，不根据厚度、升力系数和后掠角推算实际临界马赫数。无效阈值或增长系数使波阻、总阻力和油耗不可用。
- `aero.drag` 依赖 lift、dimensions、planform 和 wave_drag。机身与机翼寄生阻力分别为 q Cfe Sf 和 q Cfe Sw 乘以各自技术的 parasite_drag_factor。合计 D0，CD0=D0/(qS)。等效摩擦法使用 [HAW Hamburg Aircraft Design 第 13 章表 13.2](https://www.fzt.haw-hamburg.de/pers/Scholz/HOOU/AircraftDesign_13_Drag.pdf#page=7) 的 0.0030 作为运输机量级参考。统一分配给两个部件为未校准近似。警告 incomplete_parasite_drag 表示省略尾翼、短舱、吊架和干扰，可能低估阻力。
- 有限翼近似 CDi=CL²/(πeAR)，Di=qS CDi。e=0.80 是游戏假设。模型合计 D=D0+Di+wave_drag_n，CD=D/(qS)，升阻比 W/D。固定重力与翼展时，诱导阻力正比于 1/q，寄生阻力正比于 q。改变翼展还会改变质量与面积，综合油耗无固定单调性。参见 [NASA 展弦比与诱导阻力](https://www1.grc.nasa.gov/beginners-guide-to-aeronautics/induced-drag-coefficient/)。

### 推力需求与 Fuel Consumption Model

- `engine.required_thrust` 依赖 drag 和 installation。[稳态力平衡](https://www1.grc.nasa.gov/beginners-guide-to-aeronautics/airplane-cruise-balanced-forces/) 给出总需求 T=D，单台 T/N。cruise_feasibility_unknown 表示缺少推力图。需求超过目录额定值另报 demand_exceeds_catalogue_rating，保留理论需求，不将额定值当作巡航可用推力。
- `engine.fuel_rate` 依赖 required_thrust。燃油质量流率 f=T × TSFC，kg/s，使用总推力一次。两种发动机初值均取 0.051 kg/(N·h) ÷ 3600，按 [NASA TSFC 教学示例](https://www.grc.nasa.gov/www/k-12/VirtualAero/BottleRocket/airplane/sfc.html) 的量级选取。恒定 TSFC 是未校准游戏假设，忽略高度、速度和油门效应。
- `fuel.cruise` 依赖 fuel_rate 与 speed.true_airspeed。巡航小时流量 F=3600f，静风每公里耗油 F/(3.6V)。`fuel.per_seat` 依赖 cruise 和 seats，再除以可用座位数。没有滑行、爬升、下降、备份油或任务积分，不输出 Block Fuel、航程、可用巡航推力、裕度和失速速度。

## 验证和后续追踪

传入最后一个参数 true 时，steps 才记录成功发布的步骤 ID、依赖和实际数值快照。mass.empty、aero.wave_drag、aero.drag 还记录名称、类别、输入、来源 ID、公式、输出单位、警告及校验状态。validated 表示通过本步数值检查。修正前的质量与寄生阻力以 base_ 开头，和实际使用的系数、修正值一起保存在 intermediate_values 中。错误和警告仍在结果层可用。

AW-R90 搭配双 AWE-65、载荷 8000 kg、余油 4000 kg 时，参考面积 85.712 m²，外露面积 67.4336 m²，空重 21312.2 kg，总质量 33312.2 kg。独立验证可用 Di=W²/(πeqb²)。

| 工况 | 密度 kg/m³ | 真空速 m/s | 动压 Pa | 寄生阻力 N | 诱导阻力 N | 波阻 N | 流量 kg/h |
|---|---:|---:|---:|---:|---:|---:|---:|
| 默认 35000 ft、Mach 0.85 | 0.37959682 | 289 | 15852.153 | 18698.368 | 4285.878 | 2717.439 | 1310.78599 |
| 仅切换超临界机翼 | 0.37959682 | 289 | 15852.153 | 18698.368 | 4285.878 | 169.840 | 1180.85841 |
| 旧版显式输入回归 | 0.4 | 200 | 8000 | 9436.380 | 8492.550 | 0 | 914.37545 |

默认工况下只改直径，3.0、3.2、3.6 m 分别对应 24.8、25.0、25.4 m 翼展，设计器取整显示 1266、1311、1401 kg/h。目录参考值保持 1400 kg/h。默认尺寸仅更换两处碳纤维后，预测空重从 21312.2 kg 降至 18789.76 kg。验证时分别扫描两个阈值及其上下 0.01，检查阈值处波阻为零、超出 0.01 时系数为 2×10⁻⁷。改变材料时仅诱导阻力随重量变化，切换两款机翼技术时仅波阻变化。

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
