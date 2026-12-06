# 工程转换（convert）

## 目录

- [1. 三条路线怎么选](#1-三条路线怎么选)
- [2. 路线 A：鸿蒙内置智能体改造（推荐）](#2-路线-a鸿蒙内置智能体改造推荐)
- [3. 路线 B：DevEco Studio 历史工程迁移](#3-路线-bdeveco-studio-历史工程迁移)
- [4. 路线 C：XML UI 生成工具](#4-路线-cxml-ui-生成工具)
- [5. 转换后的工程结构](#5-转换后的工程结构)

---

## 1. 三条路线怎么选

| 路线 | 适用 | 产出 | 说明 |
|---|---|---|---|
| A 智能体改造 | 有完整安卓源码工程，想快速出鸿蒙骨架 | 鸿蒙工程（ArkTS + Stage） | 最省事，AI 批量转换+人工复核 |
| B 历史工程迁移 | 已有旧版鸿蒙/OpenHarmony 工程（gradle 结构） | 升级为 hvigor 工程 | 用于旧鸿蒙工程升级，不是安卓专用 |
| C UI 生成工具 | 想把安卓 XML 布局转 ArkUI | ArkUI 声明式代码 | 辅助手段，配合 A/B 使用 |

**单机轻量应用首选路线 A**，C 作为 UI 部分补充。

## 2. 路线 A：鸿蒙内置智能体改造（推荐）

**前置**：环境已配好（见 `env-setup.md`），安卓源码工程在本地。

**步骤**：
1. 打开 CodeArts 智能体客户端 → 打开一个空文件夹作为项目目录 → 登录
2. 聊天输入框下方选择"自定义 > 鸿蒙开发"，切换到鸿蒙开发智能体模式
3. 输入迁移指令，例如：
   ```
   请帮我把 D:\projects\mytimer（安卓番茄钟应用）改造成 HarmonyOS 应用
   ```
4. 按智能体引导交互（回答工程位置、目标 API 版本等问题）
5. 改造完成后，用 DevEco Studio 打开生成的鸿蒙工程
6. 在模拟器上运行验证（见 `build-publish.md`）

**改造后必查**（智能体生成 ≠ 可用）：
- 工程能否打开、能否编译
- UI 是否还原（对照原应用截图逐页核对）
- 业务逻辑是否正确（功能逐项测试）
- 权限声明是否合理（manifest.json / module.json5）

**易错点**：智能体依赖网络与账号；生成结果有概率缺依赖或报错，先让智能体修一轮，再人工查；不要直接拿生成工程就发布。

## 3. 路线 B：DevEco Studio 历史工程迁移

适用于已有的旧版鸿蒙工程（API 9 或更早 / gradle 结构）升级到 NEXT：

1. DevEco Studio 打开旧工程 → 工具提供"迁移历史工程"能力（项目迁移向导）
2. 按向导选择目标 API 版本，工具自动把 gradle 工程适配为 hvigor 工程
3. 工程结构变化后，底部 Terminal 执行 `npm install` 安装依赖
4. 构建验证：Build → Build Hap(s)/App(s) → Build Hap(s)

**易错点**：仅对**鸿蒙历史工程**有效，不是安卓工程入口；迁移后依赖（ohpm 包）需重新安装。

## 4. 路线 C：XML UI 生成工具

把安卓 XML 布局页面转为 ArkUI 声明式代码（辅助 UI 还原）：

1. DevEco Studio → 工具 → 应用 UI 生成（AI 智能辅助编程）
2. 配置 SDK path（等于或高于目标版本）、Git Bash path
3. 选择要转换的 XML 页面 → 导入 → 生成
4. 生成的 ArkUI 代码复制进对应页面组件，人工调整布局细节

**易错点**：生成结果只覆盖 XML 静态结构，点击事件、动态数据绑定仍需手写；复杂自定义 View 生成质量差，直接手写更稳。

## 5. 转换后的工程结构

标准 HarmonyOS NEXT 工程（Stage 模型）：

```
app/
├── AppScope/            # 应用级配置（app.json5）
├── entry/               # 入口模块
│   ├── src/main/
│   │   ├── ets/
│   │   │   ├── entryability/   # UIAbility（页面入口）
│   │   │   ├── pages/          # ArkUI 页面（.ets）
│   │   │   └── ...
│   │   ├── resources/          # 资源（图片、字符串、颜色）
│   │   └── module.json5       # 模块配置（权限、Ability 声明）
│   └── build-profile.json5
├── oh-package.json5     # 依赖（ohpm 包）
├── build-profile.json5  # 构建配置
└── hvigorfile.ts        # 构建脚本
```

**与原安卓工程对应关系**：gradle 文件 → hvigorfile.ts / build-profile.json5；res 资源 → resources/；src/main/java → src/main/ets；AndroidManifest → module.json5。

**易错点**：页面文件是 .ets（ArkTS 扩展名），不是 .ts/.vue；所有页面要在 main_pages.json 或路由配置中注册。
