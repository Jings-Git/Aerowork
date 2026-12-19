# AeroWorks 界面本地化

从左侧导航进入“设置”页面。选择语言立即生效并保存。语言菜单使用语言代码作为选项元数据。Autoload `LocalizationManager` 在启动时读取
`user://localization.cfg` 的 `[interface]` 下的 `language`。缺失、不可读或不支持的设置回退到
`en`。调用 `set_language(locale)` 会切换当前会话并返回偏好写入结果。语言文件与设计存档分开。

## 新增文本

- 在 UTF-8 的 `data/localization/ui.csv` 添加一行。简单静态文案优先使用英文原文作为键，例如 `Settings`。动态或长文本使用 `ui.<模块>.<语义>`，
  后两段使用小写 snake_case，例如 `ui.designer.empty_mass`。键名不含译文、语言代码或控件路径。
- 同时填写 `en` 和 `zh_CN`。包含逗号或换行的字段用双引号包围。跨页面复用相同语义的键。
- 固定文案直接给控件赋键，例如 `button.text = "ui.designer.save"`，由 Godot 自动刷新。
  在脚本和场景中引用完整键名，避免拼接。测试按稳定的页面 ID 或控件原始键查找。
- 动态文本先用 `tr("ui.main.week")` 取模板，再调用 `.format({"year": 1, "week": "02"})`。
  各语言的命名占位符一致，顺序可变。数据变化或收到 `NOTIFICATION_TRANSLATION_CHANGED` 时只更新展示。
- 页面和组件 ID、型号、品牌、性能字典键和存档字段不翻译。数值、货币及单位由调用方独立格式化。
  业务逻辑不读取译文或语言来决定状态。

## 新增语言和验证

在 CSV 末尾增加语言列和语言自称键，按列顺序更新管理器的 `LANGUAGES`。
用 Godot 导入后，在项目翻译列表注册生成的 `.translation`。勿手改生成文件。
使用目标机器的系统字体回退检查字形。新增语言后，在设置中切换并重启，复查概览、设计器和状态提示。

```powershell
godot --headless --path . --import
godot --headless --path . --script res://tests/integration/test_translation_catalogue.gd
godot --headless --path . --script res://tests/integration/test_localization.gd
```

第一项测试在源码目录中核对 CSV、导入资源、占位符和字面量引用。第二项使用独立临时文件测试切换、
回退、偏好恢复和飞机数据隔离。测试进程退出码非零表示失败。
