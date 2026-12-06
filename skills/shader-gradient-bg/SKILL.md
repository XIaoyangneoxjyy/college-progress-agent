---
name: shader-gradient-bg
description: "【动态渐变背景】做炫酷的流动渐变背景、动态极光背景、Mesh渐变、shader渐变效果。用户说'渐变背景'、'动态渐变'、'极光背景'、'Mesh渐变'、'炫酷首页背景'、'流动渐变'、'多彩渐变动画'时用。支持多色流动、鼠标交互、自动动画、玻璃拟态搭配。做H5活动页、APP登录页、官网首屏、炫酷卡片背景、渐变按钮时用。"
---

# shader-gradient-bg

做炫酷的**动态渐变背景**——多色流动、极光效果、Mesh渐变，跟液态玻璃搭配效果炸裂。

## 纯 CSS 实现（最常用）

### 基础流动渐变
```css
.gradient-bg {
  background: linear-gradient(-45deg, #ee7752, #e73c7e, #23a6d5, #23d5ab);
  background-size: 400% 400%;
  animation: gradient 15s ease infinite;
}

@keyframes gradient {
  0% { background-position: 0% 50%; }
  50% { background-position: 100% 50%; }
  100% { background-position: 0% 50%; }
}
```

### 极光效果（径向渐变多层）
```css
.aurora-bg {
  background: #0f0c29;
  background: radial-gradient(at 20% 30%, #ff6b6b 0%, transparent 50%),
              radial-gradient(at 80% 20%, #a855f7 0%, transparent 50%),
              radial-gradient(at 60% 80%, #06b6d4 0%, transparent 50%),
              radial-gradient(at 30% 70%, #f472b6 0%, transparent 50%);
}
```

### Mesh 渐变动画
```css
.mesh-bg {
  background: linear-gradient(135deg, #667eea 0%, #764ba2 50%, #f093fb 100%);
  background-size: 200% 200%;
  animation: mesh 8s ease infinite;
}

@keyframes mesh {
  0%, 100% { background-position: 0% 50%; }
  50% { background-position: 100% 50%; }
}
```

## 鼠标跟随交互

```js
const bg = document.querySelector('.gradient-bg')
document.addEventListener('mousemove', (e) => {
  const x = (e.clientX / window.innerWidth) * 100
  const y = (e.clientY / window.innerHeight) * 100
  bg.style.background = `radial-gradient(circle at ${x}% ${y}%, #a855f7, #667eea, #f093fb)`
})
```

## 常用配色方案

### 梦幻紫粉
```css
background: linear-gradient(135deg, #667eea 0%, #764ba2 50%, #f093fb 100%);
```

### 极光蓝绿
```css
background: linear-gradient(135deg, #0ea5e9 0%, #06b6d4 50%, #10b981 100%);
```

### 夕阳橙粉
```css
background: linear-gradient(135deg, #f97316 0%, #ec4899 50%, #8b5cf6 100%);
```

### 暗夜霓虹
```css
background: radial-gradient(at 30% 20%, #ec4899 0%, transparent 50%),
            radial-gradient(at 70% 60%, #8b5cf6 0%, transparent 50%),
            radial-gradient(at 50% 90%, #06b6d4 0%, #0f172a 70%);
```

### 莫兰迪柔和
```css
background: linear-gradient(135deg, #a8e6cf 0%, #ffd3b6 50%, #ffaaa5 100%);
```

## 跟液态玻璃搭配（经典组合）

```html
<div class="gradient-bg">
  <div class="glass-card">
    <h1>欢迎使用</h1>
    <p>玻璃卡片放在渐变背景上</p>
  </div>
</div>
```

```css
.gradient-bg {
  min-height: 100vh;
  background: linear-gradient(-45deg, #ee7752, #e73c7e, #23a6d5, #23d5ab);
  background-size: 400% 400%;
  animation: gradient 15s ease infinite;
  display: grid;
  place-items: center;
}

.glass-card {
  padding: 40px;
  border-radius: 28px;
  background: rgba(255, 255, 255, 0.15);
  backdrop-filter: blur(20px) saturate(180%);
  border: 1px solid rgba(255, 255, 255, 0.25);
  color: white;
}
```

## 注意事项

1. **动画时长**：8-15 秒比较舒服，太快会晕
2. **性能**：background-size 400% 的动画 GPU 加速，手机也能跑
3. **文字可读性**：渐变背景上放文字要加白色半透明卡片或阴影
4. **深色背景更出效果**：深色底 + 亮色渐变 = 炫酷
5. **透明度**：玻璃卡片放在渐变上效果最好，纯色背景看不出玻璃质感

## 适用场景

- H5 活动页开场
- APP 登录/注册页
- 官网首屏 hero 区
- 个人主页背景
- 弹窗/卡片背景
- 按钮/标签渐变
