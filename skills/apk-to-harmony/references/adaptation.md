# 适配改造（adaptation）

## 目录

- [1. 适配全景](#1-适配全景)
- [2. Stage 模型与 Ability](#2-stage-模型与-ability)
- [3. 组件映射表](#3-组件映射表)
- [4. API 替换清单](#4-api-替换清单)
- [5. 权限与隐私](#5-权限与隐私)
- [6. 数据迁移（升级场景）](#6-数据迁移升级场景)
- [7. JS-Bridge 通信](#7-js-bridge-通信)

---

## 1. 适配全景

迁移后必须人工过一遍的四大块（工具只做骨架，这几块决定能不能跑）：

| 块 | 内容 | 工具能做的 | 必须人工的 |
|---|---|---|---|
| 应用模型 | FA → Stage，Activity → UIAbility | 骨架生成 | Ability 划分与生命周期 |
| 语言 | Java/Kotlin → ArkTS | 部分自动转换 | 语法修正、泛型/反射重构 |
| UI | XML → ArkUI 声明式 | UI 生成工具辅助 | 布局还原、交互逻辑 |
| API | Android API → 鸿蒙 Kit API | 无 | 逐项替换（见第 4 节） |

## 2. Stage 模型与 Ability

**核心变化**：HarmonyOS NEXT 只用 Stage 模型，FA 模型废弃；应用运行单元从 Activity 变为 UIAbility。

```ts
// entryability/EntryAbility.ets
import { UIAbility, AbilityConstant, Want } from '@kit.AbilityKit';
import { hilog } from '@kit.PerformanceAnalysisKit';
import { window } from '@kit.ArkUI';

export default class EntryAbility extends UIAbility {
  onCreate(want: Want, launchParam: AbilityConstant.LaunchParam): void {
    hilog.info(0x0000, 'testTag', 'Ability onCreate');
  }
  onWindowStageCreate(windowStage: window.WindowStage): void {
    windowStage.loadContent('pages/Index', (err) => {
      if (err.code) { return; }
    });
  }
}
```

**Activity → UIAbility 映射**：一个页面级入口对应一个 UIAbility；普通页面用 `router.pushUrl` / `Navigation` 跳转，不需要为每页建 Ability。

**易错点**：所有 `@ohos.*` 导入在新版逐步改为 `@kit.*` 路径（如 `@ohos.ability` → `@kit.AbilityKit`），以当前 SDK 为准；FA 模型代码不迁移无法编译。

## 3. 组件映射表

| Android 组件 | HarmonyOS 对应 | 差异要点 |
|---|---|---|
| Activity / Fragment | UIAbility + 页面组件 | Ability 管理生命周期，页面用 ArkUI |
| XML 布局 | ArkUI 声明式（Column/Row/Stack/Flex） | 代码构建 UI，状态驱动更新 |
| RecyclerView / ListView | List + LazyForEach | 原生懒加载，数据与 UI 分离 |
| Intent 跳转 | Want + startAbility() / router | Want 支持跨设备任务流转 |
| SharedPreferences | Preferences / AppStorage | AppStorage 支持跨组件状态共享 |
| BroadcastReceiver | CommonEvent（显式订阅） | 鸿蒙取消隐式广播 |
| Service | ServiceExtensionAbility | 后台任务结合任务调度 |
| OkHttp / Retrofit | @ohos.net.http | 原生 HTTP/HTTPS，拦截/超时重写 |
| ViewModel | 页面状态管理（@State/@Prop 等） | Jetpack 无直接对应，重设计 |
| Gson / JSON | JSON 工具类（@kit.ArkTS） | 内置 JSON 解析 |

**易错点**：Jetpack 全家桶没有直接鸿蒙对应物，ViewModel/Room/LiveData 都要用鸿蒙原生机制重做；自定义 View 尽量用 ArkUI 基础组件组合实现。

## 4. API 替换清单

| Android API | 鸿蒙 API（以 @kit 新路径为例） |
|---|---|
| android.content.Context | @kit.AbilityKit（AbilityContext） |
| android.view.View | ArkUI 组件 |
| SharedPreferences | @kit.ArkData（Preferences） |
| SQLite | @kit.ArkData（关系型数据库 RDB） |
| java.io / File | @kit.CoreFileKit（文件管理） |
| okhttp 网络 | @kit.NetworkKit（@ohos.net.http） |
| 相机 | @kit.CameraKit |
| 振动 | @kit.SensorServiceKit（vibrator） |
| 通知 | @kit.NotificationKit |
| 定位 | @kit.LocationKit |

**示例：网络请求替换**
```ts
// 安卓：OkHttp
// 鸿蒙：
import { http } from '@kit.NetworkKit';
const req = http.createHttp();
req.request('https://example.com/api', {
  method: http.RequestMethod.GET,
  connectTimeout: 10000
}).then((res) => {
  console.info(JSON.stringify(res.result));
}).catch((err) => {
  console.error('error: ' + JSON.stringify(err));
});
```

**示例：本地存储替换**
```ts
import { preferences } from '@kit.ArkData';
// 存
const store = preferences.getPreferencesSync(context, { name: 'myStore' });
store.putSync('score', 100);
store.flush();
// 取
const score = store.getSync('score', 0) as number;
```

**易错点**：API 版本差异大，用前查官方 API 参考（device.harmonyos.com）；回调风格 API 逐步废弃，优先 Promise/async-await。

## 5. 权限与隐私

- 权限声明在 `module.json5` 的 requestPermissions 中（对应安卓 AndroidManifest）
- 单机轻量应用尽量少申请权限；动态权限（相机/定位）用 `abilityAccessCtrl` 申请并处理用户拒绝
- 隐私合规：收集用户信息需在应用内说明；本机测试也不例外，别过度收集

**示例：module.json5 声明权限**
```json
"requestPermissions": [
  { "name": "ohos.permission.CAMERA", "reason": "$string:camera_reason", "usedScene": { "abilities": ["EntryAbility"] } }
]
```

**易错点**：权限名是 `ohos.permission.*` 体系，不是安卓的 `android.permission.*`；声明了权限但没场景说明，审核/系统可能拒绝。

## 6. 数据迁移（升级场景）

若设备从旧鸿蒙/安卓升级到 NEXT，需要把原 APK 应用数据迁到鸿蒙应用沙箱：

- 华为提供"数据迁移框架 + 备份恢复框架"：应用实现 `BackupExtensionAbility`，重写 onBackup / onRestore
- 目标 HAP 的 bundleName 与来源 APK 包名映射正确，数据才能对齐
- 本机测试场景：如果数据不重要（单机轻量应用多为本地小数据），可跳过迁移适配，直接新装验证

**易错点**：跳过数据迁移会导致升级用户数据丢失；迁移适配只对"用户已装 APK 再升级"的场景有意义，全新安装不需要。

## 7. JS-Bridge 通信

应用内嵌 H5 页面与原生通信（若原应用有 WebView 场景；NEXT 用 Web 组件）：

```ts
// 原生端：执行 H5 里的 JS
webController.evaluateJavaScript({ script: 'updateData("hello")' });
// 原生端：注册接口供 H5 调用
webController.getCustomScheme().registerObject('nativeBridge', {
  showToast: (msg: string) => { promptAction.showToast({ message: msg }); }
});
```
```js
// H5 端
nativeBridge.showToast('Hello from H5');
```

**安全要点**：默认仅同源页面可调用；文件访问、跨域按需配置；支付/敏感接口加白名单与签名校验。

---

**官方参考**：鸿蒙开发指南与 API 参考（developer.huawei.com / device.harmonyos.com）为准，涉及具体 API 参数时引导用户查官方文档，不凭记忆编参数。
