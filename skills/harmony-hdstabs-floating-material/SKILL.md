---
name: harmony-hdstabs-floating-material
description: 在 HarmonyOS ArkUI 中把 HdsTabs 配成悬浮 Dock，并在 barFloatingStyle.systemMaterialEffect 里选择 materialType（ADAPTIVE/IMMERSIVE）与 materialLevel（EXQUISITE/GENTLE/SMOOTH）。用于鸿蒙底部导航、系统材质玻璃、深浅色 Dock、HDS 悬浮栏调参。触发词：HdsTabs、barFloatingStyle、systemMaterialEffect、materialType、materialLevel、鸿蒙悬浮 Dock。
---

# HarmonyOS HdsTabs 悬浮材质

## 先决条件

- DevEco Studio + HarmonyOS SDK，UIDesignKit **API 23 / 6.1.0(23) 或更新**。
- 页面使用 Stage 模型，导入：
  ```ts
  import { HdsTabs, hdsMaterial, BlurStrategy } from '@kit.UIDesignKit';
  ```
- `HdsTabs` 的 `TabContent` 子项数量与 `index` 绑定；`barFloatingStyle` 只在悬浮模式下生效。

## 最小可用配置

```ts
HdsTabs({ index: this.tab }) {
  TabContent() {
    HomePage()
  }.tabBar(this.dockItem(0, '首页', 'home'))

  TabContent() {
    CirclePage()
  }.tabBar(this.dockItem(1, '圈子', 'circle'))

  TabContent() {
    SearchPage()
  }.tabBar(this.dockItem(2, '搜索', 'search'))

  TabContent() {
    MePage()
  }.tabBar(this.dockItem(3, '我的', 'me'))
}
.width('100%')
.height('100%')
.barPosition(BarPosition.End)
.barMode(BarMode.Fixed)
.barOverlap(true)
.barHeight(60)
.barBackgroundColor(this.dark ? '#FF07100D' : '#FFF7FAF5')
.barBackgroundStyle({
  maskColor: this.dark ? '#FF07100D' : '#FFF7FAF5',
  maskHeight: 170
})
.blurStrategy(BlurStrategy.DISABLE)
.scrollable(false)
.animationDuration(380)
.barFloatingStyle({
  barSideMargin: 14,
  barBottomMargin: Math.max(28, 8 + this.bottomInset),
  thermoCtrl: false,
  barOpacity: 1,
  lightColor: this.dark ? '#00000000' : '#33FFFFFF',
  systemMaterialEffect: {
    materialType: this.dark
      ? hdsMaterial.MaterialType.ADAPTIVE
      : hdsMaterial.MaterialType.IMMERSIVE,
    materialLevel: this.dark
      ? hdsMaterial.MaterialLevel.GENTLE
      : hdsMaterial.MaterialLevel.EXQUISITE
  }
})
.onChange((index: number) => {
  this.tab = index;
})
```

完整可复制示例见 `assets/HdsFloatingDock.ets`。

## 材质选择

| 场景 | materialType | materialLevel | 说明 |
|---|---|---|---|
| 浅色、图片多、想要更强玻璃层次 | `IMMERSIVE` | `EXQUISITE` | 本工程浅色配方；高光更完整，深色图片上可能偏冷，需真机确认 |
| 深色、图片多、要压住冷蓝边 | `ADAPTIVE` | `GENTLE` | 本工程深色配方，已有真机截图；保留系统材质，降低高光锐度 |
| 低对比背景、性能敏感、要克制 | `ADAPTIVE` | `SMOOTH` | 按枚举语义推断更平，**未做真机对比** |
| 不要系统材质，完全自绘 | `NONE` | 任意或省略 | `materialType` 默认就是 `NONE` |

> 验证状态：`ADAPTIVE + GENTLE` 已在深色真机截图确认；`IMMERSIVE + EXQUISITE` 只完成编译与浅色配方落地，实际观感需真机确认。`IMMERSIVE + GENTLE`、`ADAPTIVE + EXQUISITE`、`SMOOTH`、`MaterialLevel.ADAPTIVE` 均未做真机截图，发布前不要写成“已验证效果”。

约束：

- `materialType` 只有 `NONE / ADAPTIVE / IMMERSIVE`；用户常说的两种是 `ADAPTIVE / IMMERSIVE`。
- `materialLevel` 只有 `EXQUISITE / GENTLE / SMOOTH / ADAPTIVE`；前三个是具体等级，`ADAPTIVE` 表示跟随系统策略。
- `materialType: NONE` 时 `materialLevel` 不会产生材质。
- 默认值：`materialType = NONE`，`materialLevel = ADAPTIVE`；不写 `systemMaterialEffect` 就没有 HDS 材质。

## 配置顺序

1. 先定结构：`barPosition(End)`、`barMode(Fixed)`、`barOverlap(true)`、`barHeight(60)`。
2. 再定底色：`barBackgroundColor` + `barBackgroundStyle`。这一步是压住 HDS 默认浅灰底，不是做玻璃。
3. 再开悬浮：`barFloatingStyle` 里配边距、`lightColor`、`systemMaterialEffect`。
4. 最后处理模糊归属：用 `blurStrategy(BlurStrategy.DISABLE)` 关闭 HDS 整层模糊，让系统材质只做表面，避免“双重模糊 + 竖向光带”。
5. 只要点击切页就 `scrollable(false)`；需要左右滑页再打开。

## 深浅色配方

```ts
const dark = true; // 换成你的主题状态

systemMaterialEffect: {
  materialType: dark
    ? hdsMaterial.MaterialType.ADAPTIVE
    : hdsMaterial.MaterialType.IMMERSIVE,
  materialLevel: dark
    ? hdsMaterial.MaterialLevel.GENTLE
    : hdsMaterial.MaterialLevel.EXQUISITE
}
```

配套：

```ts
barBackgroundColor(dark ? '#FF07100D' : '#FFF7FAF5')
barBackgroundStyle({
  maskColor: dark ? '#FF07100D' : '#FFF7FAF5',
  maskHeight: 170
})
lightColor: dark ? '#00000000' : '#33FFFFFF'
```

## 自定义 Tab 项

- 用 `TabContent().tabBar(this.dockItem(...))` 传入 `@Builder`，不要依赖 HDS 默认图标样式。
- HDS 默认选中底是浅色；自定义选中态要自己画背景，否则白色底会透出来。
- 不要在整个 `HdsTabs` 上再盖一层全屏透明触摸层；点击分发交给 HDS，自己盖层会导致点击穿透或页面误触。
- Dock 选中态建议用 34vp 左右的小胶囊 + 细下划线，不要做整块白色滑块。

## 常见问题

| 现象 | 原因 | 处理 |
|---|---|---|
| Dock 发灰、发白 | 深色下 `lightColor` 还是白色 | 深色设 `lightColor: '#00000000'` |
| Dock 上出现竖向光带、双重模糊 | HDS 整层模糊没关 | `.blurStrategy(BlurStrategy.DISABLE)` |
| 改了 `materialType` 没变化 | 写在了 `barFloatingStyle` 外面，或 API < 23 | 移进 `barFloatingStyle.systemMaterialEffect`，确认 SDK |
| 深色图片上泛蓝边 | `EXQUISITE` 高光过锐 | 深色改 `ADAPTIVE + GENTLE` |
| Dock 贴底、被手势条压住 | `barBottomMargin` 没算安全区 | `Math.max(28, 8 + bottomInset)` |
| 点 Dock 没反应/页面被误触 | 自己盖了全屏触摸层 | 删掉覆盖层，让 HDS 分发 |
| 切页卡顿或闪 | 每次重建 `HdsTabs`，或 `onChange` 里做了重活 | 保持结构稳定，直接改 `tab`；需要页面过渡再用 `this.getUIContext().animateTo` |
| 浅色玻璃太厚 | 把 `barBackgroundColor` 当成了玻璃底 | 底色只用于压住默认灰，材质交给 `systemMaterialEffect` |

## 验收

1. 用 API 23+ 真机编译安装，不用只看 Previewer。
2. 分别在浅色、深色、图片背景上截屏，检查 Dock 边缘、文字对比度和选中态。
3. 逐个点击四个 Tab，确认 `onChange`、页面切换、返回栈正常。
4. 打开/关闭 `scrollable` 验证是否误触左右滑页。
5. 检查底部安全区：手势条、导航条不压 Dock。

## 参考

- API 细节、枚举值、字段默认值：`references/hds-tabs-material.md`
- 可复制示例：`assets/HdsFloatingDock.ets`
