---
name: m3e-canvas-designer
description: "【界面草图设计工具】拖拽组件画App界面原型，一键生成AI写代码提示词。用户说'画界面'、'设计UI'、'做个原型'、'Material Design风格页面'、'生成前端提示词'时用。拖按钮/卡片/导航栏排版，连多页面跳转，导出中文描述给Cursor/Claude Code直接生成代码。做H5页面、安卓APP界面、小程序UI设计时用。"
---

# m3e-canvas-designer

使用 m3e-canvas 画 Material 3 Expressive 风格的界面草图，生成 AI 编程提示词。

## 两种使用方式

### 方式一：在线版（推荐，不用装东西）

直接打开浏览器访问：
```
https://lnkiai.github.io/m3e-canvas/
```

无需安装、无需登录、数据存在浏览器本地，打开就能用。

### 方式二：本地运行

项目源码可放在任意目录，也可以直接从上游仓库获取：

```bash
git clone https://github.com/lnkiai/m3e-canvas.git
cd m3e-canvas
npm install
npm run dev
```
然后浏览器打开 http://localhost:3000

> 来源说明：本技能参考/使用 lnkiai/m3e-canvas（MIT）。本仓库只提供使用说明，不打包其源码；相关版权归原作者，二次分发请保留上游许可证。

## 工具能做什么

1. **拖拽画界面** — 从组件面板拖按钮、FAB、卡片、导航栏、标签页、列表、弹窗等 Material 3 组件到手机或桌面画布上，自动对齐 4dp 网格
2. **多页面流程** — 添加多个屏幕，给按钮/导航设置跳转目标和转场动画，预览整个 App 流程
3. **一键换主题** — 7 套配色方案或自定义种子色，支持明暗主题、圆角风格、字体切换
4. **导出提示词** — 把整个设计导出成中文描述，直接复制给 Cursor / Claude Code / Gemini 等 AI 编程工具生成代码
5. **AI 辅助** — 可选接 OpenAI / Claude / Gemini / DeepSeek API，用一句话让 AI 帮你起草设计

## 常用快捷键

| 按键 | 功能 |
|------|------|
| V / H | 选择 / 手型工具 |
| Ctrl+滚轮 | 缩放 |
| Ctrl+Z / Ctrl+Shift+Z | 撤销 / 重做 |
| Ctrl+C / Ctrl+V | 复制粘贴组件 |
| Ctrl+D | 复制组件 |
| Ctrl+G / Ctrl+Shift+G | 组合 / 取消组合 |
| Delete | 删除选中 |
| P | 预览模式 |

## 典型工作流

1. 打开 m3e-canvas（在线版或本地）
2. 从左边组件面板拖需要的 UI 组件到画布
3. 双击组件修改文字、颜色、大小等属性
4. 添加多个屏幕，给按钮设置点击跳转
5. 选好主题配色
6. 点击导出提示词，复制中文描述
7. 把提示词粘贴给 AI 编程工具（Cursor / Claude Code 等），直接生成代码

## 适用场景

- 快速画 App 界面原型，不用写代码
- 设计 Material Design 3 风格的 H5 页面
- 给 AI 编程工具准备精确的界面描述
- 多页面交互流程预览
