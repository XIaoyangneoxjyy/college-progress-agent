---
name: liquid-glass-ui
description: "【液态玻璃UI效果】做苹果iOS26那种液态玻璃、毛玻璃、Q弹质感的UI界面。用户说'液态玻璃效果'、'毛玻璃卡片'、'玻璃质感按钮'、'iOS26风格UI'、'玻璃拟态'、'Q弹玻璃效果'时用。支持半透明折射、边缘高光、鼠标跟随变形、背景模糊、卡片悬浮效果。做H5活动页、APP首页、炫酷官网、玻璃质感按钮/卡片/导航栏时用。"
---

# liquid-glass-ui

做苹果 iOS 26 那种**液态玻璃** UI 效果——半透明、有折射、边缘有高光、鼠标靠近会变形的玻璃质感。

## 纯 CSS 实现（最常用，不依赖库）

```css
.glass-card {
  background: rgba(255, 255, 255, 0.1);
  backdrop-filter: blur(20px) saturate(180%);
  -webkit-backdrop-filter: blur(20px) saturate(180%);
  border: 1px solid rgba(255, 255, 255, 0.2);
  border-radius: 24px;
  box-shadow: 0 8px 32px rgba(0, 0, 0, 0.1);
}
```

## 完整液态玻璃效果（带折射变形）

需要配合 SVG displacement filter：

```css
.glass {
  background: linear-gradient(135deg, rgba(255,255,255,0.15), rgba(255,255,255,0.05));
  backdrop-filter: blur(24px) saturate(200%);
  border: 1px solid rgba(255,255,255,0.25);
  border-radius: 28px;
  position: relative;
  overflow: hidden;
}

/* 顶部高光 */
.glass::before {
  content: '';
  position: absolute;
  top: 0; left: 0; right: 0;
  height: 1px;
  background: linear-gradient(90deg, transparent, rgba(255,255,255,0.6), transparent);
}

/* 底部反光 */
.glass::after {
  content: '';
  position: absolute;
  bottom: 0; left: 10%; right: 10%;
  height: 40%;
  background: radial-gradient(ellipse at center bottom, rgba(255,255,255,0.1), transparent);
  pointer-events: none;
}
```

## 鼠标跟随 Q 弹效果

```css
.glass-card {
  transition: transform 0.3s cubic-bezier(0.34, 1.56, 0.64, 1);
}
.glass-card:hover {
  transform: scale(1.03) translateY(-4px);
  transition: transform 0.2s cubic-bezier(0.34, 1.56, 0.64, 1);
}
```

JS 做鼠标位置高光：
```js
card.addEventListener('mousemove', (e) => {
  const rect = card.getBoundingClientRect()
  const x = e.clientX - rect.left
  const y = e.clientY - rect.top
  card.style.background = `radial-gradient(600px circle at ${x}px ${y}px, rgba(255,255,255,0.15), transparent 40%)`
})
```

## 常用组件效果

### 玻璃按钮
```css
.glass-btn {
  padding: 12px 28px;
  border-radius: 100px;
  background: rgba(255, 255, 255, 0.15);
  backdrop-filter: blur(10px);
  border: 1px solid rgba(255, 255, 255, 0.3);
  color: white;
  font-weight: 600;
}
```

### 玻璃导航栏
```css
.glass-nav {
  position: fixed;
  top: 0; left: 0; right: 0;
  height: 60px;
  background: rgba(255, 255, 255, 0.08);
  backdrop-filter: blur(20px) saturate(180%);
  border-bottom: 1px solid rgba(255, 255, 255, 0.1);
}
```

### 玻璃输入框
```css
.glass-input {
  background: rgba(255, 255, 255, 0.1);
  border: 1px solid rgba(255, 255, 255, 0.2);
  border-radius: 16px;
  backdrop-filter: blur(10px);
  color: white;
}
```

## 注意事项

1. **背景要有内容**：液态玻璃效果需要下面有图片/渐变/视频才好看，纯色背景看不出效果
2. **饱和度要拉高**：`saturate(180%)` 以上，不然玻璃会发灰
3. **圆角要大**：20-32px，小圆角不像玻璃
4. **浏览器兼容**：backdrop-filter 需要加 `-webkit-` 前缀（Safari）
5. **深色模式**：深色背景用白色半透明，浅色背景用黑色半透明

## 适用场景

- H5 活动页开场
- APP 首页卡片
- 登录页/注册页
- 炫酷官网首屏
- 弹窗/模态框
- 悬浮通知栏
