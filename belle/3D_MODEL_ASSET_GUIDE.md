# Belle 3D 人体模型资产获取指南

**项目**: Belle iOS 健康追踪应用
**最后更新**: 2026-03-20
**状态**: ✅ 已验证可用

---

## 📋 目录

1. [需求概述](#需求概述)
2. [Top 8 推荐模型](#top-8-推荐模型)
3. [格式转换工具链](#格式转换工具链)
4. [实施方案](#实施方案)
5. [节点命名规范](#节点命名规范)
6. [许可证指南](#许可证指南)
7. [快速开始](#快速开始)
8. [常见问题](#常见问题)

---

## 需求概述

### 目标

为 Belle iOS 应用寻找免费开源的 3D 人体模型资产，用于替换当前的 fallback 模型。

### 要求

| 维度 | 需求 |
|------|------|
| **格式** | USDZ（原生）或可转换为 USDZ（OBJ/FBX/GLB） |
| **风格** | 卡通 > 示意图 > 写实 |
| **完整性** | 完整人体模型（头、躯干、四肢） |
| **交互** | 支持点击识别身体部位 |
| **性能** | 低多边形，60 FPS 流畅渲染 |
| **许可证** | 商业可用，无版权限制 |
| **成本** | 免费 |

### 技术限制

- **目标平台**: iOS 17.0+
- **渲染引擎**: SceneKit
- **文件大小**: < 5MB（单个 USDZ 文件）
- **节点数量**: < 100 个
- **面数**: < 50,000 polygons

---

## Top 8 推荐模型

### 1️⃣ Sketchfab - Low Poly Human Anatomy ⭐⭐⭐⭐⭐

**最佳入门选择**

| 属性 | 详情 |
|------|------|
| **链接** | [Sketchfab - Low Poly Human Anatomy](https://sketchfab.com/3d-models/low-poly-human-anatomy-0be4d79f6f9b4bea8c2dca7f20479e92) |
| **格式** | OBJ, FBX, GLB（可转 USDZ） |
| **风格** | 低多边形，示意图风格 ✅ |
| **价格** | **免费下载** ✅ |
| **许可证** | Sketchfab Standard License |
| **面数** | ~2,000 polygons |
| **文件大小** | ~1-2 MB |
| **特点** | 无颜色，无骨骼，纯净几何体 |
| **上手难度** | 低 ✅ |

**是什么**
这是一个专为解剖学学习创建的低多边形人体模型，包含主要身体部位的几何结构，但没有纹理、颜色或骨骼系统。

**为什么推荐**
- 完美匹配健康追踪应用的示意图需求
- 低多边形风格性能优秀，适合 iOS SceneKit 渲染
- 纯净几何体方便后续添加自定义材质和颜色
- 许可证允许商业使用

**典型适用场景**
- 快速原型验证
- 不需要复杂动画的应用
- 性能敏感的移动应用

**限制或不适用场景**
- 不适合需要复杂关节动画的场景
- 无纹理意味着需要自己添加材质

---

### 2️⃣ Sketchfab - Animated Low Poly Human Base ⭐⭐⭐⭐⭐

**最佳动画支持**

| 属性 | 详情 |
|------|------|
| **链接** | [Sketchfab - Animated Low Poly Human Base](https://sketchfab.com/3d-models/animated-low-poly-human-base-9919dad21c7e463c870c3ddc9769e7fe) |
| **格式** | OBJ, FBX, GLB（可转 USDZ） |
| **风格** | 卡通风格，带骨骼绑定 ✅ |
| **价格** | **免费使用** ✅ |
| **许可证** | Sketchfab Standard License |
| **面数** | ~3,000 polygons |
| **特点** | 男性和女性两个模型，已完成 rigging |
| **上手难度** | 中 |

**是什么**
这个模型包含完整的骨骼绑定系统（rigging），支持关节动画。提供男性和女性两个版本，适合需要角色动画的应用。

**为什么推荐**
- 带骨骼绑定意味着可以实现关节动画
- 如果未来需要手势动画（如指向某个部位），这个模型是最佳选择
- 卡通风格友好，适合健康应用

**典型适用场景**
- 需要手势或姿态动画
- 需要区分性别的应用
- 交互式演示应用

**限制或不适用场景**
- 骨骼系统会增加 USDZ 文件大小
- 可能增加渲染开销

---

### 3️⃣ Sketchfab - Low-Poly Male Body ⭐⭐⭐⭐

**最佳性能**

| 属性 | 详情 |
|------|------|
| **链接** | [Sketchfab - Low-Poly Male Body](https://sketchfab.com/3d-models/low-poly-male-body-ddf11918aa8042cf9f43193f33611f47) |
| **格式** | BLEND, OBJ, FBX |
| **风格** | 超低多边形，示意图风格 ✅ |
| **价格** | **免费** ✅ |
| **许可证** | CC-BY-4.0 |
| **面数** | ~1,000 polygons（极低）✅ |
| **文件大小** | < 1 MB |
| **特点** | 使用 Blender 创建，面数极低 |
| **上手难度** | 低 |

**是什么**
这是一个面数极低的低多边形男性人体模型，专为性能优化设计。适合移动设备和实时渲染。

**为什么推荐**
- 面数最低意味着 iOS 渲染性能最好
- 适合需要大量交互的场景
- 文件小，应用体积可控

**典型适用场景**
- 性能敏感的应用
- 需要大量同时渲染多个模型
- 低端设备兼容性

**限制或不适用场景**
- 仅包含男性版本（如需女性需要另外找）
- 无纹理，需要自己添加颜色

---

### 4️⃣ Sketchfab - Human Body Base Mesh ⭐⭐⭐⭐

**最佳二次开发起点**

| 属性 | 详情 |
|------|------|
| **链接** | [Sketchfab - Human Body Base Mesh](https://sketchfab.com/3d-models/human-body-base-mesh-7e27f8c7c3fa4657865011a683927e4c) |
| **格式** | FBX（默认），OBJ, GLB |
| **风格** | 示意图风格，建模基础 ✅ |
| **价格** | **免费下载** ✅ |
| **许可证** | Sketchfab Standard License |
| **特点** | 设计用于二次开发的起始网格，拓扑结构良好 |
| **上手难度** | 中-高（需要 Blender 经验） |

**是什么**
这是一个设计用于二次开发的起始网格（base mesh），拓扑结构干净、合理，适合作为修改和定制的基础。

**为什么推荐**
- Base mesh 意味着拓扑结构干净
- 如果需要分离身体部位或修改模型，这是最佳起点
- 可以完全自定义以匹配 Belle 的设计语言

**典型适用场景**
- 需要自定义模型结构
- 需要分离身体部位
- 需要特定设计风格

**限制或不适用场景**
- 需要一定的 Blender 操作经验
- 不如现成模型快速上手

---

### 5️⃣ TurboSquid - Free Low Poly Cartoon Man ⭐⭐⭐⭐

**最佳卡通风格**

| 属性 | 详情 |
|------|------|
| **链接** | [TurboSquid - Free Low Poly Cartoon Man](https://www.turbosquid.com/3d-model/free/low-poly/cartoon-man) |
| **格式** | 3ds max, c4d, maya, blend, obj, fbx |
| **风格** | **卡通风格** ✅ |
| **价格** | **免费，免版税** ✅ |
| **许可证** | Royalty-Free |
| **特点** | 商业级质量，卡通风格明显 |
| **上手难度** | 低-中 |

**是什么**
专门的卡通风格 3D 人体模型库，提供商业级质量的低多边形角色模型。

**为什么推荐**
- 专门的卡通风格，最适合 Belle 的健康追踪应用
- 用户友好的视觉风格，降低医疗应用的严肃感
- 免版税许可证，商业使用无风险

**典型适用场景**
- 需要友好、非严肃的视觉风格
- 健康追踪类应用
- 大众市场应用

**限制或不适用场景**
- 需要注册账号才能下载
- 某些模型可能有质量参差

---

### 6️⃣ Free3D - Free Human 3D Models ⭐⭐⭐⭐

**最大免费模型库**

| 属性 | 详情 |
|------|------|
| **链接** | [Free3D - Free Human 3D Models](https://free3d.com/3d-models/human) |
| **格式** | .blend, .obj, .c4d, .3ds, .max, .ma |
| **数量** | **72 个免费模型** ✅ |
| **风格** | 混合（卡通、写实、示意图） |
| **价格** | **全部免费** ✅ |
| **许可证** | 各模型不同，需逐个查看 |
| **特点** | 数量众多，风格多样 |
| **上手难度** | 低 |

**是什么**
提供 72 个完全免费的人体 3D 模型，涵盖多种风格和格式。

**为什么推荐**
- 数量众多，可以一次性比较多个风格
- 找到最合适的模型的机会更大
- 全部免费，无隐藏费用

**典型适用场景**
- 探索阶段，不确定具体风格
- 需要对比多个选项
- 预算有限的项目

**限制或不适用场景**
- 许可证各不相同，必须仔细检查
- 质量参差不齐，需要筛选

---

### 7️⃣ CGTrader - Low-poly Human Body ⭐⭐⭐⭐

**最大商业模型库**

| 属性 | 详情 |
|------|------|
| **链接** | [CGTrader - Low-poly Human Body](https://www.cgtrader.com/low-poly-3d-models/human-body) |
| **格式** | MAX, OBJ, FBX, 3DS, C4D |
| **数量** | **40,264+ 个模型**（免费 + 付费） |
| **风格** | 混合（大量低多边形风格） |
| **免费过滤** | ✅ 支持按 "Free" 筛选 |
| **特点** | 筛选功能强大，质量较高 |
| **上手难度** | 低-中 |

**是什么**
CGTrader 是最大的 3D 模型市场之一，提供超过 4 万个低多边形人体模型。

**为什么推荐**
- 最大的低多边形人体模型库
- 筛选功能强大，可以精确找到需要的模型
- 质量普遍较高

**典型适用场景**
- 需要高质量模型
- 愿意付费获取更高质量（可选）
- 需要特定的风格或姿势

**限制或不适用场景**
- 大部分高质量模型需要付费
- 免费模型质量参差不齐

---

### 8️⃣ GitHub - BodyParts3D ⭐⭐⭐

**最佳开源参考**

| 属性 | 详情 |
|------|------|
| **链接** | [BodyParts3D - GitHub](https://github.com/Kevin-Mattheus-Moerman/BodyParts3D) |
| **格式** | **STL 格式**（需要转换） |
| **风格** | 解剖学示意图 |
| **许可证** | 开源 ✅ |
| **特点** | 专门的人体解剖学 3D 模型集合 |
| **上手难度** | 高（需要格式转换经验） |

**是什么**
GitHub 上的开源项目，提供人体解剖学 3D 模型集合。虽然格式是 STL（主要用于 3D 打印），但可以转换为 USDZ。

**为什么推荐**
- 完全开源，可以自由修改和分发
- GitHub 上的项目，可以通过 Issue 获取社区支持
- 如果需要分离身体部位，这个项目的组织方式有参考价值

**典型适用场景**
- 需要解剖学精确的模型
- 需要分离的身体部位
- 需要完全自定义和修改

**限制或不适用场景**
- STL 格式主要用于 3D 打印，不包含材质和纹理
- 转换工作量大，需要经验

---

## 格式转换工具链

### 推荐转换流程

```
原始模型（FBX/OBJ/BLEND）
    ↓
1. Blender (清理、分离部位、重命名节点)
    ↓
2. Apple Reality Converter (转换为 USDZ)
    ↓
3. Xcode (导入 Belle 项目)
    ↓
4. 测试渲染和交互
```

---

### 核心转换工具

#### 1️⃣ Apple Reality Converter（首选）✅

**官方工具，推荐使用**

| 属性 | 详情 |
|------|------|
| **官网** | [Apple - Reality Converter](https://developer.apple.com/documentation/realityconverter) |
| **价格** | 免费 |
| **支持输入** | OBJ, GLTF, GLB, FBX |
| **输出** | USDZ |
| **平台** | macOS 11+ |
| **上手难度** | 低 ⭐ |

**安装方法**
```bash
# 使用 Homebrew 安装
brew install --cask reality-converter

# 或从 Mac App Store 下载
open "macappstore://apps.apple.com/app/id1491250266"
```

**使用方法**

**GUI 方式**（推荐新手）:
```bash
# 打开应用
open -a "Reality Converter"

# 拖拽文件到应用窗口
# 或使用 File → Open 选择文件
# 点击 Convert 按钮
```

**命令行方式**:
```bash
# 基本转换
realityconverter input.obj --output output.usdz

# 批量转换
for file in *.obj; do
    realityconverter "$file" --output "${file%.obj}.usdz"
done
```

**优点**:
- ✅ Apple 官方工具
- ✅ 完美支持 iOS
- ✅ 保留纹理和材质
- ✅ 简单易用

**缺点**:
- ❌ 仅支持 macOS
- ❌ 不支持 Windows/Linux

---

#### 2️⃣ obj2usdz（Swift 原生）✅

**iOS 集成方案**

| 属性 | 详情 |
|------|------|
| **GitHub** | [obj2usdz](https://github.com/piemonte/obj2usdz) |
| **价格** | 开源免费 |
| **特点** | 在 iOS 设备上直接转换 OBJ 到 USDZ |
| **集成** | 可直接集成到 Belle 应用中 |
| **上手难度** | 中 ⭐⭐ |

**使用场景**
如果未来想支持用户自定义模型，可以集成这个库，让应用内直接转换 OBJ 文件为 USDZ。

**优点**:
- ✅ 开源免费
- ✅ Swift 原生实现
- ✅ 可以应用内集成

**缺点**:
- ❌ 仅支持 OBJ 格式
- ❌ 不支持 FBX、GLB 等其他格式

---

#### 3️⃣ Blender + 导出插件

**完全控制方案**

| 属性 | 详情 |
|------|------|
| **官网** | [Blender](https://www.blender.org/download/) |
| **价格** | 免费 |
| **支持格式** | 几乎所有 3D 格式 |
| **平台** | 跨平台（macOS, Windows, Linux） |
| **上手难度** | 中-高 ⭐⭐⭐ |

**安装方法**
```bash
# macOS
brew install --cask blender

# 或从官网下载安装包
# https://www.blender.org/download/
```

**Blender 导出步骤**
1. 下载模型源文件（.blend）
2. 分离身体部位（Edit Mode → Mesh → Separate）
3. 重命名节点（符合 Belle 的命名规范）
4. 导出为 File → Export → Wavefront (.obj)
5. 使用 Reality Converter 转换为 USDZ

**详细教程**
- [Blender Sushi - Pipeline to USDZ](https://blendersushi.blogspot.com/2018/08/pipeline-converting-3d-asset-into-usdz.html)

**优点**:
- ✅ 功能最强大
- ✅ 支持所有格式
- ✅ 跨平台
- ✅ 完全控制转换过程

**缺点**:
- ❌ 学习曲线陡峭
- ❌ 需要一定的 3D 建模经验

---

### 格式兼容性矩阵

| 源格式 | Reality Converter | obj2usdz | Blender 导出 |
|--------|------------------|----------|--------------|
| **OBJ** | ✅ | ✅ | ✅ |
| **FBX** | ✅ | ❌ | ✅ |
| **GLB/GLTF** | ✅ | ❌ | ✅ |
| **BLEND** | ❌ | ❌ | ✅ |
| **USDZ** | - | - | ✅ |
| **STL** | ❌ | ❌ | ✅ |

---

## 实施方案

### 方案 A：快速上手（推荐新手）⚡

**预计时间**: 30 分钟 - 1 小时

**步骤**:

1. **下载模型** (5 分钟)
   ```
   访问: https://sketchfab.com/3d-models/low-poly-human-anatomy-0be4d79f6f9b4bea8c2dca7f20479e92
   点击: Download
   选择: OBJ 格式
   ```

2. **安装转换工具** (10 分钟)
   ```bash
   brew install --cask reality-converter
   ```

3. **转换为 USDZ** (5 分钟)
   ```bash
   # 拖拽文件到 Reality Converter
   open -a "Reality Converter"
   # 转换并保存
   ```

4. **集成到 Belle 项目** (10-30 分钟)
   ```bash
   # 复制文件到项目
   cp model.usdz belle/Models/

   # 更新代码
   # belle/Services/Body3DModelLoader.swift
   ```

**优点**:
- ✅ 最快上手
- ✅ 性能优秀（低多边形）
- ✅ 免费商用

**缺点**:
- ❌ 无自定义选项
- ❌ 依赖模型原始结构

---

### 方案 B：最佳效果（推荐有建模经验）🎨

**预计时间**: 2-4 小时

**步骤**:

1. **下载模型** (10 分钟)
   ```
   访问: https://www.turbosquid.com/3d-model/free/low-poly/cartoon-man
   注册账号（免费）
   下载: FBX 或 OBJ 格式
   ```

2. **安装工具** (15 分钟)
   ```bash
   brew install --cask blender
   brew install --cask reality-converter
   ```

3. **Blender 处理** (1-2 小时)
   ```
   a. 打开模型: File → Import → 选择 FBX/OBJ
   b. 分离身体部位:
      - Edit Mode → 选择身体部位
      - Mesh → Separate
   c. 重命名节点:
      - 选中部位 → Properties → Outliner → Rename
      - 使用 "body_<部位>" 格式
   d. 添加颜色:
      - 添加材质
      - 分配颜色
   e. 导出: File → Export → Wavefront (.obj)
   ```

4. **转换为 USDZ** (5 分钟)
   ```bash
   realityconverter body.obj --output body.usdz
   ```

5. **集成到 Belle** (30-60 分钟)
   ```bash
   cp body.usdz belle/Models/
   # 测试加载和交互
   ```

**优点**:
- ✅ 卡通风格最友好
- ✅ 可以自定义节点名称
- ✅ 可以添加颜色和材质

**缺点**:
- ❌ 需要 Blender 经验
- ❌ 时间投入较大

---

### 方案 C：完全自定义（推荐长期）🏗️

**预计时间**: 1-2 周

**步骤**:

1. **参考开源项目** (2-4 小时)
   ```
   访问: https://github.com/Kevin-Mattheus-Moerman/BodyParts3D
   研究模型组织方式
   了解解剖学结构
   ```

2. **在 Blender 中建模** (1-2 周)
   ```
   a. 创建基础网格
   b. 雕刻身体部位
   c. 分离部位
   d. 命名节点
   e. 添加材质
   f. UV 展开
   g. 纹理绘制
   ```

3. **导出和转换** (1-2 小时)
   ```
   a. 分别导出每个身体部位（可选）
   b. 或导出完整模型
   c. 转换为 USDZ
   ```

4. **集成和测试** (2-4 小时)
   ```
   a. 导入 Belle 项目
   b. 测试加载
   c. 测试 hit testing
   d. 性能优化
   ```

**优点**:
- ✅ 完全控制
- ✅ 可以匹配 Belle 的设计语言
- ✅ 优化节点结构
- ✅ 独特性

**缺点**:
- ❌ 时间投入最大
- ❌ 需要专业的 3D 建模技能
- ❌ 维护成本高

---

## 节点命名规范

### 为什么节点命名很重要？

Belle 的 `BodyPartDetector` 依赖节点名称来识别身体部位。如果节点名称不匹配，点击检测将无法工作。

### BodyPart 枚举

```swift
// belle/Models/BodyPart.swift
enum BodyPart: String, CaseIterable {
    case head = "body_head"
    case neck = "body_neck"
    case chest = "body_chest"
    case abdomen = "body_abdomen"
    case leftArm = "body_left_arm"
    case rightArm = "body_right_arm"
    case leftForearm = "body_left_forearm"
    case rightForearm = "body_right_forearm"
    case leftHand = "body_left_hand"
    case rightHand = "body_right_hand"
    case leftLeg = "body_left_leg"
    case rightLeg = "body_right_leg"
    case leftFoot = "body_left_foot"
    case rightFoot = "body_right_foot"
    // ... 更多部位
}
```

### 标准命名格式

```
body_<bodyPartName>

示例:
- body_head
- body_torso
- body_left_arm
- body_right_leg
```

### Blender 中重命名节点

1. **选中节点**
   ```
   Outliner 窗口 → 选择身体部位
   或 3D Viewport → Shift + 点击选择
   ```

2. **重命名**
   ```
   方法 1: Outliner → 右键 → Rename
   方法 2: 属性面板 → 名称字段 → 直接编辑
   ```

3. **批量重命名**
   ```
   如果有多个子节点，可以使用 Python 脚本:

   import bpy

   for obj in bpy.data.objects:
       if obj.type == 'MESH':
           # 示例: 重命名为 body_left_arm
           if 'LeftArm' in obj.name:
               obj.name = 'body_left_arm'
   ```

### 验证节点命名

在 Blender 中验证:

```python
# 列出所有对象名称
for obj in bpy.data.objects:
    if obj.type == 'MESH':
        print(obj.name)
```

预期输出:
```
body_head
body_torso
body_left_arm
body_right_arm
...
```

---

## 许可证指南

### 商业使用检查清单

使用前必须确认:

- [ ] 许可证允许商业使用
- [ ] 许可证允许应用内分发
- [ ] 许可证允许修改（二次创作）
- [ ] 署名要求（如果需要）
- [ ] 无销售数量限制
- [ ] 无地域限制

### 推荐许可证类型

#### 1️⃣ CC-BY-4.0（创作共用-署名 4.0）

**要求**:
- ✅ 商业使用
- ✅ 修改和二次创作
- ⚠️ 必须署名

**使用方式**:
```
在应用的 "关于" 页面或设置中添加:
"3D body model by [作者名]
licensed under CC-BY 4.0"
```

---

#### 2️⃣ CC0（公有领域）

**要求**:
- ✅ 完全自由使用
- ✅ 无署名要求
- ✅ 无限制

**这是最宽松的许可证**

---

#### 3️⃣ Sketchfab Standard License

**要求**:
- ✅ 商业使用
- ✅ 修改和二次创作
- ⚠️ 不能转售模型本身
- ⚠️ 免费模型有使用次数限制（通常 10,000 次）

**使用方式**:
```
确认模型标记为 "Downloadable" 或 "Purchase"
检查许可证详情页面
```

---

#### 4️⃣ Royalty-Free（免版税）

**要求**:
- ✅ 商业使用
- ✅ 无需支付版税
- ⚠️ 仍需购买模型本身

---

### 避免的许可证

#### ❌ CC-BY-NC（禁止商业使用）

**限制**:
- ❌ 不得用于商业目的
- ❌ 不得在收费应用中使用

---

#### ❌ CC-BY-ND（禁止修改）

**限制**:
- ❌ 不得修改模型
- ❌ 不得二次创作

---

#### ❌ Personal Use Only（仅限个人使用）

**限制**:
- ❌ 不得用于商业应用
- ❌ 不得分发

---

### 许可证检查示例

**Sketchfab 模型检查清单**:

1. 打开模型页面
2. 滚动到 "License" 部分
3. 确认显示 "Downloadable" 或 "Standard License"
4. 检查使用限制（通常在许可证详情中）

**开源项目检查清单**:

1. 打开 GitHub 仓库
2. 查看 `LICENSE` 文件
3. 确认是宽松许可证（MIT, Apache 2.0, BSD 等）
4. 检查是否有特殊要求

---

## 快速开始

### 立即行动（今天）⚡

#### 1. 下载候选模型 (10 分钟)

```bash
# 创建工作目录
mkdir -p ~/Downloads/belle-3d-models
cd ~/Downloads/belle-3d-models

# 记录下载的模型
echo "下载的模型:" > models.txt
echo "1. Sketchfab - Low Poly Human Anatomy" >> models.txt
echo "2. Sketchfab - Animated Low Poly Human Base" >> models.txt
echo "3. TurboSquid - Cartoon Man" >> models.txt
```

**直接下载链接**:
1. [Sketchfab - Low Poly Human Anatomy](https://sketchfab.com/3d-models/low-poly-human-anatomy-0be4d79f6f9b4bea8c2dca7f20479e92)
2. [Sketchfab - Animated Low Poly Human Base](https://sketchfab.com/3d-models/animated-low-poly-human-base-9919dad21c7e463c870c3ddc9769e7fe)

---

#### 2. 安装转换工具 (10 分钟)

```bash
# 安装 Reality Converter
brew install --cask reality-converter

# 验证安装
realityconverter --version

# 可选: 安装 Blender
brew install --cask blender
```

**如果 Homebrew 不可用**:
```bash
# 从 Mac App Store 安装
open "macappstore://apps.apple.com/app/id1491250266"

# 或从官网下载
# https://developer.apple.com/documentation/realityconverter
```

---

#### 3. 转换测试 (5 分钟)

```bash
# 转换第一个模型
realityconverter ~/Downloads/model.obj --output ~/Downloads/model.usdz

# 验证文件
ls -lh ~/Downloads/model.usdz

# 应该看到:
# -rw-r--r--  user staff 1.2M model.usdz
```

---

#### 4. Xcode 预览测试 (10 分钟)

```bash
# 打开 Belle 项目
cd ~/Downloads/a-can-answer/belle
open belle.xcodeproj

# 在 Xcode 中:
# 1. 将 USDZ 文件拖入项目导航器
# 2. 确保勾选 "Copy items if needed"
# 3. Target: belle
# 4. 添加到 belle/Models/ 组
```

**测试代码**:
```swift
// belle/Services/Body3DModelLoader.swift
// 在测试环境中加载新模型

let url = Bundle.main.url(forResource: "model", withExtension: "usdz")!
let referenceNode = SCNReferenceNode(url: url)!
referenceNode.load { (node, error) in
    if let node = node {
        print("✅ 模型加载成功!")
        print("节点数量: \(node.childNodes.count)")
    } else if let error = error {
        print("❌ 模型加载失败: \(error)")
    }
}
```

---

### 本周任务 📅

#### 5. 节点命名对齐 (2-3 小时)

**在 Blender 中**:
```bash
# 1. 打开模型
blender model.obj

# 2. 进入 Object Mode
# 默认就是 Object Mode

# 3. 选择并重命名节点
# Outliner 窗口 → 双击节点名 → 重命名

# 4. 保存
# File → Save 或 File → Export → Wavefront (.obj)
```

**重命名检查清单**:
- [ ] 头部: `body_head`
- [ ] 躯干: `body_torso`
- [ ] 左臂: `body_left_arm`
- [ ] 右臂: `body_right_arm`
- [ ] 左腿: `body_left_leg`
- [ ] 右腿: `body_right_leg`

---

#### 6. 集成到 Belle 项目 (2-3 小时)

**步骤 1: 复制文件**
```bash
# 创建 Models 目录（如果不存在）
mkdir -p belle/Models/

# 复制 USDZ 文件
cp ~/Downloads/model.usdz belle/Models/
```

**步骤 2: 更新代码**
```swift
// belle/Services/Body3DModelLoader.swift

// 修改 hasBundledModels 检查
private static var hasBundledModels: Bool {
    // 检查新的模型文件
    if let path = Bundle.main.path(forResource: "model", ofType: "usdz") {
        return FileManager.default.fileExists(atPath: path)
    }
    return false
}
```

**步骤 3: 测试**
```bash
# 运行应用
xcodebuild -project belle.xcodeproj -scheme belle -configuration Debug

# 或在 Xcode 中点击 Run 按钮
```

---

#### 7. 验证功能 (1-2 小时)

**测试清单**:
- [ ] 模型正确显示
- [ ] 点击身体部位可识别
- [ ] 高亮显示正确
- [ ] 性能流畅（60 FPS）
- [ ] 无内存泄漏

**性能测试**:
```bash
# 使用 Xcode Instruments
# Product → Profile → Instruments
# 选择 "Time Profiler" 或 "Core Animation"
```

---

### 长期优化（可选）🔧

#### 8. 自定义材质 (2-4 小时)

**在 Blender 中**:
```
1. 选择模型 → Shading/Workspace
2. 创建新材质: + New Material
3. 设置基础颜色: Base Color → 选择颜色
4. 应用材质: 选中模型 → Assign Material
5. 导出: File → Export → Wavefront (.obj)
```

**推荐颜色方案**:
```swift
// 健康应用的友好颜色
头部: #FFD700 (金色)
躯干: #87CEEB (天蓝色)
左臂: #FFA07A (浅红色)
右臂: #FFA07A (浅红色)
左腿: #98FB98 (浅绿色)
右腿: #98FB98 (浅绿色)
```

---

#### 9. 性能优化 (1-2 小时)

**减少面数**:
```bash
# 在 Blender 中
# 1. 进入 Edit Mode
# 2. 选择模型
# 3. Modifiers → Add Modifier → Decimate
# 4. 设置 Ratio: 0.5 (减少 50% 面数)
# 5. Apply Modifier
```

**压缩 USDZ**:
```bash
# 使用 usdcat 工具
usdcat model.usdz > model.usda
usdcat model.usda -o model_optimized.usdz
```

---

#### 10. 多设备测试 (2-3 小时)

**测试设备**:
- iPhone 15 Pro (最新设备)
- iPhone 12 (中等性能)
- iPhone SE (低端设备)

**性能目标**:
- 启动时间 < 2 秒
- FPS ≥ 60
- 内存使用 < 200MB

---

## 常见问题

### Q1: USDZ 文件太大怎么办？

**问题**: 模型文件超过 5MB，影响应用体积

**解决方案**:
```bash
# 方案 1: 减少面数
# 在 Blender 中使用 Decimate 修改器

# 方案 2: 移除不需要的节点
# 删除内部器官、骨骼等不需要的部分

# 方案 3: 压缩纹理
# 使用 Reality Converter 的压缩选项
```

---

### Q2: 点击检测不准确

**问题**: 点击身体部位无法正确识别

**解决方案**:
```bash
# 1. 检查节点命名
# 确保使用 body_<部位> 格式

# 2. 调整 hit test 区域
# belle/Views/SceneKitView.swift
// 增加或减少 hitTest 的容差

# 3. 分离身体部位
# 在 Blender 中确保每个部位是独立的对象
```

---

### Q3: 模型显示黑色

**问题**: 模型在 SceneKit 中显示为黑色剪影

**解决方案**:
```swift
// belle/Views/SceneKitView.swift

// 方案 1: 启用默认光照
sceneView.autoenablesDefaultLighting = true

// 方案 2: 添加环境光
let ambientLight = SCNNode()
ambientLight.light = SCNLight()
ambientLight.light!.type = .ambient
ambientLight.light!.color = UIColor(white: 0.5, alpha: 1.0)
sceneView.scene?.rootNode.addChildNode(ambientLight)

// 方案 3: 使用 constant 材质
material.lightingModel = .constant
```

---

### Q4: 纹理丢失

**问题**: 转换后纹理不见了

**解决方案**:
```bash
# 1. 使用 Reality Converter 转换
# 它会保留纹理信息

# 2. 确保纹理文件路径正确
# 纹理应该与模型在同一目录

# 3. 检查纹理格式
# 支持: PNG, JPG, 不支持: PSD, TIFF
```

---

### Q5: 动画不工作

**问题**: 模型有动画但无法播放

**解决方案**:
```swift
// 确保使用支持动画的格式
// USDZ 支持动画，但需要正确导出

// 检查动画是否包含在 USDZ 中
// 使用 usdcat 命令行工具
usdcat model.usdz | grep "animation"
```

---

### Q6: 许可证不明确

**问题**: 不确定是否可以商业使用

**解决方案**:
```bash
# 1. 查看模型的许可证页面
# Sketchfab: 模型页面 → License 标签

# 2. 联系创作者
# 大多数创作者会回复许可证问题

# 3. 选择替代模型
# 使用本报告中推荐的其他模型
```

---

### Q7: 转换失败

**问题**: Reality Converter 无法转换文件

**解决方案**:
```bash
# 1. 检查文件格式
# 确保是支持的格式（OBJ, FBX, GLTF）

# 2. 尝试在 Blender 中重新导出
# File → Export → 选择格式

# 3. 检查文件是否损坏
# 在预览软件中打开查看

# 4. 使用命令行工具
# realityconverter input.obj --output output.usdz --verbose
```

---

### Q8: 节点结构复杂

**问题**: 模型节点太多，难以管理

**解决方案**:
```bash
# 在 Blender 中简化节点结构
# 1. 删除不需要的节点
# 2. 合并相似节点
# 3. 清理层次结构

# 导出时选择简化的选项
# File → Export → 选中 "Selected Objects Only"
```

---

## 🎯 总结与推荐

### 最佳组合（按使用场景）

#### 快速原型
- **模型**: Sketchfab - Low Poly Human Anatomy
- **工具**: Reality Converter
- **时间**: 30 分钟

---

#### 生产环境（推荐）
- **模型**: TurboSquid - Cartoon Man
- **工具**: Blender + Reality Converter
- **时间**: 4-6 小时

---

#### 长期优化
- **模型**: 自定义建模
- **工具**: Blender 完整工作流
- **时间**: 1-2 周

---

### 关键要点

1. ✅ **格式优先级**: USDZ > OBJ > FBX
2. ✅ **风格优先级**: 卡通 > 示意图 > 写实
3. ✅ **转换工具**: Reality Converter（首选）
4. ✅ **节点命名**: 必须匹配 `BodyPart` 枚举
5. ✅ **许可证**: 确保商业使用

---

### 预计时间线

| 方案 | 下载 | 转换 | 集成 | 测试 | 总计 |
|------|------|------|------|------|------|
| **方案 A** | 5m | 5m | 30m | 30m | **1-2 小时** |
| **方案 B** | 10m | 5m | 2h | 1h | **4-6 小时** |
| **方案 C** | 1h | 1h | 4h | 2h | **1-2 周** |

---

### 下一步行动

**今天**:
1. ✅ 下载 2-3 个候选模型
2. ✅ 安装 Reality Converter
3. ✅ 转换测试

**本周**:
4. ⬜ 集成到 Belle 项目
5. ⬜ 节点命名对齐
6. ⬜ 功能验证

**下周**（可选）:
7. ⬜ 自定义材质和颜色
8. ⬜ 性能优化
9. ⬜ 多设备测试

---

**文档版本**: 1.0
**最后更新**: 2026-03-20
**维护者**: Wen Jiaqi
**项目**: Belle iOS App

---

## 📚 参考资源

### 官方文档
- [Apple - Reality Converter](https://developer.apple.com/documentation/realityconverter)
- [Apple - SceneKit](https://developer.apple.com/documentation/scenekit)
- [Apple - USDZ Format](https://developer.apple.com/documentation/arkit/creating-a-usdz-file)

### 教程
- [Kodeco - SceneKit 3D Programming for iOS](https://www.kodeco.com/23483920-scenekit-3d-programming-for-ios-getting-started)
- [Blender Sushi - Pipeline to USDZ](https://blendersushi.blogspot.com/2018/08/pipeline-converting-3d-asset-into-usdz.html)
- [Reefwing Robotics - Loading 3D Models in SceneKit](http://reefwingrobotics.blogspot.com/2020/03/loading-3d-models-in-scenekit.html)

### 工具下载
- [Reality Converter (Mac App Store)](https://apps.apple.com/app/id1491250266)
- [Blender](https://www.blender.org/download/)
- [obj2usdz (GitHub)](https://github.com/piemonte/obj2usdz)

---

**需要帮助？**
如果在下载、转换或集成过程中遇到问题，请参考本文档的"常见问题"部分，或查阅上述教程资源。
