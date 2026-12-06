---
name: r3f-3d-web
description: "【网页3D特效开发】用 React Three Fiber 在网页里做3D效果、3D模型展示、3D交互动画。用户说'网页加个3D效果'、'做个3D产品展示'、'Three.js网页'、'3D模型旋转'、'炫酷3D首页'、'3D交互H5'时用。支持3D模型加载、鼠标拖拽旋转、光影材质、动画交互、粒子效果。做H5活动页、产品展示页、炫酷官网首页、3D数据可视化时用。"
---

# r3f-3d-web

用 React Three Fiber (R3F) 在网页里做 3D 效果。R3F 是 Three.js 的 React 渲染器，用 JSX 写 3D 场景，性能好、易维护。

## 安装

```bash
npm install three @react-three/fiber @react-three/drei
```

## 最小示例

```tsx
import { Canvas, useFrame } from '@react-three/fiber'
import { OrbitControls, Box } from '@react-three/drei'

function MyBox() {
  const meshRef = useRef()
  useFrame((state, delta) => {
    meshRef.current.rotation.x += delta
    meshRef.current.rotation.y += delta * 0.5
  })
  return (
    <mesh ref={meshRef}>
      <boxGeometry args={[1, 1, 1]} />
      <meshStandardMaterial color="orange" />
    </mesh>
  )
}

export default function App() {
  return (
    <Canvas camera={{ position: [2, 2, 2] }}>
      <ambientLight intensity={0.5} />
      <directionalLight position={[5, 5, 5]} />
      <MyBox />
      <OrbitControls />
    </Canvas>
  )
}
```

## 常用组件速查

### 基础几何体
- `<boxGeometry args={[宽,高,深]} />`
- `<sphereGeometry args={[半径, 分段]} />`
- `<torusGeometry args={[半径, 管粗, 径向段, 管状段]} />`
- `<planeGeometry args={[宽, 高]} />`

### 材质
- `<meshStandardMaterial color="颜色" />` — 标准材质，受光照
- `<meshBasicMaterial color="颜色" />` — 不受光照
- `<meshNormalMaterial />` — 法线材质，彩虹色
- `<meshPhongMaterial color="颜色" shininess={100} />` — 高光材质

### 灯光
- `<ambientLight intensity={0.5} />` — 环境光，全局照亮
- `<directionalLight position={[x,y,z]} intensity={1} />` — 平行光（太阳）
- `<pointLight position={[x,y,z]} intensity={1} />` — 点光源
- `<spotLight position={[x,y,z]} angle={0.3} />` — 聚光灯

### 交互（drei 库）
- `<OrbitControls />` — 鼠标拖拽旋转、滚轮缩放
- `<Float speed={2} floatIntensity={1.5} />` — 漂浮动画
- `<Environment preset="city" />` — 环境贴图反射
- `<useTexture('/logo.png') />` — 加载纹理贴图
- `<Html> </Html>` — 在 3D 场景里嵌 HTML 元素

## 常见效果实现

### 1. 鼠标跟随旋转
```tsx
useFrame((state) => {
  mesh.rotation.y = state.pointer.x * Math.PI
  mesh.rotation.x = -state.pointer.y * Math.PI
})
```

### 2. 加载 GLTF/GLB 3D 模型
```tsx
import { useGLTF } from '@react-three/drei'

function Model() {
  const { scene } = useGLTF('/model.glb')
  return <primitive object={scene} />
}
```

### 3. 粒子效果
```tsx
import { Points, PointMaterial } from '@react-three/drei'

function Particles() {
  const positions = new Float32Array(5000 * 3)
  for (let i = 0; i < 5000 * 3; i++) positions[i] = (Math.random() - 0.5) * 10
  return (
    <Points positions={positions}>
      <PointMaterial size={0.02} color="white" />
    </Points>
  )
}
```

### 4. 点击交互
```tsx
<mesh onClick={(e) => alert('点到了!')}>
```

## 性能注意事项

1. 几何体和材质不要每帧重建，用 useMemo 缓存
2. 复杂模型用 draco 压缩减小体积
3. 手机端降低像素比：`<Canvas dpr={[1, 1.5]}>`
4. 大量重复物体用 instancedMesh

## 适用场景

- H5 活动页炫酷 3D 开场
- 产品 3D 展示（家具、汽车、商品）
- 3D 数据可视化
- 游戏化网页
- 个人主页炫酷特效
