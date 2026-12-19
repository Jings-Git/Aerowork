# AeroWorks — 项目文件夹结构与 Codex 执行提示词

> 版本：0.1  
> 引擎：Godot 4.8  
> 语言：GDScript  
> 目标：个人开发、PC 单机、2D 管理界面 + 3D 飞机/工厂场景  
> 视觉：偏真实；飞机采用模块化模型与有限参数化调整。

---

## 1. 使用说明

本文档提供：

1. AeroWorks 推荐的项目目录结构。
2. MVP 当前阶段与后续版本目录的区分。
3. 可直接交给 Codex 执行的分阶段提示词。
4. Codex 每次完成任务后的验收要求。

**重要：不要让 Codex 一次性实现整个游戏。** 每次只执行一条阶段提示词；检查改动、运行 Godot、确认没有回归问题后，再执行下一条。

项目现有主界面和脚本已经能够运行。Codex 必须先检查现有工程，保留已有内容，不得为了套用目录结构而擅自移动、重命名或覆盖现有场景和脚本。

推荐项目路径示例：

```text
E:\GodotProjects\AeroWorks
```

以实际 `project.godot` 所在文件夹为项目根目录。

---

## 2. 推荐目录结构

目录设计分成三类：

- **MVP 当前目录**：近期确实会使用，优先建立。
- **后续预留目录**：为已规划但暂不开发的系统预留位置。可以先不创建空目录，等功能开始时再建立。
- **未来独立模块**：例如完整 MRO、自由工业园区、深度员工模拟，不应提前实现。

### 2.1 完整目标结构

```text
AeroWorks/
│
├── project.godot
├── AGENTS.md                         # Codex 项目级开发约定
├── README.md                         # 项目介绍、运行方法、当前版本
├── .gitignore
│
├── addons/                           # 第三方 Godot 插件；未经确认不添加插件
│
├── assets/                           # 原始美术资源，不放游戏规则数据
│   ├── aircraft/
│   │   └── aw_r_platform/
│   │       ├── fuselage/
│   │       ├── wing/
│   │       ├── engines/
│   │       ├── landing_gear/
│   │       ├── tail/
│   │       └── cabin/
│   ├── factory/
│   │   ├── buildings/
│   │   ├── workstations/
│   │   └── equipment/
│   ├── environment/
│   ├── materials/
│   ├── textures/
│   ├── ui/
│   ├── audio/
│   └── reference/                    # 仅放有权使用的参考素材
│
├── data/                             # 可调整的静态游戏定义数据
│   ├── aircraft/
│   │   ├── platforms/
│   │   └── variants/
│   ├── components/
│   │   ├── fuselages/
│   │   ├── wings/
│   │   ├── engines/
│   │   ├── avionics/
│   │   ├── landing_gear/
│   │   ├── electrical/
│   │   └── hydraulics/
│   ├── interfaces/                   # 标准接口定义
│   ├── suppliers/                    # 虚构供应商及其产品
│   ├── airlines/                     # 航司画像、偏好、机队需求
│   ├── airports/                     # 初始机场数据
│   ├── routes/                       # 初始现实航线网络快照
│   ├── market/                       # 城市、区域和市场参数
│   ├── research/                     # 科技与研发项目定义
│   └── tests/                        # 测试项目模板、依赖和资源需求
│
├── scenes/
│   ├── main/
│   │   └── main.tscn
│   ├── ui/
│   │   ├── dashboard/
│   │   ├── aircraft_designer/
│   │   ├── performance_report/
│   │   ├── engineering_validation/
│   │   ├── testing_management/
│   │   ├── procurement/
│   │   ├── supplier_directory/
│   │   ├── factory_management/
│   │   ├── industrialization/
│   │   ├── logistics/
│   │   ├── finance/
│   │   └── after_sales/
│   ├── aircraft/
│   │   ├── aircraft_preview/
│   │   ├── prototype/
│   │   └── components/
│   ├── factory/
│   │   ├── industrial_campus/
│   │   ├── buildings/
│   │   └── workstations/
│   └── effects/
│
├── scripts/
│   ├── autoload/                     # 少量全局服务；避免把所有逻辑塞进单例
│   ├── core/                         # 通用工具、时间、货币、事件
│   ├── ui/
│   ├── aircraft/
│   │   ├── designer/
│   │   ├── geometry/
│   │   ├── performance/
│   │   ├── validation/
│   │   └── variants/
│   ├── research/
│   ├── testing/
│   ├── market/
│   ├── procurement/
│   ├── suppliers/
│   ├── manufacturing/
│   ├── industrialization/
│   ├── production/
│   ├── logistics/
│   ├── finance/
│   ├── after_sales/
│   ├── retrofit/
│   └── save/
│
├── resources/                        # 自定义 Resource 类型与 .tres 实例
│   ├── aircraft/
│   ├── components/
│   ├── suppliers/
│   └── tests/
│
├── docs/
│   ├── game_design/
│   ├── technical_design/
│   ├── decisions/                    # 记录已确认设计决策
│   └── data_sources/                 # 现实航线/机场数据的来源与日期
│
├── tests/
│   ├── unit/
│   ├── integration/
│   └── fixtures/
│
└── tools/                            # 仅放项目自用的数据导入/转换脚本
```

### 2.2 MVP 第一阶段实际需要的目录

**先建立这些即可，不需要一次创建所有未来目录：**

```text
AeroWorks/
├── project.godot
├── AGENTS.md
├── README.md
├── .gitignore
├── assets/
│   ├── aircraft/aw_r_platform/
│   │   ├── fuselage/
│   │   ├── wing/
│   │   └── engines/
│   ├── materials/
│   └── textures/
├── data/
│   ├── aircraft/platforms/
│   ├── aircraft/variants/
│   └── components/
│       ├── fuselages/
│       ├── wings/
│       └── engines/
├── scenes/
│   ├── main/
│   ├── ui/
│   │   ├── dashboard/
│   │   └── aircraft_designer/
│   └── aircraft/
│       ├── aircraft_preview/
│       └── components/
├── scripts/
│   ├── core/
│   ├── aircraft/
│   │   ├── designer/
│   │   ├── geometry/
│   │   ├── performance/
│   │   └── validation/
│   └── ui/
├── resources/
│   ├── aircraft/
│   └── components/
├── docs/
│   ├── game_design/
│   └── technical_design/
└── tests/
    ├── unit/
    └── integration/
```

### 2.3 目录职责规则

| 目录 | 放什么 | 不应该放什么 |
|---|---|---|
| `assets/` | `.glb`、贴图、材质、音频等美术资源 | 性能计算和业务规则 |
| `data/` | 可编辑的配置、静态目录、市场初始数据 | 场景节点脚本 |
| `scenes/` | `.tscn` 场景及其节点组织 | 大量业务计算 |
| `scripts/` | GDScript 逻辑 | 原始美术文件 |
| `resources/` | 自定义 Resource 类及 `.tres` 数据实例 | 临时导入文件 |
| `docs/` | 设计、技术说明、数据来源和决策记录 | 运行时代码 |
| `tests/` | 计算和系统测试 | 正式游戏资源 |

**注意：** Godot 的 `res://` 指向项目目录；存档、玩家设置等运行时用户数据应保存到 `user://`，不要把实际存档写入项目源代码目录。

---

## 3. AeroWorks 已确定的设计基线

Codex 开发时应遵守这些已确认方向，不得自行改成其他玩法：

### 3.1 游戏与技术

- 游戏名：AeroWorks。
- 类型：飞机设计、航空制造、企业经营模拟。
- PC 单机，2D 管理 UI + 3D 飞机和工厂。
- Godot 4.8，GDScript。
- 视觉方向偏真实，但 MVP 先用简单、结构清楚的 3D 模型验证功能。
- 游戏时间不使用现实年份；采用 Year / Quarter 等游戏内时间。
- 个人开发，Codex 辅助实现。每次迭代应小步进行。

### 3.2 飞机设计器 MVP

- 第一阶段只有一个区域客机基础平台 AW-R。
- 产品规划：AW-R90 标准型、AW-R110 加长型、AW-R90LR 长航程型。具体数值先作为可调整的游戏数据，不应宣称为真实飞机数据。
- 先实现一个基础型号和一套可验证的模型/数据流程，再扩展其他两个衍生型号。
- 设计方式：模块化 + 有限参数化。
- 机身：驾驶舱、中央机身段、尾段；优先通过中央机身段调整长度，避免简单拉伸导致截面失真。
- 客舱舷窗：根据机身长度自动生成，保持间距规则。
- 客舱座位：根据机身长度和固定座椅布局自动生成；首版不支持自由摆放。
- 机翼：翼根（Wing Root）+ 延伸段（Wing Extension）+ 翼尖（Wingtip）。
- 发动机安装：位于翼下、翼根外侧附近的固定安装区域；翼展变化时发动机安装位置相对机身保持固定，外侧延伸段和翼尖根据参数变化。
- 左右发动机使用相同型号、相同原始几何与相同朝向；通过左右位置放置，不使用负缩放进行几何镜像。
- 发动机首版采用预设型号选择，不开放发动机内部设计。
- 尾翼与起落架首版先使用固定模块。
- 3D 模型与游戏数据分离：改参数不应覆盖原始模型文件。

### 3.3 飞机性能与工程验证

- 使用工程导向的简化模型，不做 CFD 或有限元分析。
- 设计参数至少影响重量、载荷、燃油容量估算、油耗、航程、制造成本等相关指标。
- 燃油容量由飞机设计自动估算；不能只凭翼展单一参数决定，应使用游戏内部简化的机翼可用容积/配置参数。
- 油耗综合考虑发动机型号、飞机重量、巡航速度等因素。
- 性能报告提供三种航程口径：最大载客量航程、标准参考载荷航程、最大航程配置；默认展示标准参考载荷。
- 工程验证采用分级警告：正常、警告、严重问题。允许保存设计草稿；严重问题不能通过最终生产准入验证。

### 3.4 测试、性能指标书与批次诚信

- 研发流程：设计 → 工程验证 → 原型机制造 → 地面测试 → 自动 3D 试飞展示/测试模拟 → 生产准入 → 量产。
- 研发策略：标准研发、快速研发（只能减少可选测试，不能绕过必要工程/安全门槛）、扩展测试。
- 原型机测试以 3D 展示和程序模拟为主，不要求首版开发完整可操纵飞行模拟器。
- 系统根据设计变更影响范围自动建议测试范围；玩家管理测试优先级、预算、工程师、设备和排程。
- 测试可并行，但受专业人员、设备、场地、预算和依赖关系限制。
- 自动排程 + 玩家干预：玩家可调整优先级、指定关键工程师、调整预算、暂停或重排。
- 首版员工按专业部门分类：气动、结构、推进、系统、制造工程、测试工程；未来再扩展独立员工个人资料系统。
- 设计阶段保存 Predicted（电脑模拟值）；完成测试后保存 Measured（实测值）。
- 已测试指标显示预测值、实测值和百分比差异；未测试指标不显示差异，保留预测值。
- 性能指标书默认自动填写：已测试项目优先填实测值，未测试项目填预测值并标注 Estimated。每项声明值允许玩家修改。
- 每个交付批次拥有独立、不可篡改的性能指标书快照。交付后不能修改该批次声明；之后测试所得新信息只能用于后续批次。
- 航空公司根据该批次交付后的真实航线运营表现评价制造商。运营模拟考虑航线距离、载荷、风、温度、飞行高度条件和机场条件，并尽量区分外部条件与飞机自身性能偏差。
- 虚标（实际表现差于声明）比反向虚标（实际表现优于声明）的惩罚更大；惩罚考虑差异幅度和指标重要性。
- 未测试指标仍可被玩家修改并标注 Estimated；实际运营数据积累后，可针对对应交付批次评价，但不能篡改已冻结的声明记录。

### 3.5 航空市场与采购

- 不使用现实年份；初始机场和主要航线网络以当前现实世界为基准，数据应记录来源和参考日期。
- MVP 先导入代表性机场、代表性现实直飞航线与有代表性的航空公司，而非承诺完整全球实时航班数据库。
- 后续按游戏内季度/年份，根据人口、经济、旅游、机场容量、竞争和事件动态改变市场需求。
- 航空公司具有不同经营偏好和采购权重；同一飞机不应自动适合所有航空公司。
- 采购需求来源包括机队扩张、旧机替换、新航线、运力增长、降低运营成本和竞争压力。
- 玩家根据不同航司需求权衡设计参数，选择目标客户；未来加入采购谈判系统。
- 航线系统初期为地图 + 代表性机场/航线；后续扩展完整机场与区域网络。
- 现实背景 + 虚构供应商：可借鉴行业类别和产品定位，但游戏内供应商、产品、价格和合同先使用虚构数据。
- 供应商首版动态竞争；后续扩展联合研发、战略合作、投资、独家合同和地区供应链风险。

### 3.6 产品平台、工厂、供应链与售后

- 产品体系：先一个 AW-R 平台，后续扩展多个平台；每个平台可衍生多个型号。
- 衍生型号继承平台技术和部分组件，但需要独立研发；测试范围由工程影响分析决定。
- 测试管理：系统推荐测试项目，玩家管理；资源受限并行执行。
- 工厂采用混合模式：R&D Workshop、Industrialization Center、Production Factory 三个职能区域协作。
- Industrialization Center 负责 DFM、工艺路线、工装设备、质量计划、产能和成本规划；它把研发设计转为可重复量产的制造方案。
- 工业园区：先固定建筑并通过等级升级，未来再加入自由规划。
- 半自动物流：系统配送，考虑吞吐量、时间和库存；玩家可升级物流并调整优先级。
- 自动采购 + 玩家干预：系统给采购建议，玩家选择供应商、数量、交期、自动补货和优先级。
- 零部件兼容：先用标准化接口体系，核心接口包括发动机安装、航电、电气、液压、起落架；未来升级动态工程兼容计算。
- 零件更换先实现综合性能联动，未来扩展深度系统联动。
- 支持可选 Retrofit；主动升级通常由航空公司付费，促销可分担，制造/设计缺陷由制造商承担相应责任，强制整改按游戏责任规则处理。
- 基础售后先实现；完整 MRO 是独立、需要玩家解锁的后续模块。MRO 解锁由市场机会触发，玩家进行投资决策。

---

## 4. 建议的实施顺序

**不要照目录顺序一次性开发。** 推荐按下面的可运行里程碑推进：

| 阶段 | 交付目标 | 主要目录 |
|---|---|---|
| 0 | 审计现有工程、补齐目录、写入项目约定 | 根目录、`docs/` |
| 1 | 飞机数据模型：平台、部件、配置、变体 | `scripts/aircraft/`、`resources/aircraft/`、`data/aircraft/` |
| 2 | 3D 基础飞机预览，先使用占位模型 | `scenes/aircraft/`、`assets/aircraft/` |
| 3 | 参数化机身、窗户、座位生成 | `scripts/aircraft/geometry/` |
| 4 | 机翼模块和固定安装位置的双发动机 | `scripts/aircraft/geometry/`、`scenes/aircraft/components/` |
| 5 | Aircraft Designer UI，参数变化实时更新预览 | `scenes/ui/aircraft_designer/`、`scripts/aircraft/designer/` |
| 6 | 性能计算、三种航程口径、报告 | `scripts/aircraft/performance/` |
| 7 | 工程验证与分级警告 | `scripts/aircraft/validation/` |
| 8 | AW-R 平台与三种衍生型号 | `data/aircraft/`、`scripts/aircraft/variants/` |
| 9 | 原型测试、预测/实测/声明值数据结构 | `scripts/testing/`、`data/tests/` |
| 10 | 后续再进入工业化、生产、供应商、市场和订单 | 对应模块目录 |

---

## 5. Codex 全局项目约定（建议保存为根目录 AGENTS.md）

将以下内容保存为项目根目录的 `AGENTS.md`。若该文件已经存在，先合并，不得覆盖原有有效规则。

```markdown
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
```

---

## 6. Codex 可直接执行的提示词

### Prompt 0 — 审计现有项目（第一条必须先执行）

```text
你现在是 AeroWorks 项目的 Godot 4.8 技术负责人。

项目是个人开发的飞机设计与制造经营模拟游戏，使用 Godot 4.8 + GDScript。
当前项目已经有一个能够运行的基础主界面，VS Code 与 Godot 已经联动。请先检查实际项目，不要假设文件名或目录与文档完全一致。

本次只做只读审计，不修改任何文件：
1. 找到 project.godot 并确认 Godot 项目根目录。
2. 列出当前 scenes、scripts、assets、data 等目录结构。
3. 找到当前主场景及其脚本，检查启动场景设置。
4. 检查主界面当前功能，指出哪些功能已经存在。
5. 检查 GDScript 语法、缩进风格（本项目应使用 Tab）和明显的依赖问题。
6. 检查是否有重复文件、命名大小写不一致或引用路径风险。
7. 对照 AeroWorks_Game_Design_Baseline.md 与本项目目录规划，列出缺失项。

输出：
A. 当前项目结构树；
B. 已完成内容；
C. 潜在问题；
D. 建议新增目录和文件；
E. 下一步最小、安全的实施计划。

严格限制：不创建、不修改、不删除、不移动、不重命名任何文件。不要生成整套游戏代码。审计结束后等待我确认下一步。
```

### Prompt 1 — 建立目录和项目约定（确认审计报告后执行）

```text
根据刚才的项目审计结果，为 AeroWorks 建立清晰、可扩展的项目目录结构。

要求：
1. 保留所有现有文件、场景、脚本、资源、Project Settings 和主场景设置。
2. 不得为了匹配建议结构而移动或重命名现有文件。
3. 只创建当前 MVP 需要的缺失目录；后续 MRO、完整市场模拟、自由工厂规划等暂不需要创建空目录。
4. 建立 assets、data、scenes、scripts、resources、docs、tests 的职责边界。
5. 在项目根目录创建或更新 README.md，说明项目运行方法和当前开发阶段。
6. 创建或合并 AGENTS.md，采用本设计文档第 5 节的约定；不要覆盖已有有效规则。
7. 创建 docs/game_design/README.md，记录 AeroWorks 当前已确认的设计基线；如果已有设计文档，先保留并引用，不要擅自替换。
8. 仅在不存在时创建 .gitignore，至少忽略 Godot 临时缓存和不应提交的本地文件；不要忽略项目必需的 .tscn、.gd、.tres、.godot 项目配置文件。

完成后输出：
- 新建的目录和文件清单；
- 未修改的现有文件清单；
- 最终目录树；
- 如何在 Godot 中验证项目仍能启动。

本次不要实现飞机设计器、性能计算或其他游戏功能。完成后停止。
```

### Prompt 2 — 建立飞机数据模型（Aircraft Data Foundation）

```text
开始 AeroWorks 的第一个功能模块：Aircraft Data Foundation。

先阅读 AGENTS.md、docs/game_design 中的设计基线和现有项目。不要修改现有主界面，除非为了安全接入而确有必要；如有必要，先说明原因。

目标：建立数据驱动的飞机定义结构，不制作复杂 UI，不制作真实气动仿真。

首版范围：
1. 建立虚构飞机平台 AW-R 的数据定义。
2. 建立一个基础变体 AW-R90。AW-R110 和 AW-R90LR 只预留数据结构，不要在本任务中完成全部型号。
3. 建立 Fuselage、Wing、Engine 三类组件定义。
4. Tail 与 Landing Gear 暂时使用固定配置。
5. 机身数据包括长度、直径、中央段长度、舷窗间距、座椅行距等游戏参数。
6. 机翼数据包括翼根、延伸段、翼尖、翼展及固定发动机安装位置。
7. 发动机采用预设虚构型号，保存推力、质量、基础燃油消耗、采购成本和接口标准等游戏数据。
8. 左右发动机使用相同模型和朝向，通过左右坐标放置，禁止负缩放镜像。
9. Predicted、Measured、Declared 三类性能数据必须分开设计，不能互相覆盖。
10. 使用自定义 Resource 或项目现有一致的数据方案；避免在 UI 脚本中硬编码飞机定义。

请先给出数据类设计和文件清单，再实施。

验收：
- 项目可以加载所有新增 Resource；
- 能创建并读取 AW-R90 配置；
- 修改配置不会覆盖原始组件定义；
- 没有新增 parse error；
- 提供一个简单的测试脚本或可复现检查方式。

不要在本任务中制作完整飞机模型、航程公式、工厂和市场系统。
```

### Prompt 3 — 制作 3D 模块化飞机预览（占位模型优先）

```text
为 AeroWorks 实现第一架 AW-R90 的 3D 模块化预览。

先检查当前 Aircraft Data Foundation 和已有资源。优先使用简单占位网格验证几何关系；没有经过我确认的外部模型，不要自行下载或引入第三方模型。

需求：
1. 建立 AircraftPreview 3D 场景，可独立嵌入 UI。
2. 飞机包含 Nose/Cockpit、Central Fuselage、Tail、Wing Root、Wing Extension、Wingtip、Engine、Engine Pylon、Landing Gear 等节点或等价模块。
3. 左右机翼按中心线对称放置。
4. 左右发动机位置相对于机身固定，翼展调整不能带动发动机位置。
5. 左右发动机使用相同的原始几何与相同朝向，不使用 negative scale 镜像。
6. 修改机身中央段长度时，保持机头与尾段的基本比例；机身总长由中央段参数控制。
7. 修改翼展时，主要改变延伸段并移动翼尖，不简单拉伸整个机翼。
8. 所有尺寸来自 Aircraft Configuration 数据，不在场景脚本中重复硬编码。
9. 提供摄像机旋转、缩放和重置视角的基本操作。

验收：
- 能显示完整飞机；
- 左右发动机位置对称、朝向一致；
- 修改机身长度和翼展能看到预期变化；
- 不使用负缩放；
- 旧主界面仍可运行。

请列出修改文件和手动测试步骤。不要添加飞行动力学或完整建造 UI。
```

### Prompt 4 — 参数化机身细节（舷窗与座位）

```text
在现有 AW-R90 3D 飞机预览上，实现机身长度联动的舷窗和客舱座位生成。

需求：
1. 舷窗按配置中的机身中央段长度和固定间距自动生成。
2. 左右机身两侧均生成舷窗，位置成对对应；驾驶舱窗户独立处理。
3. 机身缩短时移除超出范围的舷窗，机身加长时增加舷窗。
4. 客舱座椅采用固定布局和固定行距，根据有效客舱长度自动计算座位排数。
5. 不支持自由摆放座椅，不加入厨房/卫生间编辑器。
6. 生成的舷窗和座椅必须是飞机实例的子节点，不得修改共享的原始模型资源。
7. 防止参数变化后重复生成、节点累积或旧实例残留。
8. 如果 3D 客舱剖面展示尚未实现，座位可先用简化占位模型。

验收：连续改变机身长度时，舷窗数和座位排数随之更新；没有重叠、残留或报错。提供边界值测试。
```

### Prompt 5 — 飞机设计器 UI

```text
为 AeroWorks 实现 Aircraft Designer 页面，并接入已经存在的 AW-R90 Aircraft Configuration 和 3D Aircraft Preview。

布局：
- 左侧：模块选择与参数输入；
- 中央：可旋转、缩放的 3D 飞机预览；
- 右侧或底部：当前配置摘要和初步性能信息；
- 顶部：型号名称、平台名称、保存状态。

首版可编辑项：
1. Fuselage 预设模块及机身长度、直径；
2. Wing 预设模块及翼展；
3. Engine 预设型号选择。

首版固定项：尾翼、起落架和客舱布局类型。

交互规则：
- 参数变化实时更新数据模型和 3D 预览；
- UI 不直接计算重量或航程，所有计算由专门的性能模块完成；
- 支持恢复默认值、保存设计、另存为新配置；
- 保存配置不能改写组件原始定义；
- 对不合理参数显示提示，但允许保存设计草稿。

视觉风格偏真实、专业、工业设计软件风格，但优先确保可用性和清晰度。

验收：修改机身长度、翼展和发动机型号后，3D 预览和配置数据同步；切换页面再返回时数据不丢失；主界面其余导航正常。
```

### Prompt 6 — 工程导向的简化性能计算

```text
为 AeroWorks 建立独立的 Aircraft Performance Calculator。

不要在 UI 脚本中写公式。所有公式集中在 scripts/aircraft/performance/，每个公式和假设都写明注释，并使用虚构的游戏平衡参数，不得把示例结果描述为真实飞机性能。

首版需要计算或估算：
- Operating Empty Weight；
- Payload；
- Maximum Takeoff Weight 的游戏约束值；
- Fuel Capacity（由设计参数估算）；
- Fuel Flow（综合考虑发动机型号、飞机重量和巡航速度）；
- Design Range；
- Manufacturing Cost；
- Estimated Operating Cost。

航程报告支持三个模式：
1. Maximum Passenger Range；
2. Standard Reference Payload Range（默认）；
3. Maximum Range Configuration。

燃油容量不能只用翼展一个参数直接决定。使用简化的可用容积/燃油配置游戏参数，并在文档中说明简化假设。

对于数值越高越好的指标和数值越低越好的指标，要定义统一的差异符号规则。

验收：
- 相同输入得到稳定结果；
- 改变发动机、机身长度、翼展和载荷会合理影响相关指标；
- 不允许出现明显违反约束的结果；
- 提供至少一组自动化计算测试或可重复测试用例；
- 报告显示默认 Standard Reference Payload Range。
```

### Prompt 7 — 工程验证系统

```text
在 Aircraft Performance Calculator 基础上实现 Engineering Validation。

验证结果分三级：
- Normal：正常；
- Warning：存在性能、重量或效率方面的问题，但可以继续保存和研发；
- Critical：存在关键设计约束问题，允许保存草稿，但不能通过最终生产准入。

要求：
1. 每条警告说明触发原因、相关参数和建议检查方向。
2. 不允许只显示颜色而没有文字解释。
3. 验证规则放在独立模块，不散落在 UI 中。
4. 测试不同飞机配置时，结果应可重复。
5. 不宣称这是现实适航认证或真实工程批准。

提供测试用例：正常配置、超重配置、发动机推力不足配置、参数超出允许范围配置。
```

### Prompt 8 — 性能测试记录与批次性能指标书（后续阶段）

```text
实现 AeroWorks 的预测、实测、声明和批次历史数据结构。先完成数据模型与最小界面，不要一次性开发整个研发管理系统。

核心数据：
- PredictedPerformance：设计模拟值；
- MeasuredPerformance：测试获得的实测值；
- DeclaredPerformance：玩家对外公布的数值；
- TestStatus：未测试、进行中、通过、失败；
- BatchSpecificationSnapshot：交付批次冻结的性能指标书快照。

规则：
1. 测试完成的指标显示 Predicted、Measured、差异百分比。
2. 未测试指标不显示差异，保留 Predicted 并标注 Estimated。
3. 指标书默认值：已测试项目优先填 Measured；未测试项目填 Predicted 并标注 Estimated。
4. 玩家可以逐项修改 Declared，但不能覆盖 Predicted 或 Measured。
5. 每批交付时冻结一份不可变的指标书快照。
6. 后续新测试结果只影响未来批次，不能修改历史批次声明。
7. 虚标惩罚应大于反向虚标；惩罚取决于差异幅度和指标重要性。
8. 未来航线运营数据要能关联到具体交付批次。

验收：创建两个批次，修改第二批声明，不得影响第一批历史快照；未测试指标不显示差异；测试完成后差异计算正确。
```

### Prompt 9 — 单次任务通用模板

以后给 Codex 开发任何新功能，都可以使用这个模板：

```text
请在 AeroWorks 项目中实现以下单一功能：

【本次目标】
[写清楚一个功能，不要写整个系统]

【现有背景】
先阅读根目录 AGENTS.md、相关设计文档和当前代码。

【必须保留】
- 不破坏当前能够运行的主场景；
- 不擅自移动、重命名或删除已有文件；
- 不覆盖与本任务无关的代码；
- 遵守 Godot 4.8 与 GDScript；
- 使用 Tab 缩进；
- 保持数据、UI、3D 场景和计算逻辑分离。

【实现要求】
[列出 3–7 条具体行为]

【验收标准】
[列出可以实际检查的结果]

【执行流程】
1. 先检查并汇报相关现有文件。
2. 给出拟新增/修改文件清单。
3. 实施最小必要改动。
4. 检查 GDScript 语法和资源引用。
5. 如 Godot 命令行可用，运行 headless 检查；不可用则明确说明。
6. 提供我在 Godot 编辑器中需要执行的手动验收步骤。
7. 汇报修改文件、验证结果、未完成内容和风险。

不要顺手实现其他系统。完成本次目标后停止，等待我检查。
```

---

## 7. Windows PowerShell 建立 MVP 目录的命令（可选）

如果你想自己先创建目录，可以在项目根目录打开 PowerShell，执行以下命令。它只创建目录，不会删除或覆盖文件。

```powershell
$dirs = @(
  "assets/aircraft/aw_r_platform/fuselage",
  "assets/aircraft/aw_r_platform/wing",
  "assets/aircraft/aw_r_platform/engines",
  "assets/materials",
  "assets/textures",
  "data/aircraft/platforms",
  "data/aircraft/variants",
  "data/components/fuselages",
  "data/components/wings",
  "data/components/engines",
  "scenes/main",
  "scenes/ui/dashboard",
  "scenes/ui/aircraft_designer",
  "scenes/aircraft/aircraft_preview",
  "scenes/aircraft/components",
  "scripts/core",
  "scripts/aircraft/designer",
  "scripts/aircraft/geometry",
  "scripts/aircraft/performance",
  "scripts/aircraft/validation",
  "scripts/ui",
  "resources/aircraft",
  "resources/components",
  "docs/game_design",
  "docs/technical_design",
  "tests/unit",
  "tests/integration"
)

foreach ($dir in $dirs) {
  New-Item -ItemType Directory -Force -Path $dir | Out-Null
}

Write-Host "AeroWorks MVP directories are ready. Existing files were not changed."
```

---

## 8. 当前建议立即执行的步骤

1. 在 Codex 中打开实际 AeroWorks 项目根目录（包含 `project.godot`）。
2. 将本文档放入项目根目录，建议命名为 `AeroWorks_Folder_Structure_and_Codex_Prompts.md`。
3. 将本文档第 5 节内容保存为根目录 `AGENTS.md`。
4. **先执行 Prompt 0（只读审计）。**
5. 检查 Codex 的审计报告，确认它识别了现有主场景和脚本。
6. 再执行 Prompt 1 建立目录与项目约定。
7. 之后按 Prompt 2、3、4……逐步开发；每一步都在 Godot 中运行并验收。

**首个真正的功能里程碑不是做完整飞机，而是：能够从数据配置生成一架 3D AW-R90，并通过参数修改机身长度和翼展，同时保持发动机安装位置规则正确。**
