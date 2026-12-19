# AeroWorks: Aircraft Tycoon

一款以飞机制造公司经营为主题的 Godot 4.8 项目。规划中的玩法围绕飞机设计、部件制造、研发、合同与财务展开；当前仓库包含一个可运行的早期界面原型，以及按目标架构搭好的目录骨架。

## 当前状态

- 已配置 Godot 项目（Forward Plus，Windows 使用 D3D12 渲染驱动，Jolt Physics）。
- 已实现基础主界面：公司导航、现金与周数显示、按周推进按钮。
- 已建立飞机设计、场景、脚本、数据、资源、文档和测试的目录结构。
- 飞机设计、工厂、研发、合同与财务页面目前仍是占位内容，尚未形成完整玩法。

## 运行方式

1. 使用 Godot 4.8 打开根目录下的 `project.godot`。
2. 按 `F5` 运行项目；默认主场景已在项目设置中指定。
3. 如使用 Godot 命令行，可在项目根目录执行：

   ```powershell
   godot --headless --path . --editor --quit
   godot --headless --path . --quit
   ```

## 目录结构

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

空目录通过 `.gitkeep` 保留在版本控制中。已有原型场景 `scenes/ui/main.tscn` 与脚本 `scripts/main.gd` 保持原位，尚未迁移到新目录。

## 领域约定

- `assets/`：模型、贴图、材质等美术资产。
- `data/`：飞机平台、变型和部件的可调参数与目录数据。
- `scenes/`：可实例化的 Godot 场景，按主场景、界面和飞机相关场景分类。
- `scripts/`：GDScript 代码，按核心、飞机系统、验证逻辑和界面分类。
- `resources/`：可在 Godot 中直接引用的自定义资源。
- `docs/`：玩法设计与技术设计文档。
- `tests/`：单元测试与集成测试。

更具体的开发规范和改动边界见 [AGENTS.md](AGENTS.md)。
