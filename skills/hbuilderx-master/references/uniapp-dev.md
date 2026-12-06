# uni-app 跨端开发（uniapp-dev）

## 目录

- [1. 核心概念](#1-核心概念)
- [2. 页面与路由](#2-页面与路由)
- [3. 条件编译](#3-条件编译)
- [4. 常用 API](#4-常用-api)
- [5. 生命周期](#5-生命周期)
- [6. 样式与适配](#6-样式与适配)

---

## 1. 核心概念

uni-app 基于 Vue 语法，一套代码编译到 H5、小程序、App。关键配置文件：

- **manifest.json**：应用配置（应用名称、appid、图标、权限、App 打包参数）
- **pages.json**：页面路由、tabBar、导航栏样式、分包
- **App.vue**：应用生命周期（onLaunch 等）+ 全局样式
- **main.js**：创建 Vue 实例、挂载全局组件

**约定**：
- 每个页面是一个 `.vue` 文件，放在 `pages/` 下，必须在 pages.json 注册
- 页面路径用 `pages/xxx/xxx`，首页为 pages.json 里第一项
- 组件用 `<template><script><style>` 三段式（Vue 标准）

## 2. 页面与路由

**pages.json 页面注册**：
```json
{
  "pages": [
    { "path": "pages/index/index", "style": { "navigationBarTitleText": "首页" } },
    { "path": "pages/about/about", "style": {} }
  ],
  "globalStyle": { "navigationBarTextStyle": "black", "backgroundColor": "#fff" }
}
```

**跳转 API**（统一跨端）：
```js
// 跳转新页面（带参）
uni.navigateTo({ url: '/pages/detail/detail?id=1&name=xx' })
// 页面内接收参数
onLoad(options) { console.log(options.id) }

// 关闭当前页返回
uni.navigateBack()
// 切换 tabBar 页面
uni.switchTab({ url: '/pages/index/index' })
```

**易错点**：navigateTo 跳 tabBar 页面会失败，必须用 switchTab；url 路径必须以 `/` 开头。

## 3. 条件编译

不同平台写不同代码，用注释包裹：

```html
<!-- #ifdef H5 -->
<div>只在 H5 显示的板块</div>
<!-- #endif -->

<!-- #ifdef MP-WEIXIN -->
<view>只在微信小程序显示</view>
<!-- #endif -->

<!-- #ifndef APP-PLUS -->
<view>除 App 外的平台显示</view>
<!-- #endif -->
```

```js
// #ifdef H5
console.log('只在 H5 执行')
// #endif
```

**平台标识速查**：`H5`（网页）、`APP-PLUS`（App）、`MP-WEIXIN`（微信小程序）、`MP-ALIPAY`（支付宝）、`MP-BAIDU`（百度）、`MP-TOUTIAO`（抖音/头条）。

**易错点**：条件编译注释必须写在正确位置（html 在 template 里、js 在 script 里），且保留注释标记完整性；别在条件块里写依赖某端独有 API 的通用代码。

## 4. 常用 API

**数据请求**：
```js
uni.request({
  url: 'https://api.example.com/data',
  method: 'GET',
  data: { page: 1 },
  success: (res) => { console.log(res.data) }
})
```

**本地存储**：
```js
uni.setStorageSync('key', value)   // 存
const v = uni.getStorageSync('key') // 取
uni.removeStorageSync('key')        // 删
```

**交互反馈**：
```js
uni.showToast({ title: '保存成功', icon: 'success' })
uni.showLoading({ title: '加载中' })
uni.hideLoading()
uni.showModal({ title: '提示', content: '确定删除？', success: (r) => { if (r.confirm) { /* 确认 */ } } })
```

**媒体与设备**：
```js
uni.chooseImage({ count: 1, success: (res) => { console.log(res.tempFilePaths) } })
uni.playBackgroundAudio 或 audio 组件（播放音乐）
uni.vibrateShort()      // 短震动（交互反馈）
uni.getSystemInfoSync() // 设备信息：屏幕宽高、机型
```

**注意**：涉及权限（相机、录音）先在 manifest.json 配置权限声明，App 端首次使用会弹授权框。

## 5. 生命周期

**页面级**（vue 页面）：
```js
export default {
  data() { return {} },
  onLoad(options) { },   // 页面加载（可拿参数）
  onShow() { },          // 页面显示（每次进入都触发）
  onReady() { },         // 页面渲染完成
  onHide() { },          // 页面隐藏
  onUnload() { }         // 页面卸载
}
```

**应用级**（App.vue）：
```js
export default {
  onLaunch() { },   // 应用启动
  onShow() { },     // 应用切前台
  onHide() { }      // 应用切后台
}
```

**易错点**：onLoad 只触发一次，onShow 每次进页面都触发；从 B 页返回 A 页时，A 页走 onShow 不走 onLoad，数据刷新放 onShow。

## 6. 样式与适配

- 单位用 `rpx`：750rpx = 屏幕宽度，自动适配各机型（类似小程序），比 px 省心
- 全局样式变量放 `uni.scss`，页面内可直接用
- 通用布局：flex 布局最稳（`display:flex; justify-content:center; align-items:center`）
- 图片适配：`mode="widthFix"` 保持比例，`lazy-load` 懒加载

**示例：rpx 与 px 换算**：设计稿 375 宽，1px = 2rpx（750/375）。

**易错点**：H5 端 px 正常，小程序/App 端推荐 rpx；固定高度用 px 小心不同机型差异，多用 flex 和 rpx 自适应。

---

**完整文档**：uni-app 官方文档 `https://uniapp.dcloud.net.cn/`（API 大全、组件列表、示例代码），回答具体 API 时引导用户查对应页面，不凭记忆编参数。
