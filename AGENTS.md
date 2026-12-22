# AeroWorks Codex Instructions

## Project
- Game: AeroWorks, a single-player aircraft manufacturing and business simulation.
- Engine: Godot 4.8.
- Language: GDScript.
- Target: desktop PC; 2D management UI + 3D aircraft/factory scenes.

## General rules
- Read the existing project before changing anything.
- Preserve existing working scenes, scripts, project settings, and user-created assets.
- Never rewrite or delete a complete file merely to make a small change.
- Do not move or rename existing files unless explicitly requested.
- Make the smallest coherent change that completes the requested task.
- Do not implement future systems unless the current task explicitly asks for them.
- Do not add plugins, external packages, assets, or network dependencies without approval.
- Do not invent real-world aircraft specifications. Mark prototype values as fictional game-balance values.
- Keep gameplay data separate from visual meshes and scenes.
- Use Resources/data definitions for aircraft and component specifications; use scripts for calculations and rules.
- Avoid oversized global singletons. Keep domain logic in the appropriate module.

## GDScript style
- Use tabs for indentation consistently with the existing project.
- Use static typing where it improves clarity.
- Use clear names in snake_case for scripts and variables.
- Use PascalCase for class names and custom Resource class names.
- Avoid giant scripts. Split UI, data, geometry, calculation, and validation responsibilities.
- Do not use negative scale to mirror left/right engine geometry. Use the same model orientation and place instances at symmetric positions.

## Aircraft design constraints
- First platform is AW-R, a fictional regional jet platform.
- Initial design is modular with limited parameterization.
- Fuselage length changes should preserve cockpit/nose and tail proportions; prefer adjusting a central fuselage section.
- Cabin windows and seat rows are generated from the fuselage configuration.
- Wing consists of root, extension, and wingtip sections.
- Engine positions are fixed relative to the fuselage for the first version; wing extension changes must not move the engines.
- Tail and landing gear can remain fixed modules in the first version.
- Engine selection uses predefined fictional engine models.

## Engineering and data integrity
- Predicted, measured, and declared performance values must be stored separately.
- Untested metrics must not show a measured-vs-predicted difference.
- Delivered batch specification sheets are immutable historical snapshots.
- New test results may inform future batches but must not rewrite a delivered batch's declaration.
- Keep performance formulas centralized and documented. Do not duplicate formula logic in UI scripts.
- Validation warnings must be explainable; do not silently block saving a design draft.

## Workflow for every task
1. Summarize the existing relevant files and the intended change.
2. State which files will be created or modified.
3. Implement only the requested scope.
4. Run available Godot parse/import/headless checks if the executable is available.
5. Report checks that passed, checks not run, and any remaining manual Godot-editor verification.
6. Do not claim that the game runs unless it was actually tested.

# Codex PreToolUse hook (Windows)
- Before each supported tool call, `.codex/hooks/pre_tool_use.py` reads `%USERPROFILE%\.codex\AGENTS.md` if present, then supplies those instructions followed by this required file as context.
- If this file is missing, restore it outside the blocked session. Keep both files readable as UTF-8.
- Review `.codex/hooks.json` and the script before trusting the hook. Update the absolute Windows paths if the checkout or Python runtime moves.

# Internationalization & Localization

AeroWorks shall use English as its primary development language, default application language, and fallback language.

- All standard UI nodes must use English as the default value of their text properties.
- Prefer Godot's native Automatic Translation mechanism.
- Child UI nodes must inherit the Auto Translate Mode of their parent nodes by default.
- Use the original English text as the translation key for standard static UI text whenever practical.
- All newly introduced translatable text must be registered in the corresponding module's translation table.
- Use stable, independent translation keys for complex dynamic text, engineering warnings, and long-form descriptions.
- Use Godot's `TranslationServer` as the centralized mechanism for global language switching.
- Do not implement redundant language-switching scripts for individual UI nodes.
- Aircraft model designations, component IDs, airport codes, and raw domain data must remain language-independent and must not be translated.
- Language settings must not affect business logic, simulation results, or saved game data.
- UI layouts must accommodate variations in text length across supported languages.
- During the MVP phase, prioritize English and Simplified Chinese while preserving extensibility for additional languages.
- Do not reimplement internationalization functionality already provided by Godot.

# Aircraft Performance Architecture

## Single Source of Truth

- The Aircraft Performance Service shall be the single source of truth for all aircraft performance calculations.
- Player-facing interfaces, developer tools, aircraft testing systems, and future gameplay systems must reuse the same underlying performance calculation services.
- Do not duplicate performance formulas across different systems.
- Keep performance calculation logic independent of UI scenes, UI nodes, and developer tools.
- Separate input parameters, model configuration, calculation logic, and calculation results.
- Prefer modular calculation models with clearly defined responsibilities.
- Avoid circular dependencies between performance calculation modules.

## Engineering Parameters and Model Configuration

- Store configurable engineering parameters, empirical coefficients, and calibration factors in typed Godot Resources.
- Use `.tres` resources for persistent model configurations where appropriate.
- Expose configurable parameters through Godot's native Inspector using `@export`, `@export_group`, and appropriate property constraints.
- Avoid hardcoding adjustable engineering coefficients inside calculation functions.
- Use consistent SI units internally unless an alternative unit convention is explicitly documented.
- Clearly document parameter units, valid ranges, assumptions, and physical meanings.
- Distinguish aircraft design parameters from empirical model calibration coefficients.
- Do not present uncalibrated simulation results as verified real-world aircraft performance.

## Calculation Trace

The Aircraft Performance Service shall support an optional, lightweight Calculation Trace mechanism.

- Calculation trace records must originate from the actual performance calculation process.
- Trace collection must not alter calculation results or gameplay state.
- Trace collection must be optional and disabled when unnecessary.
- Record meaningful engineering calculation steps rather than every individual arithmetic operation.
- Each meaningful calculation step should expose:
  - A stable calculation identifier.
  - A human-readable display name.
  - A calculation category.
  - Input parameters and values.
  - Output values and units.
  - Formula descriptions.
  - Relevant calculation dependencies.
  - Data sources where available.
  - Validation status and warnings.
- Use stable identifiers to support future visualization and dependency analysis.
- Formula descriptions must remain consistent with executable calculation logic.
- New or modified performance calculations must update their corresponding trace metadata within the same development task.
- Do not create an independent calculation implementation solely for generating trace records.
- Avoid introducing a complex calculation execution framework unless justified by actual project requirements.

## Developer Workbench

AeroWorks shall maintain an independent Developer Workbench for inspecting, testing, calibrating, and visualizing core simulation systems.

- Developer tools must remain separate from player-facing UI and gameplay systems.
- Developer tools may depend on core simulation services, but core simulation services must not depend on developer tools.
- The Developer Workbench must use the actual Aircraft Performance Service.
- Prefer Godot's native Inspector and independent debug scenes during the MVP phase.
- Support independent scene execution through Godot's Run Current Scene functionality.
- Provide a centralized developer tools entry point where appropriate.
- Restrict in-game developer tools access to debug builds.
- Ensure production export configurations exclude unnecessary developer tool resources.
- Follow existing project localization conventions.
- Prioritize numerical transparency, functional usability, and development efficiency over visual polish.

## Performance Calculation Inspector

The Developer Workbench shall include a Performance Calculation Inspector.

During the MVP phase, the inspector should provide:

- Aircraft and model configuration selection.
- Editable aircraft design parameters.
- Editable model calibration parameters.
- Editable flight condition parameters.
- Real-time or explicitly triggered performance recalculation.
- Tabular visualization of calculation trace records.
- Formula descriptions and intermediate calculation results.
- Parameter units and data sources.
- Final performance outputs.
- Baseline comparison.
- Validation warnings and calculation errors.
- Reset functionality.
- Structured calculation trace export.

The inspector must dynamically generate its calculation table from trace records.

- Do not hardcode individual calculation rows for specific performance formulas.
- Do not independently recalculate performance results within the inspector.
- New calculation steps following the established trace interface should appear automatically without requiring calculation-specific UI modifications.

## Resource Isolation and Data Safety

- Developer tools must operate on isolated working copies by default.
- Editing parameters must not automatically modify original aircraft resources or model configurations.
- Preserve baseline resource integrity.
- Provide explicit reset, apply, and save operations where appropriate.
- Require explicit confirmation before overwriting existing persistent configurations.
- Ensure developer experiments cannot unintentionally modify player save data.

## Future Visualization Extensibility

The Calculation Trace architecture shall preserve compatibility with future node-based visualization.

- Use stable calculation identifiers and structured dependency information.
- Keep trace data independent of its presentation format.
- Do not store GraphEdit-specific or GraphNode-specific information in the core performance calculation logic.
- Future visualization layers may dynamically generate calculation nodes, ports, and connections from trace data.
- Do not implement a Blueprint-style visual programming system during the MVP phase.
- Defer node-based visualization, automatic graph layout, and visual formula editing until justified by actual development needs.
- Future visualization improvements must not require duplicating or rewriting existing performance formulas.

## Testing and Quality Assurance

Performance calculation changes must include appropriate automated verification.

Tests should cover, where applicable:

- Numerical correctness.
- Unit consistency.
- Input validation.
- Invalid parameter handling.
- Resource isolation.
- Baseline resource integrity.
- Calculation trace consistency.
- Calculation dependency integrity.
- Identical numerical results with tracing enabled and disabled.
- Expected parameter sensitivity.
- Regression compatibility.

When modifying the Aircraft Performance Service, verify that the corresponding calculation trace remains accurate.

Do not claim that a performance model is physically accurate or calibrated unless supporting evidence is available.

## MVP Development Principles

Prioritize development in the following order:

1. Calculation correctness.
2. Calculation testability.
3. Parameter configurability.
4. Calculation traceability.
5. Developer tool usability.
6. Advanced visualization.
7. Visual polish.

Avoid overengineering.

Do not introduce additional abstraction layers, generic execution frameworks, or complex developer interfaces without a demonstrated requirement.

The Developer Workbench exists to reduce development and debugging costs, not to become an independent simulation engine or visual programming platform.

# AeroWorks — Development Guidelines & Decision Log

> 本文档记录 AeroWorks 开发过程中已经确认的架构决策、实现方式、工程约束、问题修复及验收标准，作为后续开发的长期参考。
>
> 所有新增功能应遵循现有架构，优先复用已经通过验收的模块，避免重复实现、破坏已有功能或未经授权扩大开发范围。

---

## 1. 项目基础信息

| 项目 | 内容 |
|---|---|
| 项目名称 | AeroWorks: Aircraft Tycoon |
| 游戏类型 | 单人飞机制造与企业经营模拟 |
| 游戏引擎 | Godot 4.8 |
| 开发语言 | GDScript |
| 目标平台 | Desktop PC |
| 界面形式 | 2D 管理界面 + 3D 飞机及工厂场景 |
| 默认开发语言 | English |
| 默认游戏语言 | English |
| 初期支持语言 | English、简体中文 |
| 首个飞机平台 | AW-R |
| 首架飞机 | AW-R90 |
| 当前开发阶段 | MVP |

### 1.1 核心开发理念

- 优先建立稳定、可扩展的数据基础。
- 采用模块化飞机设计与有限参数化相结合的方式。
- 优先验证游戏玩法、数据流和几何关系。
- 美术精细化应在核心功能稳定后进行。
- 工程计算应具有可解释性。
- 游戏中的数值、计算系数及飞机性能参数均为虚构游戏平衡值。
- 保持数据、计算、验证、显示及存储职责相互独立。
- 每次开发任务均应具有明确的范围和可验证的验收条件。

---

## 2. Codex 开发工作流程

### 2.1 开始开发前

每次开发任务开始前必须完成以下检查：

1. 阅读项目根目录的 `AGENTS.md`。
2. 阅读相关架构文档和技术设计文档。
3. 检查当前 Git 分支。
4. 检查工作区状态及已有未提交修改。
5. 检查相关场景、脚本、Resource 和数据定义。
6. 确认已有功能及其依赖关系。
7. 确认计划修改和新增的文件。
8. 向用户简要说明现有实现及计划变更。

不得在未检查现有项目的情况下直接重新实现已有系统。

### 2.2 开发过程中

- 采用最小且完整的修改范围。
- 保留已经正常工作的场景、脚本和项目配置。
- 禁止为了局部修改而重写整个文件。
- 未经授权不得移动、重命名或删除已有文件。
- 未经授权不得引入插件、第三方模型、外部资源及网络依赖。
- 不得提前实现尚未进入当前开发范围的系统。
- 不得擅自修改用户已经确认的架构决策。
- 不得覆盖用户的未提交修改。
- 发现已有实现存在问题时，应首先定位原因，再进行针对性修复。

### 2.3 开发完成后

每次任务完成后应提供：

- 新增文件列表。
- 修改文件列表。
- 实现内容。
- 关键架构决策。
- 自动化测试结果。
- Godot 实际退出码。
- 未执行的测试。
- 必要的手动验收步骤。
- 已知问题及潜在风险。
- 推荐的 Git Commit Message。

**未经实际测试验证的功能不得标记为通过。**

---

## 3. Git 版本管理规范

### 3.1 提交信息格式

统一采用 Conventional Commits 风格。

| 前缀 | 用途 | 示例 |
|---|---|---|
| `feat:` | 新功能 | `feat: add aircraft designer` |
| `fix:` | 问题修复 | `fix: correct engine mounting position` |
| `test:` | 测试 | `test: verify resource isolation` |
| `refactor:` | 代码重构 | `refactor: aircraft resource structure` |
| `docs:` | 文档更新 | `docs: update project guidelines` |
| `chore:` | 工程维护 | `chore: update project settings` |

### 3.2 提交原则

- 提交信息使用英文。
- 使用简洁、明确的动词描述修改内容。
- 每次提交应对应一个独立且完整的开发目标。
- 避免在同一次提交中混入无关修改。
- 提交前应完成相关自动化测试。
- 必须区分已有修改、本次修改和 Godot 自动生成文件。
- 不得通过丢弃已有修改来解决冲突。

### 3.3 Git 操作授权

未经用户明确授权，不得执行：

- Git Commit
- Git Merge
- Git Push
- Git Reset
- Git Rebase
- 删除分支
- 丢弃工作区修改
- 强制覆盖远程或本地历史

开发完成后默认提供推荐 Commit Message，保留工作区修改。

---

## 4. 项目架构与职责划分

### 4.1 目录职责

```text
AeroWorks/
├── assets/
│   └── 原始美术、模型、纹理及音频资源
│
├── data/
│   ├── aircraft/
│   │   ├── platforms/
│   │   └── variants/
│   ├── components/
│   │   ├── fuselages/
│   │   ├── wings/
│   │   └── engines/
│   └── localization/
│
├── resources/
│   ├── aircraft/
│   └── components/
│
├── scenes/
│   ├── aircraft/
│   │   └── aircraft_preview/
│   └── ui/
│       ├── main.tscn
│       └── aircraft_designer/
│
├── scripts/
│   ├── core/
│   ├── aircraft/
│   │   ├── designer/
│   │   ├── geometry/
│   │   ├── performance/
│   │   └── validation/
│   ├── ui/
│   └── main.gd
│
├── docs/
│   └── technical_design/
│
├── tests/
│   └── integration/
│
├── AGENTS.md
└── project.godot
```

### 4.2 模块职责

| 模块 | 职责 | 禁止承担的职责 |
|---|---|---|
| `assets/` | 美术与视觉资源 | 游戏业务规则 |
| `data/` | 具体型号、组件、静态数据 | UI 控制逻辑 |
| `resources/` | 数据结构及 Resource 定义 | 页面管理 |
| `scenes/` | 节点组织及界面布局 | 大量工程计算 |
| `scripts/core/` | 通用基础服务 | 具体飞机性能公式 |
| `scripts/aircraft/designer/` | 设计器交互及数据联动 | 完整性能计算 |
| `scripts/aircraft/geometry/` | 几何生成及模型组织 | 飞机性能计算 |
| `scripts/aircraft/performance/` | 性能计算及预测 | UI 布局 |
| `scripts/aircraft/validation/` | 工程检查与设计验证 | 视觉生成 |
| `tests/` | 自动化测试 | 正式游戏数据 |
| `docs/` | 架构及技术说明 | 运行时代码 |

### 4.3 数据流原则

```text
Aircraft Platform Definition
            │
            ▼
Aircraft Variant Definition
            │
            ▼
Aircraft Configuration
            │
            ├── Aircraft Geometry
            │          └── 3D Preview
            │
            ├── Performance Calculation
            │          └── Performance Data
            │
            ├── Design Validation
            │          └── Validation Results
            │
            └── Save / Load
```

其中 Design Validation 为后续独立开发的工程验证模块。

飞机配置应作为可编辑飞机设计的核心数据来源。

不得从 3D 模型反向读取尺寸作为游戏业务数据，也不得从 UI 控件中获取数据作为长期存储依据。

---

## 5. Aircraft Data Foundation

### 5.1 已建立的数据结构

| Resource | 职责 |
|---|---|
| `AircraftPlatformDefinition` | 飞机平台定义 |
| `AircraftVariantDefinition` | 飞机型号及默认组件组合 |
| `AircraftConfiguration` | 可编辑飞机配置 |
| `AircraftPerformanceData` | 飞机性能数据 |
| `FuselageDefinition` | 机身参数 |
| `WingDefinition` | 机翼参数 |
| `EngineDefinition` | 发动机参数 |

相关文件：

```text
resources/aircraft/
├── aircraft_platform_definition.gd
├── aircraft_variant_definition.gd
├── aircraft_configuration.gd
└── aircraft_performance_data.gd

resources/components/
├── fuselage_definition.gd
├── wing_definition.gd
└── engine_definition.gd
```

## 5.2 平台与型号

当前开发基线：

| 类型 | ID | 名称 | 状态 |
|---|---|---|---|
| Platform | `aw_r` | AW-R | 已实现 |
| Variant | `aw_r90` | AW-R90 | 已实现 |
| Variant | `aw_r110` | AW-R110 | 预留 |
| Variant | `aw_r90lr` | AW-R90LR | 预留 |
| Engine | `awe_65` | AWE-65 | 已实现 |
| Engine | `awe_72` | AWE-72 | 已实现 |

预留型号仅用于未来扩展，不代表已经存在完整型号定义或可用飞机。

## 5.3 Resource 独立性

Godot 会缓存通过 `load()` 加载的 Resource。多个实例可能引用相同的资源对象。

因此，目录中的原始 `.tres` 文件应视为共享模板。

创建可编辑飞机时，应通过：

```gdscript
var variant := load(
	"res://data/aircraft/variants/aw_r90.tres"
) as AircraftVariantDefinition

var configuration := variant.create_configuration()
```

创建配置时应确保以下资源相互独立：

- Platform
- Fuselage
- Wing
- Engine
- Performance Data
- 可变数组及字典
- 其他可编辑的嵌套 Resource

当前实现通过显式复制外部组件 Resource 创建独立配置。

```gdscript
configuration.platform = platform.duplicate(true)
configuration.fuselage = fuselage.duplicate(true)
configuration.wing = wing.duplicate(true)
configuration.engine = engine.duplicate(true)
configuration.performance = AircraftPerformanceData.new()
```

#### 强制规则

- 不得直接修改原始目录 Resource。
- 不得假设深复制一定能够隔离所有外部 Resource。
- 新增嵌套资源后必须重新验证独立性。
- 不同飞机实例之间不得共享可修改业务数据。
- 允许共享不会被修改的视觉网格和模型资源。
- 修改一架飞机不得影响另一架飞机。
- 玩家设计不得覆盖 `res://data/` 中的原始数据。

---

## 6. 飞机模块化设计规范

### 6.1 飞机坐标系

统一采用 Godot 3D 坐标系。

| 方向 | 坐标轴 |
|---|---|
| 前方 | `-Z` |
| 后方 | `+Z` |
| 左侧 | `-X` |
| 右侧 | `+X` |
| 上方 | `+Y` |
| 下方 | `-Y` |

飞机原点为固定机身参考点。

机翼、发动机及其他组件应明确其坐标参考关系。

### 6.2 AW-R90 当前默认参数

以下全部为虚构游戏原型参数。

| 参数 | 默认值 |
|---|---:|
| 机头长度 | 6.0 m |
| 机身中央段长度 | 19.0 m |
| 尾段长度 | 7.0 m |
| 机身总长 | 32.0 m |
| 机身直径 | 3.2 m |
| 翼根半展长 | 4.0 m |
| 延伸段半展长 | 7.0 m |
| 翼尖半展长 | 1.5 m |
| 总翼展 | 25.0 m |
| 发动机数量 | 2 |
| 默认发动机 | AWE-65 |
| 客舱布局 | 2+3 |
| 每排座位数 | 5 |
| 舷窗间距 | 0.8 m |
| 座椅排距 | 0.8 m |

## 6.3 机身设计

机身由三个主要模块组成：

```text
Nose / Cockpit
       │
Central Fuselage
       │
Tail
```

机身总长度计算公式：

```text
Fuselage Length
= Nose Length
+ Central Fuselage Length
+ Tail Length
```

修改机身总长度时：

- 优先调整中央段。
- 保持机头基本比例。
- 保持尾段基本比例。
- 根据新长度重新定位机头和尾段。
- 根据客舱配置重新生成舷窗。
- 后续座椅生成应使用相同的数据来源。

禁止直接对整架飞机进行纵向缩放以实现机身加长。

## 6.4 机翼设计

每侧机翼由三个模块组成：

```text
Wing Root
    │
Wing Extension
    │
Wingtip
```

总翼展计算公式：

```text
Wingspan
= 2 × (
    Root Half Span
    + Extension Half Span
    + Tip Half Span
)
```

修改翼展时：

- 翼根保持固定。
- 主要修改延伸段长度。
- 翼尖随延伸段移动。
- 保持左右机翼对称。
- 保持发动机安装点固定。

不得通过整体拉伸机翼破坏翼根、翼尖和发动机之间的几何关系。

## 6.5 发动机安装规则

当前 AW-R90 发动机安装参考位置：

```gdscript
Vector3(-3.8, -1.3, -1.0)
Vector3(3.8, -1.3, -1.0)
```

以上数值为虚构游戏平衡参数。

发动机安装变换由机翼数据定义统一提供。

```gdscript
wing.get_engine_mount_transforms()
```

左右发动机必须满足：

- 使用相同的原始几何。
- 使用相同的发动机型号。
- 使用相同的朝向。
- 使用相同的旋转基。
- 保持正向单位缩放。
- X 坐标关于机身中心线对称。
- Y、Z 坐标一致。
- 翼展变化不得改变发动机安装位置。

禁止使用以下方式镜像发动机：

```gdscript
engine.scale.x = -1
```

应通过位置对称实现左右安装。

## 6.6 发动机预设

| 参数 | AWE-65 | AWE-72 |
|---|---:|---:|
| 单台推力 | 65 kN | 72 kN |
| 单台质量 | 1100 kg | 1250 kg |
| 单台参考燃油流量 | 700 kg/h | 770 kg/h |
| 单台采购成本 | 2,400,000 | 2,700,000 |
| 占位短舱半径 | 0.784 m | 0.86 m |

以上数值均为虚构游戏平衡参数。

发动机选择应通过预定义 Resource 完成。

当前阶段不开放发动机内部结构设计。

---

## 7. Aircraft Preview — 3D 预览规范

### 7.1 相关文件

```text
scenes/aircraft/aircraft_preview/
└── aircraft_preview.tscn

scripts/aircraft/
├── aircraft_preview.gd
└── geometry/
    └── aircraft_geometry.gd
```

### 7.2 场景结构

预览场景使用独立的 `SubViewportContainer` 和 `SubViewport`。

```text
AircraftPreview
└── Viewport
    ├── Aircraft
    │   ├── NoseCockpit
    │   ├── CentralFuselage
    │   ├── Tail
    │   ├── LeftWing
    │   │   ├── Root
    │   │   ├── Extension
    │   │   └── Wingtip
    │   ├── RightWing
    │   ├── LeftEngine
    │   ├── RightEngine
    │   ├── LeftPylon
    │   ├── RightPylon
    │   ├── NoseGear
    │   ├── LeftGear
    │   ├── RightGear
    │   ├── LeftWindows
    │   └── RightWindows
    ├── Camera
    ├── Key
    └── Rim
```

飞机几何节点在运行时根据配置生成。

## 7.3 预览控制

| 操作 | 功能 |
|---|---|
| 鼠标左键拖动 | 环绕旋转 |
| 鼠标滚轮向上 | 放大 |
| 鼠标滚轮向下 | 缩小 |
| 鼠标右键 | 重置视角 |
| `R` | 刷新模型并重置视角 |

## 7.4 几何生成原则

- 优先使用简单占位网格验证模块关系。
- 所有实际尺寸来自 Aircraft Configuration 或由其按比例推导。
- 不在多个脚本中重复硬编码飞机规格。
- 占位模型与正式美术模型应保持可替换性。
- 正式模型引入前必须获得用户授权。
- 不得擅自下载第三方飞机模型。
- 视觉模型不得影响业务计算结果。
- 修改语言和普通界面文本不得触发模型重新生成。
- 参数编辑期间应尽量保持取景比例稳定，使尺寸变化能够直观显示。
- 预览场景应能够独立运行，也能够嵌入管理界面。

## 7.5 当前开发边界

当前预览系统不包含：

- 飞行动力学。
- 真实飞行模拟。
- CFD。
- 有限元结构分析。
- 完整客舱内部模型。
- 正式生产级美术资产。

---

## 8. Aircraft Designer — 飞机设计器

### 8.1 相关文件

```text
scenes/ui/aircraft_designer/
└── aircraft_designer.tscn

scripts/aircraft/designer/
└── aircraft_designer.gd
```

### 8.2 UI 风格

AeroWorks 整体界面采用航空工程及企业管理软件方向。

设计要求：

- 深色背景。
- 清晰的信息层级。
- 适中的信息密度。
- 稳定的布局。
- 一致的字体与间距。
- 重点操作具有明确视觉区分。
- 减少无意义装饰。
- 避免过度卡片化。
- 优先保证数据可读性与操作效率。
- MVP 阶段不进行大规模视觉重构。

### 8.3 主界面导航

当前主界面导航结构：

```text
COMPANY
├── Dashboard
├── Aircraft Design
├── Factory
├── Research
├── Contracts
├── Finance
└── Settings
```

## 已确认的导航决策

Settings 属于一级导航页面，与 Dashboard、Aircraft Design 保持相同层级。

必须满足：

- 使用相同的侧栏容器。
- 使用相同的按钮样式。
- 使用相同的按钮尺寸。
- 使用相同的间距。
- 使用相同的内容显示区域。
- 保持一致的页面标题风格。

语言选择放置在 Settings 页面内部。

不在顶部栏长期放置语言下拉框，也不使用独立设置弹窗作为主要设置入口。

## 8.4 设计器布局

```text
┌────────────────────────────────────────────┐
│ Aircraft Design   AW-R90    Load    Save   │
├───────────────────────────┬────────────────┤
│                           │ FUSELAGE       │
│                           │ Length         │
│                           │ Diameter       │
│                           ├────────────────┤
│       3D Preview          │ WING           │
│                           │ Span           │
│                           ├────────────────┤
│                           │ ENGINE         │
│                           │ Model          │
├───────────────────────────┴────────────────┤
│ Predicted Performance Summary              │
└────────────────────────────────────────────┘
```

## 8.5 当前允许编辑的参数

| 参数 | 最小值 | 默认值 | 最大值 | 步长 |
|---|---:|---:|---:|---:|
| Length | 29.0 m | 32.0 m | 36.0 m | 0.1 m |
| Diameter | 3.0 m | 3.2 m | 3.6 m | 0.1 m |
| Span | 22.0 m | 25.0 m | 30.0 m | 0.1 m |
| Engine | — | AWE-65 | — | 预设选择 |

上述范围属于当前 AW-R90 原型数据定义。

范围应由组件数据类统一提供：

```gdscript
FuselageDefinition.LENGTH_RANGE_M
FuselageDefinition.DIAMETER_RANGE_M
WingDefinition.SPAN_RANGE_M
```

禁止在多个 UI 脚本中重复定义相同参数范围。

## 8.6 参数联动

修改参数后的标准流程：

```text
UI Input
    │
    ▼
Aircraft Configuration
    │
    ├── Refresh 3D Preview
    ├── Update Performance Estimates
    ├── Refresh Performance Summary
    └── Update Save Status
```

要求：

- 滑块和数值输入框保持同步。
- 每次有效修改均更新飞机配置。
- 3D 模型同步刷新。
- 性能摘要同步刷新。
- 修改后标记为未保存状态。
- 切换导航页面时保留未保存草稿。
- 返回设计器时恢复原有编辑内容。
- 语言变化不得重置设计参数。
- 语言变化不得重新计算飞机性能。

---

## 9. 飞机设计保存与载入

### 9.1 存档位置

当前 MVP 使用单设计存档位：

```text
user://aw_r90_design.tres
```

原始游戏数据与用户存档必须分离。

| 路径 | 用途 |
|---|---|
| `res://data/` | 原始目录及预设 |
| `user://` | 玩家存档、设置及运行时用户数据 |

禁止将玩家修改后的设计保存回原始目录。

### 9.2 保存原则

- 保存完整的 Aircraft Configuration。
- 保存组件实例及修改后的参数。
- 保存预测、实测和声明性能记录。
- 不覆盖原始平台定义。
- 不覆盖原始组件定义。
- 保存失败必须向用户提供反馈。
- 存档格式不得依赖当前语言。
- 存档中的业务标识不得使用翻译后的名称。

### 9.3 载入原则

建议使用能够避免旧缓存干扰的加载方式：

```gdscript
ResourceLoader.load(
	save_path,
	"",
	ResourceLoader.CACHE_MODE_IGNORE_DEEP
)
```

载入设计时应完成以下流程：

```text
检查文件是否存在
        │
        ▼
读取 AircraftConfiguration
        │
        ▼
执行配置完整性及兼容性检查
        │
        ├── 失败 → 保留当前设计并显示错误
        │
        └── 成功
             ├── 替换当前配置
             ├── 同步输入控件
             ├── 刷新 3D 预览
             ├── 刷新性能摘要
             └── 更新载入状态
```

### 9.4 当前状态文本

| English | 简体中文 |
|---|---|
| New draft | 新草稿 |
| Unsaved | 未保存 |
| Saved | 已保存 |
| Loaded | 已载入 |
| No saved design | 暂无已保存的设计 |
| Invalid design | 设计文件无效 |
| Save failed | 保存失败 |

### 9.5 Invalid Design 当前判断逻辑

当前 `_supported()` 在载入设计时执行兼容性检查。

以下任意条件不满足时，载入失败：

- 文件无法正确读取为 `AircraftConfiguration`。
- 飞机型号 ID 与当前支持型号不一致。
- 缺少平台数据。
- 缺少性能数据。
- 缺少机身组件。
- 缺少机翼组件。
- 缺少发动机组件。
- 机身长度超出允许范围。
- 机身直径超出允许范围。
- 翼展超出允许范围。
- 被检查的尺寸包含 NaN 或无穷大。
- 发动机型号不属于当前支持的预设。

载入失败时不得覆盖当前正在编辑的设计。

### 9.6 后续验证系统职责划分

未来应明确区分以下验证类型。

| 验证类型 | 职责 | 是否允许保存草稿 |
|---|---|---|
| 数据完整性验证 | 文件结构、必要字段、资源完整性 | 取决于数据是否能够安全保存 |
| 配置兼容性验证 | 平台、组件及参数兼容性 | 应提供明确原因 |
| 工程设计验证 | 重量、推力、航程、结构等 | 允许 |
| 研发准入验证 | 是否满足进入研发阶段的条件 | 允许保存 |
| 交付验证 | 是否达到交付要求 | 不影响草稿保存 |

以下工程问题不应直接被归类为 `Invalid design`：

- 发动机推力不足。
- 飞机重量过大。
- 机翼面积不足。
- 重心不合理。
- 航程不足。
- 起飞距离过长。
- 燃油容量不足。
- 结构强度不足。
- 其他可以通过后续设计调整解决的工程问题。

工程问题应提供可解释的 Warning 或 Error，并允许用户继续修改设计。

---

## 10. 数值精度与边界处理

### 10.1 已修复问题 — 最大参数导致 Invalid Design

### 问题描述

当飞机设计器参数全部调整至最大值时：

| 参数 | 数值 |
|---|---:|
| Length | 36.0 m |
| Diameter | 3.6 m |
| Span | 30.0 m |

保存设计后重新载入，出现：

```text
Invalid design
```

### 根本原因

当前 Godot 构建中，`Vector2` 分量使用的浮点精度使直径上限产生微小误差。

| 数据来源 | 实际数值 |
|---|---:|
| 设计规定最大值 | 3.6 |
| 原始 Vector2 上限 | 3.599999904633 |
| 存档重新读取值 | 3.600000000000 |

原始判断逻辑进行严格比较：

```gdscript
value > max_value
```

导致合法的最大值被误认为越界。

实际测试确认，只要 Diameter 达到最大值，就可能触发问题，与 Length 和 Span 是否达到最大值无关。

### 已采用的修复方案

根据输入步长对齐控件范围：

```gdscript
field.step = 0.1

field.min_value = snappedf(
	limits.x,
	field.step
)

field.max_value = snappedf(
	limits.y,
	field.step
)
```

### 长期开发规则

- 所有合法的 UI 输入均应能够正常保存和重新载入。
- 浮点边界必须考虑数据类型精度及序列化精度。
- 输入范围应与输入步长保持一致。
- 验证时应避免因微小浮点误差拒绝合法数据。
- 不得通过随意扩大数据范围解决精度问题。
- 不得通过取消边界验证解决精度问题。
- 不得直接对载入数据进行粗略取整以隐藏真实越界。
- 必须保留对 NaN、INF 和真实越界值的检测。
- 修改浮点校验逻辑后必须增加边界回归测试。

### 已验证的边界组合

| Length | Diameter | Span | 结果 |
|---:|---:|---:|---|
| 29.0 | 3.0 | 22.0 | 通过 |
| 29.0 | 3.0 | 30.0 | 通过 |
| 29.0 | 3.6 | 22.0 | 通过 |
| 29.0 | 3.6 | 30.0 | 通过 |
| 36.0 | 3.0 | 22.0 | 通过 |
| 36.0 | 3.0 | 30.0 | 通过 |
| 36.0 | 3.6 | 22.0 | 通过 |
| 36.0 | 3.6 | 30.0 | 通过 |

直径为 `3.61 m` 的真实越界配置仍被正确拒绝。

修复前生成的异常测试存档已验证能够正常载入，且无需修改原始存档。

---

## 11. Aircraft Performance — 飞机性能计算

### 11.1 当前性能模块

性能计算主文件：

```text
scripts/aircraft/performance/design_estimates.gd
```

性能数据结构：

```text
resources/aircraft/aircraft_performance_data.gd
```

配置数据：

```text
resources/aircraft/aircraft_configuration.gd
```

当前调用方式：

```gdscript
Estimates.update(config)
```

### 11.2 性能计算职责

所有飞机性能公式必须集中在：

```text
scripts/aircraft/performance/
```

禁止：

- 在 UI 脚本中直接编写重量计算公式。
- 在 UI 脚本中直接编写航程计算公式。
- 在几何生成脚本中计算飞机性能。
- 在多个模块中重复相同公式。
- 使用显示文本作为计算输入。
- 使用已经格式化的字符串进行物理计算。
- 根据当前语言改变计算结果。

### 11.3 当前已实现的性能指标

### 预测空重

```text
Empty Mass
= 6500
+ 78 × Fuselage Length × Fuselage Diameter
+ 185 × Wingspan
+ Engine Count × Engine Mass
```

单位：

```text
kg
```

当前公式为 MVP 虚构游戏平衡模型。

### 总推力

```text
Total Thrust
= Engine Count × Single Engine Thrust
```

单位：

```text
kN
```

### 参考燃油流量

```text
Reference Fuel Flow
= Engine Count × Single Engine Reference Fuel Flow
```

单位：

```text
kg/h
```

当前参考燃油流量尚未考虑飞行高度、速度、载荷和飞行阶段。

### 11.4 默认 AW-R90 性能参考

基于当前简化公式：

| 指标 | 默认数值 |
|---|---:|
| 预测空重 | 21,312.2 kg |
| 总推力 | 130 kN |
| 参考燃油流量 | 1,400 kg/h |

UI 可以根据显示需求进行数值格式化，但应保留原始计算精度。

### 11.5 性能数据存储

必须严格区分三类数据。

| 数据类型 | 字段 | 含义 |
|---|---|---|
| Predicted | `predicted` | 设计阶段预测值 |
| Measured | `measured` | 工程或测试阶段获得的实测值 |
| Declared | `declared` | 对外声明值 |

当前数据结构示例：

```gdscript
@export var predicted: Dictionary[StringName, float] = {}

@export var measured: Dictionary[StringName, float] = {}

@export var declared: Dictionary[StringName, float] = {}

@export var declared_estimated_metrics: Array[StringName] = []
```

### 数据完整性要求

- 预测值不得覆盖实测值。
- 实测值不得自动覆盖声明值。
- 声明值不得修改预测值。
- 未进行测试的指标必须保持未知状态。
- 未测试不得显示为零。
- 缺失数据不得被误认为真实测量值。
- 只有同时存在预测值和实测值时才能计算偏差。
- 预测数据应明确标注 Predicted 或 Estimated。
- 尚未完成测试的指标不得伪装为实测数据。

### 11.6 后续性能计算规划

以下内容属于后续独立开发阶段，目前尚未完成：

- Operating Empty Weight
- Maximum Takeoff Weight
- Maximum Landing Weight
- Maximum Zero Fuel Weight
- Payload
- Passenger Capacity
- Wing Area
- Aspect Ratio
- Wing Loading
- Thrust-to-Weight Ratio
- Lift-to-Drag Ratio
- Fuel Capacity
- Cruise Speed
- Cruise Fuel Consumption
- Takeoff Distance
- Landing Distance
- Range
- Manufacturing Cost
- Operating Cost

新增性能指标时应明确：

1. 指标定义。
2. 输入参数。
3. 输出单位。
4. 计算公式。
5. 游戏平衡系数。
6. 适用条件。
7. 计算假设。
8. 边界处理。
9. 数据来源。
10. 测试方法。

### 11.7 航程口径规划

未来航程系统应区分三种报告口径：

- 最大载客量航程。
- 标准参考载荷航程。
- 最大航程配置。

默认展示标准参考载荷航程。

以上为设计规划，不代表当前版本已经实现。

---

## 12. 测试、声明性能与交付数据完整性

### 12.1 测试结果

未来工程测试系统应独立记录测试结果。

飞机设计参数修改后，应根据修改影响范围判断已有测试结果是否仍然有效。

不得自动将未经测试的新配置视为已经完成验证。

### 12.2 性能指标书

未来生成飞机性能指标书时：

- 已测试指标优先使用实测值。
- 未测试指标可以使用预测值。
- 使用预测值的指标必须明确标注 Estimated。
- 玩家可以在规则允许的范围内修改声明值。
- 声明值必须独立存储。

### 12.3 交付批次快照

已经交付的飞机批次必须保留不可变的历史性能快照。

```text
Aircraft Configuration
          │
          ▼
Performance Records
          │
          ▼
Declared Specifications
          │
          ▼
Batch Specification Snapshot
```

新增测试结果可以影响未来批次。

不得自动修改：

- 已交付批次的声明性能。
- 已交付批次的指标书。
- 历史合同约定。
- 已冻结的批次性能数据。

此部分属于长期架构约束，当前尚未实现完整交付系统。

---

## 13. Internationalization & Localization

### 13.1 国际化基础原则

AeroWorks 使用英语作为：

- 主要开发语言。
- 默认应用语言。
- 不支持语言的回退语言。

当前支持：

| 语言 | Locale |
|---|---|
| English | `en` |
| 简体中文 | `zh_CN` |

### 13.2 使用 Godot 原生国际化功能

统一使用：

- CSV Translation
- TranslationServer
- Automatic Translation
- `tr()`
- `NOTIFICATION_TRANSLATION_CHANGED`
- ConfigFile

不得重复实现 Godot 已经提供的翻译功能。

不得为每一个 UI 节点单独编写语言切换脚本。

### 13.3 相关文件

```text
data/localization/
├── ui.csv
├── ui.csv.import
├── ui.en.translation
└── ui.zh_CN.translation

scripts/core/
└── localization_manager.gd

docs/technical_design/
└── localization.md
```

`ui.csv` 为主要翻译源文件。

Godot 自动生成对应的 Translation 资源。

禁止直接手动修改生成的二进制 Translation 文件。

### 13.4 LocalizationManager

使用轻量级 Autoload：

```text
LocalizationManager
```

负责：

- 定义当前支持的语言。
- 设置当前语言。
- 保存语言偏好。
- 恢复语言偏好。
- 不支持语言的安全回退。

不得在 LocalizationManager 中加入：

- 飞机业务规则。
- 性能计算。
- 管理模拟逻辑。
- 存档业务逻辑。
- 不必要的翻译查找封装。

### 13.5 语言偏好存储

当前保存位置：

```text
user://localization.cfg
```

配置格式：

```ini
[interface]

language="zh_CN"
```

语言偏好与飞机设计存档相互独立。

语言切换应立即生效，并自动保存。

当配置文件不存在、不可读取或语言不受支持时，安全回退至英语。

### 13.6 翻译键规范

### 标准静态 UI 文本

新增标准静态 UI 文本优先使用英文原文作为默认文本和翻译键。

例如：

```gdscript
button.text = "Settings"

label.text = "Language"
```

对应 CSV：

```csv
keys,en,zh_CN
Settings,Settings,设置
Language,Language,语言
```

所有标准 UI 节点默认继承父节点的 Auto Translate Mode。

除品牌、型号及其他明确不需要翻译的内容外，不应随意关闭自动翻译。

### 复杂动态文本

动态文本、工程警告、长文本及特殊语义文本使用稳定的独立翻译键。

统一格式：

```text
ui.<module>.<semantic_name>
```

例如：

```text
ui.main.week
ui.main.cash
ui.dashboard.body
ui.designer.save_failed
ui.designer.invalid
ui.preview.hint
```

命名要求：

- 使用小写英文。
- 使用 snake_case。
- 使用明确的模块名称。
- 使用稳定的业务语义。
- 不包含语言代码。
- 不包含具体数值。
- 不包含临时节点路径。
- 避免通过字符串拼接动态生成翻译键。

已有独立静态翻译键在维护过程中可以继续使用。后续统一调整时应遵循最新的静态英文原文优先原则，避免无关的大范围重构。

### 13.7 动态文本模板

动态文本通过命名占位符完成参数替换。

```gdscript
week_label.text = tr("ui.main.week").format({
	"year": 1,
	"week": "%02d" % week
})
```

CSV 示例：

```csv
keys,en,zh_CN
ui.main.week,YEAR {year} | WEEK {week},第 {year} 年 | 第 {week} 周
```

不同语言可以改变参数顺序，但必须保留对应的命名占位符。

禁止将句子拆分为多个单独翻译的字符串后进行硬拼接。

### 13.8 可翻译文本与业务数据分离

| 内容 | 是否翻译 |
|---|---|
| 按钮名称 | 是 |
| 页面标题 | 是 |
| 参数名称 | 是 |
| 操作提示 | 是 |
| 错误消息 | 是 |
| 工程警告 | 是 |
| 性能指标显示名称 | 是 |
| 飞机型号 AW-R90 | 否 |
| 发动机型号 AWE-65 | 否 |
| 飞机 ID `aw_r90` | 否 |
| 组件 ID | 否 |
| 机场代码 | 否 |
| 原始数值 | 否 |
| 数据字典键 | 否 |
| 存档字段名称 | 否 |
| 单位制 | 独立处理 |
| 货币 | 独立处理 |
| 数值格式 | 独立处理 |

禁止根据当前语言决定业务逻辑。

错误示例：

```gdscript
if button.text == "飞机设计":
	open_designer()
```

推荐使用稳定页面标识：

```gdscript
_show_page(&"designer")
```

### 13.9 语言切换的数据安全

语言切换不得：

- 修改飞机配置。
- 重新生成飞机模型。
- 重置摄像机。
- 清空未保存草稿。
- 重新计算飞机性能。
- 修改实测及声明数据。
- 改写已有设计存档。
- 改变游戏资金。
- 推进游戏时间。
- 修改组件选择。
- 自动改变单位制和货币。

### 13.10 翻译完整性检查

翻译表检查应覆盖：

- 重复翻译键。
- 缺失翻译列。
- 空白翻译内容。
- 无效翻译键。
- 不存在的翻译引用。
- 未使用的翻译键。
- 占位符不一致。
- 错误的动态模板。
- CSV 与导入资源不一致。
- 不支持语言回退。
- 运行时语言刷新。

### 13.11 字体兼容性

当前阶段优先使用 Godot 原生字体和系统字体回退。

已经在本机 Windows 环境验证英文及简体中文基本显示效果。

未来发布其他平台前应重新验证：

- 中文字形覆盖。
- 字体缺失。
- 字符乱码。
- 文本截断。
- 字体大小。
- 不同语言下的控件尺寸。
- 不同分辨率及 DPI 缩放。

未经用户授权不得自行引入第三方字体。

---

## 14. 自动化测试规范

### 14.1 当前集成测试

```text
tests/integration/
├── test_aircraft_data_foundation.gd
├── test_aircraft_preview.gd
├── test_aircraft_designer.gd
├── test_localization.gd
└── test_translation_catalogue.gd
```

### 14.2 测试执行方式

首先执行 Godot 导入：

```powershell
godot --headless --path . --import
```

然后执行各项集成测试：

```powershell
godot --headless --path . --script res://tests/integration/test_aircraft_data_foundation.gd
```

```powershell
godot --headless --path . --script res://tests/integration/test_aircraft_preview.gd
```

```powershell
godot --headless --path . --script res://tests/integration/test_aircraft_designer.gd
```

```powershell
godot --headless --path . --script res://tests/integration/test_localization.gd
```

```powershell
godot --headless --path . --script res://tests/integration/test_translation_catalogue.gd
```

若 Godot 未配置环境变量，应使用本机实际可执行文件路径。

### 14.3 测试退出码

所有集成测试必须遵守以下规则：

| 执行结果 | 退出码 |
|---|---:|
| 所有检查通过且执行完整 | `0` |
| 任意检查失败 | 非零 |
| 测试脚本异常中断 | 非零 |
| 必要资源加载失败 | 非零 |
| 必须执行的保存操作失败 | 非零 |
| 必须执行的重新载入失败 | 非零 |

推荐的基础测试结构：

```gdscript
extends SceneTree

var failures: int = 0


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var completed := _execute_tests()

	_check(
		completed,
		"Integration suite reached the end"
	)

	print(
		"Integration tests: %d failure(s)" % failures
	)

	quit(0 if completed and failures == 0 else 1)


func _execute_tests() -> bool:
	# Execute all required checks.
	return true


func _check(
	condition: bool,
	description: String
) -> void:
	if condition:
		print("PASS: " + description)
	else:
		failures += 1
		push_error("FAIL: " + description)
```

不得仅根据日志中是否出现 PASS 判断测试成功。

必须同时检查：

- 测试是否完整执行。
- 是否存在失败断言。
- 是否出现脚本错误。
- 是否出现影响功能的引擎错误。
- Godot 进程实际退出码。

---

## 15. 测试环境与数据保护

### 15.1 独立测试环境

涉及文件写入的测试应使用独立、可写的测试目录。

推荐使用：

```text
user://
```

测试文件应具有唯一名称，避免覆盖玩家已有存档。

例如：

```gdscript
var save_path := (
	"user://designer_test_%d_%d.tres"
	% [OS.get_process_id(), Time.get_ticks_usec()]
)
```

### 15.2 原始资源保护

测试不得修改：

- 平台原始 `.tres` 文件。
- 机型原始 `.tres` 文件。
- 组件原始 `.tres` 文件。
- 正式玩家存档。
- 正式用户语言设置。
- 无关项目配置。

必要时应在测试前后比较原始资源 SHA-256。

```gdscript
var original_hash := FileAccess.get_sha256(path)
```

测试结束后：

```gdscript
_check(
	original_hash == FileAccess.get_sha256(path),
	"Original resource unchanged"
)
```

### 15.3 保存与载入测试

保存测试不得仅检查文件是否创建成功。

必须进一步验证：

1. 保存返回值为 `OK`。
2. 文件确实存在。
3. 文件可以重新读取。
4. 重新读取的 Resource 类型正确。
5. 保存前后的持久化字段一致。
6. 嵌套组件数据完整。
7. 性能数据完整。
8. 重载后的对象相互独立。
9. 原始目录资源未被改写。
10. 临时测试文件正确清理。

---

## 16. 已确认的测试覆盖范围

### 16.1 Aircraft Data Foundation

已验证：

- 原始资源加载。
- 飞机型号创建。
- 平台标识。
- 固定尾翼及起落架选择。
- 发动机接口。
- 机身总长。
- 翼展计算。
- 机翼调整时发动机固定。
- 左右发动机安装位置。
- 发动机方向及缩放。
- 机头及尾段比例。
- 外部组件独立复制。
- 不同飞机配置隔离。
- 数组及字典隔离。
- 预测、实测和声明数据隔离。
- `user://` 保存与重新载入。
- 持久化字段一致性。
- 原始目录文件完整性。

### 16.2 Aircraft Preview

已验证：

- 飞机基本模块生成。
- 机身长度变化。
- 翼展变化。
- 左右机翼对称。
- 翼根尺寸固定。
- 翼尖随延伸段移动。
- 发动机位置固定。
- 发动机共享原始几何。
- 发动机朝向一致。
- 正向单位缩放。
- 摄像机旋转。
- 摄像机缩放。
- 摄像机重置。
- 实际图形渲染。

### 16.3 Aircraft Designer

已验证：

- 主界面导航接入。
- 参数输入限制。
- 滑块与数据同步。
- 几何生成联动。
- 发动机选择。
- 性能摘要刷新。
- 保存设计。
- 载入设计。
- 跨页面草稿保持。
- 载入后控件恢复。
- 真实越界存档拒绝。
- 所有最小值与最大值组合。
- 原始目录资源隔离。

### 16.4 Localization

已验证：

- 默认英语。
- 英文切换为简体中文。
- 简体中文切换为英文。
- 已打开界面刷新。
- 设置页面导航。
- 动态参数替换。
- 语言偏好保存。
- 独立进程重启恢复语言。
- 不支持语言回退。
- 错误消息刷新。
- 未保存草稿保持。
- 性能数据保持。
- 预览模型不重新生成。
- 跨语言载入存档。
- 设计存档文件完整性。
- 本机中文字体兼容性。

---

## 17. 历史问题与修复记录

### 17.1 集成测试失败但退出码异常

**问题**

测试执行过程中可能出现断言失败或运行异常，但仅依赖最终失败计数不足以证明测试已经完整执行。

**处理**

- 增加测试完成状态。
- 统一测试退出判断。
- 保存失败必须记录失败。
- 脚本未完整执行不得返回成功。
- 使用独立临时脚本进行故障注入。

**验证结果**

| 场景 | 实际退出码 |
|---|---:|
| 全部通过 | `0` |
| 保存目录不存在 | `1` |
| 主动触发断言失败 | `1` |
| 主动触发脚本运行异常 | `1` |

### 17.2 外部组件 Resource 共享风险

**问题**

Godot 的资源缓存可能导致不同配置引用相同的可修改资源。

**处理**

- 保留显式组件复制机制。
- 增加平台、机身、机翼及发动机的引用独立性检查。
- 增加修改后的数据隔离检查。
- 增加保存与载入后的实例独立性检查。

**结论**

现有配置创建机制通过独立性验证。

### 17.3 3D 垂尾异常阴影

**问题**

程序化生成的垂尾出现明显黑色三角阴影。

**原因**

生成网格的法线平滑方式与占位几何的硬边结构不匹配。

**处理**

使用独立面法线：

```gdscript
surface.set_smooth_group(-1)
```

重新生成法线并进行实际渲染检查。

**结论**

已通过 Godot 默认渲染器截图验证。

### 17.4 Aircraft Designer 控件遮挡

**问题**

默认窗口尺寸下，参数面板底部的发动机选择控件存在遮挡。

**处理**

- 调整分组间距。
- 调整参数面板内边距。
- 保留滚动容器。
- 重新检查默认分辨率。

**结论**

默认窗口下三个参数区域均可正常显示。

### 17.5 Settings 导航层级

**初始实现**

语言切换直接位于顶部栏。

**中间实现**

顶部栏 Settings 按钮打开独立弹窗。

**最终确认方案**

Settings 作为一级导航页面，与 Dashboard、Aircraft Design 保持统一风格。

语言选择位于 Settings 页面内部。

后续开发应以最终确认方案为准。

### 17.6 最大直径导致设计载入失败

**问题**

Diameter 设置至最大值 `3.6 m` 后，合法存档被错误识别为 Invalid Design。

**原因**

浮点精度与存档序列化精度差异。

**处理**

- 按输入步长对齐参数边界。
- 保留真实越界验证。
- 补充八种尺寸边界组合测试。
- 验证旧异常存档向后兼容性。

**结论**

已修复并通过回归测试。

### 17.7 翻译键扫描误报

**问题**

翻译完整性检查中，空字符串可能导致正则表达式遗漏相邻翻译键。

**处理**

调整字面量扫描规则，使其正确处理空字符串。

**结论**

翻译键引用检查恢复正常。

---

## 18. 当前开发验收基线

以下数据来自本轮开发记录中最近一次完整自动化测试。

| 测试模块 | 已通过检查数量 | 实际退出码 |
|---|---:|---:|
| Aircraft Data Foundation | 53 | `0` |
| Aircraft Preview | 32 | `0` |
| Aircraft Designer | 27 | `0` |
| Localization | 31 | `0` |
| Translation Catalogue | 40 个翻译键 | `0` |
| Godot 项目导入 | 通过 | `0` |
| Main 场景启动 | 通过 | `0` |

当前自动化检查合计：

```text
143 checks passed
0 failed checks
40 translation keys validated
```

此记录为历史验收基线。后续开发必须重新执行测试，不得直接引用历史结果作为新版本的验收依据。

### 18.1 已知环境问题

当前 Windows Headless 测试环境可能出现：

```text
ERROR: Failed to read the root certificate store.
```

此前测试中，该错误未影响本地飞机资源、3D 几何、设计存档、语言切换及相关集成测试。

该错误尚未解决。

未来涉及网络通信、HTTPS、在线更新等功能时必须重新调查，不得将其长期视为可以无条件忽略的错误。

### 18.2 尚未完成的验证

- 独立导出发布包测试。
- 非 Windows 平台字体兼容性。
- 更大范围的分辨率及 DPI 测试。
- 长时间运行稳定性测试。
- 大规模设计数据压力测试。
- 完整人工交互回归测试。

未验证项目不得标记为已通过。

---

## 19. 后续开发阶段规划

以下内容作为推荐开发顺序，未经明确授权不得提前实施。

| 阶段 | 模块 | 状态 |
|---|---|---|
| 01 | 项目结构及开发规则 | 已建立 |
| 02 | Aircraft Data Foundation | 已完成 MVP |
| 03 | AW-R90 Modular 3D Preview | 已完成 MVP |
| 04 | Aircraft Designer UI | 已完成 MVP |
| 05 | Save / Load Design | 已完成 MVP |
| 06 | Localization Foundation | 已完成 MVP |
| 07 | Settings Page | 已完成基础入口 |
| 08 | Aircraft Performance Calculation | 已有简化预测模块，待扩展 |
| 09 | Aircraft Design Validation | 待开发 |
| 10 | Cabin Layout & Seat Generation | 待开发 |
| 11 | Engineering Research & Development | 待开发 |
| 12 | Prototype & Aircraft Testing | 待开发 |
| 13 | Performance Declaration | 待开发 |
| 14 | Factory & Manufacturing | 待开发 |
| 15 | Suppliers & Procurement | 待开发 |
| 16 | Airline Contracts | 待开发 |
| 17 | Production Batches & Delivery | 待开发 |
| 18 | Financial Simulation | 待开发 |
| 19 | Market & Airline Simulation | 待开发 |
| 20 | Balancing & Optimization | 持续进行 |

每个阶段均应单独确认开发目标、数据结构、职责范围和验收条件。

---

## 20. 后续开发强制检查清单

### 20.1 开发前

- [ ] 已阅读最新 `AGENTS.md`。
- [ ] 已阅读相关技术设计文档。
- [ ] 已检查 Git 分支。
- [ ] 已检查工作区状态。
- [ ] 已检查现有实现。
- [ ] 已确认开发范围。
- [ ] 已列出计划新增及修改文件。
- [ ] 已确认不会破坏现有验收基线。

### 20.2 架构检查

- [ ] 数据定义与 UI 保持独立。
- [ ] 数据定义与视觉模型保持独立。
- [ ] 性能公式位于独立计算模块。
- [ ] 工程验证位于独立验证模块。
- [ ] 没有重复实现已有功能。
- [ ] 没有新增不必要的全局单例。
- [ ] 没有引入未经授权的外部依赖。
- [ ] 没有提前实现未来阶段系统。

### 20.3 数据安全检查

- [ ] 不同飞机配置之间没有共享可修改组件。
- [ ] 原始 `.tres` 资源保持不变。
- [ ] 存档路径位于 `user://`。
- [ ] 保存和载入后的数据保持一致。
- [ ] 所有合法参数均可保存并重新载入。
- [ ] 浮点边界已经验证。
- [ ] 真实越界值仍能够正确识别。
- [ ] 载入失败不会覆盖当前设计。
- [ ] 预测、实测及声明数据保持独立。

### 20.4 UI 与国际化检查

- [ ] 新界面符合现有深色工程软件风格。
- [ ] 页面导航层级正确。
- [ ] 标准静态 UI 文本默认使用英文。
- [ ] 新增可翻译文本已经注册。
- [ ] 动态文本采用命名占位符。
- [ ] 没有将翻译文本用于业务逻辑。
- [ ] 没有将翻译文本用于存档识别。
- [ ] 语言切换不会修改游戏数据。
- [ ] 中文和英文均可正常显示。
- [ ] 默认窗口尺寸下无明显控件遮挡。

### 20.5 测试与交付检查

- [ ] Godot 导入检查通过。
- [ ] GDScript 解析检查通过。
- [ ] 相关新增测试通过。
- [ ] 已有集成测试全部重新执行。
- [ ] 所有测试实际退出码符合预期。
- [ ] 新增问题修复具有对应回归测试。
- [ ] 临时测试文件已清理。
- [ ] 已检查原始资源完整性。
- [ ] 已执行 `git diff --check`。
- [ ] 已列出未验证项目及已知风险。
- [ ] 已提供推荐 Commit Message。
- [ ] 未执行未经授权的 Git 操作。

---

## 21. 核心设计决策总结

以下决策应作为 AeroWorks 后续开发的长期约束：

1. **数据驱动。** 飞机、组件及经营参数通过独立数据定义管理。
2. **模块化设计。** 飞机由明确的可组合模块构成。
3. **有限参数化。** 参数变化应保持合理的几何关系及安装关系。
4. **资源独立性。** 可编辑飞机配置必须与原始目录资源隔离。
5. **计算集中化。** UI 负责展示和交互，性能模块负责计算。
6. **验证独立性。** 数据完整性、工程合理性和研发准入分别处理。
7. **数据可追溯。** 预测、实测、声明及历史交付记录严格区分。
8. **草稿可保存。** 工程问题不得无解释地阻止用户保存设计草稿。
9. **原生国际化。** 优先使用 Godot 提供的翻译系统。
10. **语言独立性。** 语言变化不得影响业务数据及模拟结果。
11. **统一界面规范。** Settings 与其他一级管理页面保持统一层级和风格。
12. **边界可靠性。** 所有合法输入必须能够完成保存、载入及重新编辑。
13. **自动化回归。** 每次问题修复均应补充相应测试。
14. **真实验收。** 只有实际执行并验证成功的内容才能标记为通过。
15. **渐进式开发。** 每次任务只实现当前授权范围，避免过度设计。
16. **用户控制权。** 未经授权不得提交、合并、推送或执行破坏性版本管理操作。

---

**AeroWorks 的长期目标是建立一个具有工程逻辑、经营深度、数据完整性和可扩展性的飞机制造企业模拟游戏。所有后续功能均应建立在稳定、可验证、可维护的基础模块之上。**

## AW-R 性能计算与调参准则（模型 2.0）

本节取代旧版翼展、安装点和油耗口径。公式与验证基准见 [性能服务技术文档](docs/technical_design/aircraft_performance_service.md)。

### 几何与装配

- 机翼从机身外壁安装。默认单侧翼根、延伸段、翼尖分别长 2.4、7、1.5 m。总翼展 = 机身直径 + 双侧外露展长。外露展长范围为 18.8–26.8 m，设计器据此动态计算翼展上下限。
- 仅改变直径时，两翼、吊架和发动机随外壁平移，外露翼面积、浸润面积和翼重不变。发动机横向位置为 ±（机身半径 + 翼根安装偏移），默认偏移 2.2 m。仅调整延伸段时发动机不动。
- 采用方案 2A。气动参考面积 = 外露投影面积 + 翼根前后缘向中心线外推的理论面积。理论部分不生成网格，不计入翼重或浸润面积。
- 旧草稿仅在载入副本中迁移，保留原合法总翼展，不自动覆盖存档。

### 巡航与油耗

- 通过 Inspector 编辑 `aw_r_reference_cruise.tres`。默认 35,000 ft、Mach 0.85。按 ISA 位势高度 0–20 km 求密度，不加温度偏差。游戏速度采用 `V = 340 × cruise_mach`（m/s），不计算当地音速。
- 稳态平飞时所需总推力等于总阻力。巡航流量（kg/h）= 总阻力（N）× TSFC（kg/(N·s)）× 3600。不得重复乘发动机数量、以额定推力代替需求推力，或将巡航流量当作航段耗油量。
- 设计器显示服务输出 `cruise_fuel_flow_kg_h`。单台目录参考值 `base_fuel_consumption_kg_per_hour` 仅用于汇总目录指标 `fuel_flow_kg_h`，不参与巡航计算。
- 发动机效率通过 `data/components/engines/*.tres` 的 `cruise_tsfc_kg_per_n_s` 调整。数值越小，同推力油耗越低。各型号以资源为准，不硬编码示例差值。删除或改算目录指标须另行确认。

### 变更与验证

- `AircraftPerformanceService` 统一计算，UI 仅展示。重要模型和系数变更须先确认，同步更新文档、追踪元数据和回归测试。所有未校准参数均属游戏假设。
- 使用隔离副本做单变量测试，比较取整前的结果。相同 TSFC 下，换发增重引起的诱导阻力增量随翼展变化，不要求油耗差固定，也不预设综合油耗单调。
- 验证资源隔离、旧档边界、追踪开关结果一致性及 Godot 警告。局部变量避免与基类方法同名，如用 `reference_flow_kg_h` 避开 `RefCounted.reference()`。



# Aircraft cost estimation and fixed productivity (through Phase 4)

Edit `data/aircraft/cost/aw_r_cost_model.tres` in the Inspector under Component Models.
The initial fictional balance uses the P2 geometry exponents and neutral selections.
The fuselage costs 4,000,000 credits and takes 1,200 standard hours. Both wings
together cost 3,000,000 and take 800 hours. Each engine adds its preset price
and 50 installation hours. With two AWE-65s this gives 11,800,000 credits and
2,100 standard hours. Only these four items are covered. No wage conversion applies.

Edit `data/factory/default_productivity.tres` to set the fixed global multiplier
(initially 1.0). Pass an isolated FactoryProductivityConfig as the optional third
argument for experiments. Estimated production hours equal standard hours divided
by productivity. To update time alone call `estimate_production_hours(hours, rate)`.
The result is a duration without scheduling or delivery dates.

## Calculate an estimate

Call `AircraftCostEstimationService.calculate(design, model)` with an
`AircraftConfiguration` and an `AircraftCostModelConfig`. Each call returns a new
`AircraftCostResult` without changing the design, predictions or catalogue.
An empty model returns `cost.unconfigured`.

Run the isolated example after Godot import with
`godot --headless --path . --script res://tests/integration/test_aircraft_cost_service.gd`.
It loads `tests/fixtures/aw_r_cost_example.tres` and supplies synthetic material and
technology selections on an editable AW-R90 copy. With neutral factors the expected
test total is 4,801,500 credits and 160 standard hours. These are arithmetic checks
only. The test changes the engine preset, dimensions, factors and quantity bases.

## Calculation rules

The service evaluates `AircraftPerformanceService.Geometry` once per call. All published
geometry metrics are available by their existing IDs. The two dimensional intermediates
`length_m` and `diameter_m` are exposed as `fuselage_length_m` and `fuselage_diameter_m`.
For example, the test uses `exposed_wing_span_m` and `wing_exposed_area_m2` for both
wings together. The aerodynamic reference area `wing_area_m2` includes a virtual portion.
No cruise calculation or stored performance prediction is needed.

For each unique positive metric, form the ratio of its current and reference values.
Multiply the ratios raised to their respective cost exponents to obtain the geometry
cost factor. Repeat with the work exponents for the geometry work factor. An empty
parameter list gives two unit factors.

| Item type | Credits | Standard hours |
| --- | --- | --- |
| Manufactured | quantity × base credits × geometry, technology and material cost factors | quantity × base hours × corresponding work factors |
| Purchased | installed count × selected engine unit price | zero |
| Assembly | quantity × base credits × geometry cost factor | quantity × base hours × geometry work factor |

The current component families are `fuselage`, `wing` and `engine`. A set counts once.
Per-unit quantities are one fuselage, two wing sides or the number of engine mounts.
Only the engine has a purchase price. Procurement requires a per-unit basis, no
scaling parameters and zero baseline credits and hours. Put local installation
work on a distinct assembly item. Assembly never inherits manufacturing modifiers.
Manufacturing requires a material and matching technology. No wages are inferred.

Totals sum unrounded line values. `is_complete` covers the supplied list only.
Empty lists, platform mismatches, invalid geometry, invalid lines and numerical
overflow leave both totals unavailable. Inspect `errors` and each line's
`item_id` and `errors` for diagnostics. Valid lines survive other line failures.
Missing, nonpositive or nonfinite productivity leaves valid costs and standard hours
intact but sets is_time_valid to false and reports cost.invalid_productivity.

## Editing in the Inspector

1. Open a working copy of the catalogue. Add a `ComponentCostModel` to Component Models.
2. Assign a unique item ID, component family, production category, cost type and quantity basis.
   Procurement and installation may share a component family. Give each a separate item ID.
   Both enum fields start at UNSET. Document the covered inputs in Data Note.
3. For manufactured items, enter direct credits and standard hours per unit or set.
   Add a `CostScalingParameter` per metric. Use a positive reference in the metric's own
   units and independent finite exponents. Current dimensions belong to the design.
   Purchased unit prices stay on the selected preset. Supplier hours are excluded.
4. Assign material and technology independently on the fuselage or wing. Positive
   dimensionless factors start at the multiplicative identity. A technology's
   component ID identifies a family, independent of the specific geometry preset.
   All technology alternatives use the same family baseline.
5. Keep experimental resources outside the production catalogue. In code use
   `create_working_copy()` for calibration and `create_configuration()` for aircraft.
   Both include external nested resources. Duplicate a new catalogue selection before
   assigning it to an editable aircraft.

## Compatibility and scope

The designer fills missing legacy selections from isolated copies of the AW-R presets.
Leave old drafts untouched. Save selected resources with the aircraft, keep estimates
transient and keep factory productivity out of aircraft configuration. Result flags
start false and missing numeric estimates use NaN. Consumers must check availability
before formatting or exporting.

Run `godot --headless --path . --script res://tests/integration/test_aircraft_cost_foundation.gd`
after importing. Test balance data stays separate from the production catalogue.

## Phase 4 verification

Run after import from the project root with Godot 4.8:

```text
godot --headless --path . --script res://tests/integration/test_aw_r_cost_sweep.gd
```

The sweep calls the cost service with isolated aircraft at each 0.1 m step.
It checks 71 lengths (29–36 m), 7 diameters (3–3.6 m), 81 exposed spans
(18.8–26.8 m) and two engines (AWE-65 and AWE-72). It checks line sums,
nonnegative results, the productivity relationship and the installed price
difference. The tolerance is the larger of 1e-8 absolute and 1e-10 relative.

Snapshot with neutral materials and technologies, productivity 1.0, 80,514 designs:

| Quantity | Minimum | Default AW-R90 | Maximum |
| --- | ---: | ---: | ---: |
| Direct credits | 10,490,117.285 | 11,800,000 | 14,744,840.332 |
| Standard hours | 1,877.408257 | 2,100 | 2,433.486239 |

At fixed length and exposed span, increasing diameter raises fuselage cost only.
Diameter has zero work exponent. The wing uses exposed area for cost and exposed
span for work. Switching to AWE-72 adds 600,000 credits with unchanged installation
work. These observations describe the initial fictional balance. Re-run after tuning.

The isolated service fixture checks independent material and technology changes,
fractional and negative exponents, ordering, overflow, underflow and invalid inputs.
The foundation, productivity and designer suites cover resource isolation, time-only
failures and in-memory migration. The sweep does not exercise UI controls or validate
real manufacturing data.

## Architecture references

- [Odoo work orders](https://github.com/odoo/odoo/blob/18.0/addons/mrp/models/mrp_workorder.py) scale duration inversely with efficiency. AeroWorks uses one global ratio.

- [ERPNext BOM](https://github.com/frappe/erpnext/blob/develop/erpnext/manufacturing/doctype/bom/bom.py) separates item costing and operations. Its [BOM tests](https://github.com/frappe/erpnext/blob/develop/erpnext/manufacturing/doctype/bom/test_bom.py) verify subtotals and totals.
- [AeroSandbox costs](https://github.com/peterdsharpe/AeroSandbox/blob/master/aerosandbox/library/costs.py) estimates hours separately before labor pricing. AeroWorks stops at standard hours.
- [Expresso Inventory System](https://github.com/expressobits/inventory-system) separates extensible resource definitions from UI.
- [SUAVE cost modules](https://suave.stanford.edu/doxygen/group__Methods-Costs.html) distinguish industrial and operating costs.
- [Godot Resource](https://docs.godotengine.org/en/latest/classes/class_resource.html) describes deep duplication modes.

These are design references only. No third-party code, formulas, prices or packages are included.

# 优先复用现有实现与成熟开源方案

- 开发新功能前，先检查仓库中的模块、接口、资源、测试和 Godot 原生能力。已有实现能够满足需求时，优先复用或做最小扩展，避免为同一职责维护多套代码。
- 涉及常见系统且项目缺少合适实现时，主动联网搜索 GitHub。优先查看候选项目的源码、示例和测试，并核对许可证、维护状态、Godot 版本兼容性及接入成本。Star 数只作为参考。
- 找到合适方案时，优先复用能独立接入的现成模块。若整套引入需要大幅改造项目，可参考其中经过验证的接口、数据结构或测试用例。只有现有方案无法合理满足需求时，才自行实现所需部分，并简要说明原因。
- **以已确认的游戏设计为准。** 开源方案服务于现有玩法和架构。若候选方案要求变更已确认的玩法规则、公式、数据口径、交互流程或模块职责，先列出冲突并征求确认。
- 未经用户明确批准，不新增插件、第三方包、外部资产或运行时网络依赖。采用第三方代码前，核对许可证并保留要求的署名及许可声明。
- 在开发报告中简要记录查阅的仓库链接、实际复用的内容和关键取舍。明确区分引入了第三方实现与仅参考其设计。