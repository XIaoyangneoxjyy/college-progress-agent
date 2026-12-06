# HdsTabs 悬浮材质 API 参考

来源：HarmonyOS SDK 的 `@hms.hds.hdsBaseComponent.d.ets` 与 `@hms.hds.hdsMaterial.d.ets`；版本门槛均为 **6.1.0(23) / API 23**。

## 1. 入口

```ts
import { HdsTabs, hdsMaterial, BlurStrategy } from '@kit.UIDesignKit';
```

`HdsTabs` 继承通用属性；悬浮样式由 `barFloatingStyle()` 打开，材质由其中的 `systemMaterialEffect` 控制。

## 2. SystemMaterialParams

```ts
export declare interface SystemMaterialParams {
  materialType?: hdsMaterial.MaterialType;
  materialLevel?: hdsMaterial.MaterialLevel;
}
```

| 字段 | 类型 | 默认值 | 说明 |
|---|---|---|---|
| `materialType` | `hdsMaterial.MaterialType` | `NONE` | 材质类型 |
| `materialLevel` | `hdsMaterial.MaterialLevel` | `ADAPTIVE` | 材质等级 |

## 3. MaterialType

| 枚举 | 数值 | SDK 说明 | 使用建议 |
|---|---:|---|---|
| `NONE` | 0 | No material effect | 完全自绘，不要 HDS 材质 |
| `ADAPTIVE` | 100 | Follow system material policy | 跟随系统策略；深色/图片背景优先试它 |
| `IMMERSIVE` | 101 | Immersive material | 更强的沉浸玻璃；浅色、想要高光层次时用 |

没有 `EXQUISITE`、`GENTLE`、`SMOOTH` 这些 `MaterialType`；它们属于 `MaterialLevel`。

## 4. MaterialLevel

| 枚举 | 数值 | SDK 说明 | 使用建议 |
|---|---:|---|---|
| `EXQUISITE` | 0 | Exquisite material effect | 最精细的高光/边缘层次；浅色优先试，需真机对比 |
| `GENTLE` | 1 | Gentle material effect | 更柔和，压低高光；深色图片上更稳，已有真机截图 |
| `SMOOTH` | 2 | Smooth material effect | 更平滑、细节更少；低对比/性能敏感场景，未真机对比 |
| `ADAPTIVE` | 10 | Follow system material level policy | 交给系统决定；不确定时用它 |

## 5. HdsTabsFloatingStyle

```ts
export declare interface HdsTabsFloatingStyle {
  barWidth?: HdsBarWidthRangeOptions;
  barSideMargin?: Length;
  barBottomMargin?: Length;
  gradientMask?: HdsTabsBackgroundStyle;
  miniBar?: HdsTabsMiniBar;
  adaptToHandedness?: boolean;
  lightColor?: ResourceColor;
  systemMaterialEffect?: SystemMaterialParams;
  thermoCtrl?: boolean;
  barOpacity?: number;
}
```

| 字段 | 作用 | 实践值 |
|---|---|---|
| `barSideMargin` | Dock 左右离屏幕边缘 | `14`（vp） |
| `barBottomMargin` | Dock 离底部 | `Math.max(28, 8 + bottomInset)`，必须算手势条 |
| `lightColor` | 系统高光色 | 浅色 `#33FFFFFF`；深色 `#00000000` 关掉白高光 |
| `systemMaterialEffect` | 材质类型/等级 | 见上面的矩阵 |
| `thermoCtrl` | 是否跟随系统温控 | 一般 `false`；长时间高负载再考虑 `true` |
| `barOpacity` | 整条 bar 透明度 | 保持 `1`；用材质和底色做玻璃，不要用它做透明 |
| `adaptToHandedness` | 跟随左右手 | 需要单手模式再开 |
| `miniBar` | 迷你条 | 非必要不要加，容易和 Dock 选中态冲突 |
| `gradientMask` | 底部渐变遮罩 | 内容需要渐隐时用，不要和 `barBackgroundStyle.mask` 重复 |

## 6. 相关 HdsTabs 属性

| 属性 | 作用 | 悬浮 Dock 建议 |
|---|---|---|
| `barPosition(BarPosition.End)` | bar 在底部 | 必须 |
| `barMode(BarMode.Fixed)` | 固定四等分 | 必须 |
| `barOverlap(true)` | bar 覆盖内容 | 必须，才是悬浮 |
| `barHeight(60)` | bar 高度 | 60vp 左右；与自定义 tab 高度一致 |
| `barBackgroundColor(...)` | bar 底色 | 用接近页面底色的不透明色压住 HDS 默认灰 |
| `barBackgroundStyle({ maskColor, maskHeight })` | 底部渐变遮罩 | `maskHeight: 170` 左右，按页面调 |
| `blurStrategy(BlurStrategy.DISABLE)` | 关闭 HDS 整层模糊 | 用系统材质时建议关，避免双重模糊 |
| `scrollable(false)` | 禁止左右滑页 | 只点 Dock 时关 |
| `animationDuration(380)` | 切页动画 | 380ms 左右，跟页面转场一致 |

`BlurStrategy`：

| 枚举 | 数值 | 含义 |
|---|---:|---|
| `ENABLE` | 0 | 开启模糊 |
| `DISABLE` | 1 | 关闭模糊 |
| `ADAPTIVE` | 2 | 跟随系统策略 |

## 7. 推荐配方

### 浅色 + 图片背景

```ts
systemMaterialEffect: {
  materialType: hdsMaterial.MaterialType.IMMERSIVE,
  materialLevel: hdsMaterial.MaterialLevel.EXQUISITE
}
lightColor: '#33FFFFFF'
```

### 深色 + 图片背景

```ts
systemMaterialEffect: {
  materialType: hdsMaterial.MaterialType.ADAPTIVE,
  materialLevel: hdsMaterial.MaterialLevel.GENTLE
}
lightColor: '#00000000'
```

### 低对比 / 克制

```ts
systemMaterialEffect: {
  materialType: hdsMaterial.MaterialType.ADAPTIVE,
  materialLevel: hdsMaterial.MaterialLevel.SMOOTH
}
```

### 完全自绘

```ts
systemMaterialEffect: {
  materialType: hdsMaterial.MaterialType.NONE
}
```

### 7.1 验证状态

| 组合 | 状态 |
|---|---|
| `ADAPTIVE + GENTLE`（深色） | 已有真机截图，可用作基线 |
| `IMMERSIVE + EXQUISITE`（浅色） | 已编译、已落地浅色配方；实际观感需真机截图确认 |
| `IMMERSIVE + GENTLE` | 未做真机对比 |
| `ADAPTIVE + EXQUISITE` | 未做真机对比 |
| `SMOOTH` | 未做真机对比 |
| `MaterialLevel.ADAPTIVE` | 未做真机对比 |

开源发布前建议用 API 23+ 真机逐组截同一页面、同一背景，确认不是“编译通过但观感不可用”。

## 8. 容易踩的坑

1. **材质写在错误位置**  
   `systemMaterialEffect` 必须在 `barFloatingStyle({...})` 内；写在 `HdsTabs` 顶层不会生效。

2. **API 门槛**  
   `barFloatingStyle` 和 `SystemMaterialParams` 都是 API 23 / 6.1.0(23) 起；低版本编译可能通过，但运行无效果。

3. **双重模糊**  
   HDS 自己有整层 blur；如果同时在 `barBackgroundEffect` / `barBackgroundBlurStyle` 和 `systemMaterialEffect` 上叠，容易出现竖向光带。只保留一个模糊来源，通常 `BlurStrategy.DISABLE` + 系统材质表面。

4. **深色发灰**  
   `lightColor` 在深色下如果还是白色，Dock 会发灰发白；深色用全透明 `#00000000`。

5. **白色塑料感**  
   `barBackgroundColor` 不是玻璃底。它只需要接近页面底色、压住 HDS 默认浅灰；真正的透明感来自 `systemMaterialEffect` + 页面内容透出。

6. **点击穿透**  
   不要在 `HdsTabs` 上盖全屏透明 `Column/Row` 自己处理触摸；HDS 自己分发点击。盖层会让页面内容误触，或者 Dock 点不动。

7. **底部安全区**  
   `barBottomMargin` 用 `Math.max(28, 8 + bottomInset)`；只写固定 12/14 会被手势条压住。

8. **`barOpacity` 误解**  
   它控制整条 bar（含内容）的透明度，不是玻璃浓度；调低会让图标文字一起变淡。玻璃浓度用 `materialLevel` 和 `barBackgroundColor` 调。

9. **选中态被 HDS 默认底盖住**  
   自定义 `tabBar` 时，HDS 仍可能画默认选中底；用不透明品牌色小胶囊压住，或把自定义背景设为不透明。不要做整块白色滑块。

10. **热控**  
    `thermoCtrl: true` 会在高负载下降材质；需要稳定视觉就 `false`，但长期游戏/地图场景要单独评估发热。

## 9. 验收清单

- [ ] API 23+ 真机安装
- [ ] 浅色 / 深色 / 图片背景各一张截图
- [ ] 四个 Tab 点击、`onChange`、返回栈
- [ ] 底部手势条不压 Dock
- [ ] 无竖向光带、无双重模糊
- [ ] 深色无冷蓝边、浅色无白色塑料感
- [ ] `scrollable` 开关符合预期
