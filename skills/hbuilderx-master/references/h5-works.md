# H5 作品开发（h5-works）

## 目录

- [1. H5 作品是什么](#1-h5-作品是什么)
- [2. 页面适配](#2-页面适配)
- [3. 动画实现](#3-动画实现)
- [4. 交互设计](#4-交互设计)
- [5. 音乐与音效](#5-音乐与音效)
- [6. 翻页与场景切换](#6-翻页与场景切换)
- [7. 性能与发布](#7-性能与发布)

---

## 1. H5 作品是什么

H5 作品指在手机浏览器/微信里打开的互动网页：营销活动页、邀请函、贺卡、宣传页、全景页、快闪广告等。核心特征：**竖屏、全屏、动效丰富、交互强、有音乐**。

**典型结构**：
```
index.html
css/style.css
js/main.js
static/        # 图片、音频、字体
```

**开发思路**：先用"页面/场景"划分内容 → 每场景做布局 → 加动画 → 加交互（点击/滑动）→ 加音乐 → 适配手机 → 测试发布。

## 2. 页面适配

**视口设置（必须）**：
```html
<meta name="viewport" content="width=device-width, initial-scale=1.0, user-scalable=no">
```

**单位选择**：
- 设计稿一般 750 宽，用 `rem` 或 vw 自适应：
```css
html { font-size: calc(100vw / 7.5); }  /* 750 设计稿，1rem = 100px 的 1/7.5 */
/* 或直接用 vw：100px → 13.333vw */
```
- 固定尺寸用 px；自适应用 rem/vw/百分比

**全屏布局**：
```css
html, body { height: 100%; margin: 0; overflow: hidden; }
.page { position: absolute; top: 0; left: 0; width: 100%; height: 100%; }
```

**安全区**：微信内置浏览器顶部/底部有 UI，内容留 15-20px 安全边距，重要按钮别贴边。

**易错点**：不写 viewport 会导致页面像电脑网页；用 px 写死宽度在小屏溢出。

## 3. 动画实现

**CSS 动画（推荐，性能好）**：
```css
.fade-in { animation: fadeIn 1s ease forwards; }
@keyframes fadeIn {
  from { opacity: 0; transform: translateY(20px); }
  to   { opacity: 1; transform: translateY(0); }
}
```

**常用动画类型**：
- 淡入淡出：`opacity`
- 上下浮动（装饰元素）：`translateY` 往复
- 缩放进入：`scale(0)→scale(1)`
- 文字逐字出现：`letter-spacing` + opacity，或用 JS 逐字定时
- 背景缓慢移动（视差）：背景 `transform` 位移

**动画触发方式**：
- 页面加载自动播：CSS animation 直接写
- 滚动/点击后播：JS 给元素加类名再播
```js
el.classList.add('fade-in')   // 加类触发动画
```

**JS 动画（复杂路径）**：用 CSS `transition` 改属性，或 Web Animations API（`el.animate()`）；少用 setInterval 逐帧，卡且耗电。

**易错点**：动画元素多时用 `transform` 和 `opacity`（GPU 加速），别动画 `left/top/width`（卡顿）；动画时长统一 0.5-1s，太多元素同时动显乱。

## 4. 交互设计

**点击反馈（必须有）**：
```js
el.addEventListener('click', () => {
  // 视觉反馈
  el.classList.add('pressed')
  setTimeout(() => el.classList.remove('pressed'), 200)
})
```
```css
.pressed { transform: scale(0.95); opacity: 0.8; transition: 0.1s; }
```

**常用交互**：
- 弹窗/详情：点击按钮 → 显示遮罩层 + 内容框
- 表单/留资：输入框 + 提交按钮 → 校验 → 提示
- 双指缩放/旋转（全景类）：用 CSS 3D transform + 触摸事件（touchstart/touchmove）计算旋转角
- 触摸滑动切换：touch 事件监听滑动距离，超阈值切页

**防误触**：`touch-action: manipulation` 去掉 300ms 点击延迟；按钮加 `user-select: none`。

**易错点**：click 在手机上有时不触发（用 touchend 或指针事件）；遮罩层忘记阻止滚动（`overflow:hidden` 到 body）。

## 5. 音乐与音效

**背景音乐**：
```html
<audio id="bgm" src="static/bgm.mp3" loop></audio>
```
```js
// 微信/手机浏览器需用户点击后才能播放（自动播放被限制）
document.addEventListener('click', () => {
  const bgm = document.getElementById('bgm')
  if (bgm.paused) bgm.play().catch(() => {})
}, { once: true })
```

**音效反馈**（点击声、翻页声）：多个短 `audio` 元素或复用单个，点击时 `play()` + 重置 `currentTime = 0`。

**易错点**：不处理用户手势就 play() 会被浏览器拦截（报 NotAllowedError）；音乐循环衔接生硬可用 `loop` 属性（前提音频本身是无缝的）。

## 6. 翻页与场景切换

**整页滑动翻页**（单页一个场景）：
```js
let cur = 0
const pages = document.querySelectorAll('.page')
function go(n) {
  cur = Math.max(0, Math.min(pages.length - 1, n))
  pages.forEach((p, i) => { p.style.transform = `translateY(${(i - cur) * 100}%)` })
}
// 监听触摸滑动或点击按钮调用 go(cur + 1)
```

**滚动翻页（长页面）**：普通 `overflow-y: auto` 滚动即可，注意每个板块加 `scroll-margin` 或锚点跳转。

**易错点**：翻页动画用 transition 过渡 `transform`；滑动阈值判断要防抖（一次滑动只翻一页）；最后一页别继续下翻。

## 7. 性能与发布

**性能要点**：
- 图片压缩后再用（单图 ≤ 300KB 最佳），懒加载：`<img loading="lazy">`
- 音频转 mp3（兼容最好），别用超大 wav
- 动画用 transform/opacity，避免大量 DOM 操作
- 真机测试：低端安卓不卡才算合格

**发布方式**：
- 本地交付：双击 index.html 打开（注意音频路径用相对路径）
- 网页发布：HBuilder X 发行 → 网站-H5 → 生成 unpackage 目录 → 上传到服务器/静态托管
- 打包成 App：见 `packaging.md`；包装成 APK 分发可用 apk-packaging 技能

**易错点**：相对路径写错导致图片/音乐加载失败（检查 static/ 引用）；发布前真机测一遍所有交互和音乐。
