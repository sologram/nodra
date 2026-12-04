# Neora GUI

**Unified Cross-Device GUI Architecture**

设计纲要 v0.4\
**上游**：README.md v0.4（架构规范）\
**跨引**：interface.md v0.1（接口体系总纲——ui 面详设归本文）

---

## 1. 核心定位

Neora GUI 是 Neora OS 的统一图形用户界面体系。

其目标是为手机、平板、桌面及未来其他交互环境提供统一的 GUI 对象模型、编程接口、运行机制和扩展体系。

核心原则：

1. **统一 API，不强制统一前端实现。**
2. **以 Entity 为基本组织单位。**
3. **应用逻辑与界面实现分离。**
4. **GUI 定义、运行和观察采用统一的语义体系。**
5. **布局、渲染、输入和交互相互解耦。**
6. **支持声明式与命令式编程。**
7. **支持机器理解、结构化修改和自动验证。**
8. **人类开发工具、AI Agent 和自动化系统使用同一套基础接口。**
9. **安全、权限和资源管理由操作系统统一协调。**
10. **具体实现可以演化，不预设唯一的前端技术或编程语言。**

Neora GUI 不以传统桌面 GUI 为基础，也不以移动端 GUI 为基础，而是建立跨设备的统一抽象。

统一的是对象模型、行为契约和系统能力，不是所有设备上的界面布局和交互方式。

## 2. 总体架构

### 2.1 架构分层

Neora GUI 分为五个主要层次：

| 层次 | 职责 |
|---|---|
| Application Core | 应用业务逻辑、数据、状态和行为 |
| Frontend | 应用界面的具体实现 |
| GUI Runtime | GUI 对象的组合、布局、输入、事件和渲染协调 |
| OS Presentation Services | Window、Display、Surface、Input、Compositor 等系统服务 |
| GUI Development Infrastructure | GUI 定义、反射、诊断、修改、构建和验证 |

GUI Development Infrastructure 面向开发阶段，既服务普通开发工具，也服务 AI Agent。

它与 GUI Runtime 相互关联，但不属于应用正常运行所必需的独立运行层。

### 2.2 整体关系

```text
Application
├── Application Core
│   ├── Data
│   ├── State
│   ├── Action
│   ├── Handler
│   ├── Resource
│   └── Session
│
├── Frontend Definitions
│   ├── Mobile Frontend
│   ├── Tablet Frontend
│   └── Desktop Frontend
│
└── Frontend Instances
    ├── Frontend Instance A
    │   └── Scene / Window / View
    └── Frontend Instance B
        └── Scene / Window / View

GUI Runtime
├── Composition
├── Layout
├── Input
├── Event Processing
├── State Binding
├── Rendering
├── Accessibility
└── Animation

OS Presentation Services
├── Window Manager
├── Display Manager
├── Surface Manager
├── Input Manager
└── Compositor

GUI Development Infrastructure
├── GUI Definition Model
├── Semantic Model
├── Reflection
├── Modification
├── Validation
├── Observation
├── Testing
└── Debugging
```

以上是逻辑架构，不要求每一层都是独立进程或独立模块。

## 3. 统一 API 与多前端架构

### 3.1 统一 API

所有设备共享：

- Application Interface
- Entity 对象模型
- State 和 Action 体系
- GUI 基础对象模型
- Event 语义
- Resource 访问机制
- Environment API
- Accessibility API
- 系统级 Presentation Services

API 不依赖特定设备类型。

### 3.2 前端实现策略

应用可以采用以下任意方式：

1. 一套前端适配所有设备。
2. 手机与平板共用前端，桌面独立。
3. 手机、平板、桌面使用三套平行前端。
4. 根据具体应用需求采用其他混合方案。

前端可以独立设计、开发、测试、部署和更新。

不同前端共享同一个 Application Core，但不要求共享 View Tree、Layout 或 Interaction 实现。

### 3.3 前端定义与实例

区分：

- Frontend Definition：前端实现定义。
- Frontend Instance：前端运行实例。

同一个 Frontend Definition 可以创建多个 Frontend Instance。

一个 Application 可以同时运行多个不同 Frontend Instance。

前端切换不要求重启 Application Core。

### 3.4 Frontend Contract

每个 Frontend Definition 声明机器可读的契约：

| 字段 | 内容 |
|---|---|
| Identity | 前端身份 |
| Compatibility | 适用环境与兼容性 |
| Requirements | 必需系统能力 |
| Lifecycle | 生命周期接口 |
| Presentation | 呈现能力 |
| StateMapping | 状态映射与迁移规则 |
| Dependencies | 模块和资源依赖 |

Compatibility 表示前端适用条件；Requirements 表示运行所需的必要能力，两者不能混淆。

### 3.5 前端选择

前端选择由 Frontend Manager 负责。

基本过程：

1. 获取当前 Environment。
2. 排除不满足 Requirements 的前端。
3. 排除不满足 Compatibility 的前端。
4. 评估环境适配程度。
5. 根据应用优先级和用户选择确定目标。
6. 无合适前端时采用应用声明的默认回退方案。

应用可以显式请求某个前端，但系统仍需检查其能力条件。

## 4. Application Core 与 Frontend 解耦

### 4.1 Application Core

Application Core 负责：

- 业务逻辑。
- 应用数据。
- State。
- Action。
- Handler。
- 数据持久化。
- 网络与系统服务。
- 应用级任务。
- Session 管理。

Application Core 不依赖特定 Frontend。

### 4.2 Application Interface

Frontend 通过统一 Application Interface 访问 Application Core。

接口能力包括：

| 接口 | 职责 |
|---|---|
| State Access | 读取和订阅状态 |
| Action Requests | 请求执行行为 |
| Data Queries | 查询应用数据 |
| Resource Access | 访问应用资源 |
| Event Subscription | 订阅应用事件 |
| Session Management | 管理应用会话 |

Application Interface 可以在进程内调用，也可以跨进程调用。

不限定为 RPC，也不限定实现语言。

### 4.3 状态分类

| 类型 | 内容 | 迁移要求 |
|---|---|---|
| Application State | 业务数据 | 必须保持 |
| Session State | 当前工作任务和上下文 | 原则上保持 |
| Presentation State | 界面布局和展示状态 | 由新前端映射或恢复 |
| Ephemeral State | Hover、Pointer Position、Pressed 等瞬时状态 | 通常不迁移 |

State 是独立 Entity，不与 View 生命周期绑定。

状态可以具有不同的作用范围：

- 临时状态。
- 场景状态。
- 应用状态。
- 持久化状态。
- 共享状态。

持久化不是 State 的默认属性。

## 5. GUI Entity 模型

### 5.1 基本对象

GUI 对象采用 Neora Entity，不建立与 Entity 平行的对象体系。

主要逻辑对象包括：

| Entity 类型 | 职责 |
|---|---|
| Application | 应用 |
| Application Core | 应用核心 |
| Frontend | 前端定义 |
| Frontend Instance | 前端运行实例 |
| Scene | 场景 |
| Window | 窗口 |
| View | 视觉及交互对象 |
| Component | 可复用的界面定义 |
| Slot | 组件组合接口 |
| Layout | 布局定义 |
| Surface | 呈现表面 |
| State | 状态 |
| Style | 样式 |
| Resource | 资源 |
| Animation | 动画 |
| Event | 已发生的事件 |
| Action | 行为请求 |
| Handler | 行为实现 |

以上是逻辑类型，不预设全部都必须成为独立 Entity 类型。

### 5.2 关系

```text
Application
├── owns Application Core
├── owns Frontend Definitions
└── creates Frontend Instances

Frontend
└── creates Frontend Instance

Frontend Instance
└── presents Scene

Scene
└── contains Window

Window
└── presents View

View
├── contains View
├── uses Layout
├── observes State
├── handles Event
└── requests Action

Component
└── defines View composition
```

界面组合通常形成树状结构，但整体 Entity 关系是图。

多个 View 可以共享 State、Resource 和 Action。

### 5.3 View 与 Component

Component 是可复用的界面定义。

View 是运行时的具体界面对象。

一个 Component 可以创建多个 View 实例。

View 可以嵌套其他 View，也可以引用共享的 State 和 Resource。

Component 与 View 的精确实例化机制待进一步设计。

### 5.4 Window

Window 是系统级 Entity，不是普通 View。

Window 负责：

- 创建与销毁。
- 移动与调整大小。
- 最大化、最小化和全屏。
- 多窗口管理。
- 窗口组。
- 模态关系。
- 窗口层级。
- Surface 关联。

手机同样使用统一 Window 抽象，具体能力由系统 Environment 和 Presentation Services 决定。

## 6. Composition

### 6.1 组合模型

Composition 负责界面对象的组织与组合。

基础组合原语包括：

- Group
- Stack
- Grid
- Overlay
- Scroll
- Clip
- Transform
- Canvas
- Portal

支持：

- Component 与 Slot。
- 动态条件组合。
- 集合遍历组合。
- 运行时增量更新。
- 共享对象引用。

### 6.2 声明式与命令式

同时支持：

- 声明式 GUI 定义。
- 命令式 GUI 操作。
- 自定义 Component。
- 自定义组合逻辑。

不要求所有 GUI 都使用声明式语言。

声明式定义与运行时实例之间需要有明确的映射关系。

## 7. Layout

### 7.1 基本原则

Layout 独立于 View 和 Renderer。

Layout 负责根据子对象、约束和环境计算实际几何位置与尺寸。

### 7.2 基本接口

```text
measure(children, constraints) -> Size

arrange(children, bounds) -> Placements
```

### 7.3 尺寸模型

支持：

- Fixed
- Min
- Max
- Fit
- Fill
- Fraction
- AspectRatio
- Intrinsic

允许自定义 Layout。

约束冲突必须有确定的处理规则，并提供可查询的诊断结果。

### 7.4 机器可理解的布局结果

Layout Runtime 应提供：

- 输入约束。
- 父级约束。
- 子级尺寸需求。
- 最终计算尺寸。
- 实际位置。
- 约束冲突。
- 溢出和裁剪信息。
- 求解失败原因。

AI 和开发工具不应只看到最终几何结果，还应能够查询其产生过程。

## 8. Rendering

### 8.1 基本原则

View 描述界面内容和语义。

Renderer 决定具体呈现方式。

Rendering 与 Layout、Composition 相互独立。

### 8.2 基本绘制对象

- Rect
- Path
- Text
- Image
- Shape
- Layer
- Effect
- Surface

### 8.3 Renderer

支持不同 Renderer：

- GPU Renderer
- Software Renderer
- Remote Renderer
- Specialized Renderer

Canvas 支持自定义绘制，但不是唯一扩展方式。

Retained-mode 与 Immediate-mode 的具体边界待进一步设计。

### 8.4 渲染诊断

Renderer 应能够提供：

- 绘制对象与来源。
- 资源引用。
- 图层关系。
- 渲染错误。
- 资源加载状态。
- 性能信息。
- 视觉快照。

## 9. Input 与 Event

### 9.1 物理输入

统一支持：

- Keyboard
- Pointer
- Touch
- Pen
- Gamepad
- Accessibility Input

### 9.2 语义交互

物理输入映射为语义交互：

- Activate
- Select
- Navigate
- Scroll
- Drag
- Drop
- Resize
- Context
- Focus
- Edit

同一种语义交互可以由不同物理输入触发。

### 9.3 Event

主要 Event 类型：

- PointerEvent
- KeyboardEvent
- FocusEvent
- GestureEvent
- ScrollEvent
- WindowEvent
- DragEvent

Event 表示已经发生的事情。

Action 表示请求执行的行为。

### 9.4 事件路由

支持：

- Capture
- Target
- Bubble

Hit Testing 独立于 Renderer。

Event Runtime 应提供事件路由、目标对象、处理过程和处理结果的追踪能力。

## 10. Navigation

Navigation 提供统一导航抽象。

不同设备可以采用不同呈现方式：

| 环境 | 典型实现 |
|---|---|
| Compact | 单页面与返回栈 |
| Medium | 侧边导航与双栏 |
| Expanded | 持久侧栏与多区域 |

Navigation 是统一能力，不强制统一视觉实现。

Frontend 可以完全自定义导航方式。

## 11. State

State 是独立 Entity。

支持：

- State Read。
- State Update。
- State Subscription。
- State Binding。
- State Dependency。
- State Change Notification。

Runtime 需要支持依赖追踪和增量更新。

State 变化应能被观察和追踪，包括变化来源、影响对象及触发的更新。

状态读取、修改和订阅遵循应用及系统权限规则。

## 12. Action

Action 复用 Neora Action 体系。

GUI 不另外建立一套平行的行为模型。

按钮激活、菜单选择、快捷键、手势等均可以请求 Action。

Action 与具体界面组件解耦。

同一个 Action 可以由不同 Frontend 的不同交互元素请求。

Action 的定义与 Handler 实现分离，具体实现由相应 Entity ID 确定。

Action 的执行结果可以反馈到 State，并产生 Event。

## 13. Style

Style 独立于 View。

支持：

- Font
- Color
- Background
- Border
- Radius
- Shadow
- Opacity
- Spacing
- Theme
- State-dependent Style

支持 Modifier 组合。

样式优先级暂定：

1. View 显式定义。
2. Component 默认值。
3. 继承 Style。
4. Theme。
5. 系统默认值。

具体冲突规则待进一步确定。

## 14. Animation

Animation 独立于 Rendering。

支持：

- Tween
- Spring
- Keyframe
- Transition
- Timeline
- Gesture-driven Animation

可驱动：

- Position
- Size
- Color
- Opacity
- Transform
- Custom Properties

动画应支持暂停、恢复、取消、时间控制和运行状态观察。

## 15. Resource

Resource 使用逻辑单位，不直接依赖物理像素。

支持：

- 动态字体。
- 多分辨率资源。
- 矢量资源。
- 主题资源。
- 本地化资源。
- 共享资源。

Display Scale 由 Environment 提供。

安全区域由系统提供。

Resource 可以在多个 View、Scene 和 Frontend 之间共享。

## 16. Accessibility

Accessibility 是 GUI 的基础能力，不是可选的附加功能。

支持：

- Screen Reader。
- Keyboard Navigation。
- Focus Management。
- High Contrast。
- Dynamic Font。
- Accessibility Input。

建立独立的 Accessibility Semantic Tree。

不能完全依赖视觉树推断辅助语义。

Accessibility Semantic Tree 应能被系统辅助技术、开发工具和经过授权的 AI Agent 查询。

## 17. Environment

### 17.1 基本原则

布局和交互根据实际 Environment 决定，而不是简单根据设备类型判断。

必须严格区分：

- Device
- Display
- Window
- Viewport

### 17.2 Environment API

包括：

- WindowEnvironment
- DisplayEnvironment
- InputEnvironment
- DevicePosture
- Capabilities

主要属性：

```text
availableSize
safeArea
displayScale
orientation
displayRegions
inputDevices
pointer
keyboard
touch
posture
windowMode
```

### 17.3 空间适配

支持：

- Compact
- Medium
- Expanded

断点可以自定义。

必须支持局部 Container 的可用空间判断，不仅限于 Window 级别。

### 17.4 典型环境

- 手机全屏。
- 手机横屏。
- 平板分屏。
- 桌面小窗口。
- 桌面最大化。
- 多显示器。
- 折叠屏多个显示区域。
- 带有铰链遮挡的显示区域。

## 18. Frontend Lifecycle

### 18.1 生命周期

```text
Available
    ↓
Selected
    ↓
Initialized
    ↓
Active
    ↓
Suspended ↔ Resumed
    ↓
Released
```

Suspended 表示保留可恢复状态，暂时停止活动。

Released 表示释放运行资源，可以重新创建。

### 18.2 生命周期接口

```text
initialize(context)
activate(context)
suspend()
resume(context)
save_state()
restore_state(state)
release()
```

具体接口契约待进一步设计。

### 18.3 前端切换

```text
Environment Change
    ↓
Frontend Manager
    ↓
Evaluate Compatibility
    ↓
Select Target
    ↓
Prepare
    ↓
Transfer Presentation State
    ↓
Commit / Activate
    ↓
Cleanup Old Frontend
```

采用 Prepare / Commit / Cleanup：

- Prepare：创建新前端、加载资源、恢复状态。
- Commit：将呈现权切换到新前端。
- Cleanup：暂停或释放旧前端。

Prepare 或 Commit 失败时，保留旧前端及可恢复状态。

切换期间的输入、焦点、动画和多前端状态协调机制待进一步设计。

## 19. GUI Runtime

### 19.1 执行流程

```text
Input / State / Action
        ↓
Dependency & Event Processing
        ↓
Composition Update
        ↓
Layout
        ↓
Render Update
        ↓
Compositor
        ↓
Display
```

以上是逻辑处理流程，不要求严格串行执行。

### 19.2 逻辑职责

- UI Scheduler
- Layout Worker
- Render Worker
- GPU Queue
- Compositor
- Application Workers

不强制一项职责对应一个线程。

### 19.3 增量更新

支持：

- Dependency Tracking。
- Incremental Composition。
- Incremental Layout。
- Incremental Rendering。
- Batched Updates。

更新机制应能明确识别变化范围，避免无关区域重复计算。

事务边界、批量提交和依赖追踪算法待进一步设计。

## 20. 扩展机制

GUI Runtime 支持可扩展 Provider：

- Component Provider
- Layout Provider
- Renderer Provider
- Input Handler
- Event Handler
- State Provider
- Animation Provider
- Accessibility Provider

接口定义与实现分离。

具体实现由 Entity ID 确定。

扩展契约应包含类型、能力、依赖、兼容性和生命周期信息。

扩展模块的权限由系统统一管理。

## 21. 前端部署与执行

Frontend 可以独立部署，包含：

- 代码。
- 资源。
- 依赖。
- 入口。
- 兼容性声明。
- 实现模块。

前端可以独立更新。

运行方式支持：

- In-process。
- Isolated。

Application Interface 应允许未来将前端迁移到独立进程，而不改变应用业务逻辑契约。

前端的隔离级别、资源共享和权限模型待进一步设计。

---

# 22. Machine-Readable GUI & AI-Native Development

## 22.1 设计目标

Neora GUI 从架构层面支持机器理解、修改、运行、观察和验证。

AI 不应只依赖阅读源代码或识别屏幕截图来理解 GUI。

GUI 应同时具备：

- 机器可理解的结构。
- 机器可查询的语义。
- 机器可执行的修改。
- 机器可观察的运行状态。
- 机器可验证的行为结果。

这套能力同时服务：

- 人类开发者。
- IDE。
- AI Agent。
- 自动化测试系统。
- GUI 设计工具。
- 未来的自主开发系统。

AI 不作为 GUI 架构中的特殊主体。不同开发主体使用相同基础机制，权限和工作方式可以不同。

## 22.2 GUI Definition Model（GDM）

GDM 是 GUI 定义的规范化语义模型。

它不是新的 GUI 编程语言，也不要求开发者放弃现有编程语言。

源代码、可视化编辑器和 AI Agent 都可以作为 GDM 的不同操作入口。

```text
Source Code ─────────┐
                     │
Visual Editor ───────┼── GUI Definition Model
                     │          │
AI Agent ────────────┘          │
                                ↓
                    Build / Validate / Inspect
                                ↓
                           GUI Runtime
```

GDM 应包含以下定义：

| 定义 | 内容 |
|---|---|
| Structure | Scene、Window、View、Component、Slot 的结构 |
| Properties | 类型、属性、默认值和配置 |
| Constraints | Layout、尺寸、环境和兼容性约束 |
| Behavior | State、Event、Action、Handler 关系 |
| Presentation | Style、Resource、Animation、Accessibility |
| Dependencies | Entity 引用、模块依赖和接口契约 |

GDM 是 Entity 关系图，不是简单的嵌套 View Tree。

View Tree 只是 GDM 的一种结构投影。

例如：

- Component 可以在多个 Scene 中使用。
- State 可以被多个 View 观察。
- Action 可以被多个 Component 请求。
- Resource 可以被多个 Frontend 共享。
- Layout 可以根据 Environment 生成不同的运行时布局。

## 22.3 GDM 与源代码的关系

不强制所有 GUI 都采用声明式语言，也不要求所有源代码都能完全转换为 GDM。

分为三种情况：

**A. 结构化 GUI**

GUI 主体由标准 Component、Layout、State Binding、Action 等定义构成。

源代码可以声明这些定义，再由工具解析为 GDM。

AI 可以直接修改 GDM，也可以修改源代码，但最终需要经过一致性检查。

**B. 自定义 GUI 逻辑**

开发者可以使用普通编程语言实现自定义：

- Component。
- Layout。
- Renderer。
- Event Handler。

GDM 记录其接口契约、依赖、输入输出和可观察能力。

不要求 GDM 理解全部内部实现。

**C. 不透明实现**

对于无法静态分析的动态代码、外部模块或原生绘制逻辑，GDM 明确标记为不可反射部分。

AI 可以通过接口契约和运行时观察使用它，但不能假设理解其内部语义。

基本原则：

> 能结构化表达的部分必须结构化；不能结构化表达的部分必须具有明确契约和观察接口。

## 22.4 Semantic Model

GDM 解决 GUI 结构问题。

Semantic Model 解决 GUI 含义问题。

界面元素不仅要描述视觉形态，还应能够关联其业务语义。

例如：

```yaml
semantic:
  concept: document.save
  description: Save the current document
  role: primary-operation

  input:
    - document

  preconditions:
    - document.can_save

  effects:
    - document.persist

  failure:
    - permission_denied
    - storage_unavailable
```

上述信息是语义契约示意，不是重复实现业务逻辑。

Semantic Model 通过引用已有的 State、Action、Handler 和其他 Entity 建立语义关系。

例如：

```text
Save Button
    ↓ requests
Save Action
    ↓ requires
Document State
    ↓ invokes
Storage Handler
    ↓ produces
Save Result
    ↓ updates
Document State
```

### 语义信息来源

至少区分四种来源：

| 类型 | 含义 |
|---|---|
| Declared | 开发者明确声明 |
| Derived | 系统根据定义和关系推导 |
| Observed | 从实际运行中观察得到 |
| Inferred | AI 根据上下文推断 |

不同来源必须能够区分。

AI 推断不能自动成为系统事实。

权限、业务效果和数据依赖必须有明确来源。

## 22.5 Component Contract

每个重要 Component 应提供机器可读契约。

契约包括：

- Identity。
- Type。
- Properties。
- Defaults。
- Slots。
- Constraints。
- State Inputs。
- State Outputs。
- Events。
- Actions。
- Accessibility。
- Lifecycle。
- Dependencies。
- Compatibility。

示例：

```yaml
component: SplitView

properties:
  direction:
    type: enum
    values:
      - horizontal
      - vertical

  divider:
    type: Dimension

  collapsible:
    type: boolean

slots:
  primary:
    required: true

  secondary:
    required: true

constraints:
  children: 2
  minimum_size: configurable

events:
  divider_changed:
    parameters:
      - position

accessibility:
  role: group
```

Component Contract 不要求所有组件的内部实现都可反射，但要求其公开能力和约束可以被机器理解。

Component Provider、Layout Provider、Renderer Provider 等扩展也应提供相应契约。

## 22.6 GUI Introspection

GUI Runtime 应提供统一的反射和查询能力。

主要查询范围：

| 能力 | 信息 |
|---|---|
| Structure | View、Component、Scene、Window 的关系 |
| Properties | 组件属性、约束和样式 |
| State | 当前状态和依赖关系 |
| Layout | 实际尺寸、位置和约束求解结果 |
| Events | 事件路由及处理结果 |
| Actions | Action 定义、参数和执行结果 |
| Rendering | 绘制结果、资源和渲染诊断 |
| Accessibility | 语义节点、角色和焦点 |
| Performance | 布局、渲染耗时和更新频率 |

Introspection 应区分：

- Definition：设计定义。
- Runtime Instance：运行时实例。
- Observation：实际观察结果。

三者不能混淆。

例如：

```text
View: EditorPane

Definition:
  requested_width: Fill

Runtime:
  available_width: 420
  resolved_width: 420

Constraints:
  min_width: 320
  max_width: 800

Parent:
  SplitView

Status:
  Valid
```

Introspection 不仅提供结果，还应提供足够的信息解释结果如何产生。

## 22.7 GUI Development Interface（GDI）

GDI 是面向 IDE、AI Agent、自动化测试和 GUI 开发工具的统一开发接口。

它由以下逻辑能力组成：

| 接口 | 职责 |
|---|---|
| Discover | 发现组件、接口、资源和能力 |
| Inspect | 查询定义、关系和运行时结构 |
| Modify | 创建、修改、删除和组合 GUI Entity |
| Validate | 检查契约、类型、约束和兼容性 |
| Build | 构建 GUI |
| Run | 启动、暂停、切换环境和执行交互 |
| Observe | 获取截图、状态、布局、事件和性能信息 |
| Test | 生成、运行和评估测试 |
| Debug | 追踪错误、事件、状态和执行过程 |

这些是逻辑能力边界，不要求实现为独立服务或进程。

具体实现可以复用 Neora 的 Entity、Action、Handler 和权限机制。

GDI 不应成为绕过系统机制的万能接口。每项操作都必须有明确权限、作用域和结果。

## 22.8 Structured Modification and Patch

AI 和开发工具应支持结构化修改，而不仅是直接编辑源代码。

Patch 是结构化修改的基本单位。

示例：

```yaml
patch:
  target: editor.split-layout
  operation: update

  changes:
    direction: horizontal
    divider:
      width: 1

  preconditions:
    definition_revision: 42

  postconditions:
    - children_count == 2
    - layout_valid == true
```

Patch 至少包含：

- Target：目标 Entity。
- Operation：操作类型。
- Changes：修改内容。
- Preconditions：前置条件。
- Postconditions：预期结果。
- Revision：所依据的定义修订版本。
- Result：执行结果。

支持：

- 创建。
- 修改。
- 删除。
- 替换。
- 移动。
- 组合。
- 引用关系修改。

### Patch 机制要求

1. 修改范围明确。
2. 支持前置条件检查。
3. 支持过期修改检测。
4. 支持并发修改冲突检测。
5. 支持修改历史和 Diff。
6. 支持精确回滚。
7. 支持修改后的自动验证。

多个 Patch 可以组合成事务。

复杂 GUI 修改应允许先构建完整修改集，整体验证后再提交，避免留下不完整状态。

## 22.9 权威来源与一致性

GDM 不取代整个应用的事实来源。

不同领域明确其权威来源：

| 内容 | 权威来源 |
|---|---|
| GUI 结构定义 | GDM 对应的源定义 |
| 自定义 Component 实现 | 实现源代码 |
| Action 定义 | Action Entity 契约 |
| Action 实现 | Handler / 实现模块 |
| State 定义 | State Entity |
| 运行时状态 | GUI Runtime |
| 实际布局结果 | Layout Runtime |
| 实际渲染结果 | Renderer |
| 测试结果 | Test Runtime |

GDM 是 GUI 结构和关系的规范化模型，但不取代源代码和运行时。

源代码、可视化编辑器和 AI Agent 对同一 GUI 定义的修改，需要有明确的一致性和冲突处理机制。

不能假定任意源代码都可以无损地双向转换成结构化定义。

## 22.10 Validation and Diagnostics

GUI 必须具备机器可执行的验证机制。

### 结构验证

- Entity 引用是否有效。
- Component 参数是否符合契约。
- Slot 是否完整。
- State 和 Action 引用是否有效。
- 是否存在非法依赖。
- 是否存在不允许的循环关系。

### 布局验证

- 是否违反尺寸约束。
- 是否发生意外溢出。
- 是否出现不可见元素。
- 是否出现不可交互元素。
- 不同 Window 尺寸下是否满足预期。

### 交互验证

- 输入是否产生预期 Event。
- Event 是否路由到正确 Handler。
- Action 是否执行成功。
- State 是否正确更新。
- 焦点和导航是否正确。

### 视觉验证

- 实际渲染是否符合预期。
- 不同环境下是否出现异常。
- 字体、图标、间距和对齐是否正确。

视觉验证同时提供：

1. 截图和视觉差异。
2. 结构化几何信息。
3. Component 和语义节点定位。
4. 布局与渲染诊断。

不能只依赖截图比较。

## 22.11 Deterministic Testing

GUI Runtime 应支持可控制的测试环境。

测试环境可以指定：

- Environment。
- Display 尺寸。
- Window 尺寸。
- Display Scale。
- 输入设备。
- 系统能力。
- Resource 集合。
- 字体集合。
- 模拟数据。
- 外部服务结果。

同时支持：

- 固定 Environment。
- 注入输入事件。
- 控制时间推进。
- 控制动画进度。
- 模拟 Action 成功与失败。
- 固定或模拟异步结果。
- 捕获 State 和 Event 轨迹。
- 获取确定性的布局结果。

测试环境不要求所有生产运行都确定性执行，而是要求测试可以控制影响结果的变量。

## 22.12 AI Development Workflow

AI Agent 的典型开发过程：

```text
Discover
    ↓
Understand
    ↓
Plan
    ↓
Patch
    ↓
Validate
    ↓
Build & Run
    ↓
Observe & Test
    ↓
Refine
    ↓
Commit
```

具体职责：

| 阶段 | 操作 |
|---|---|
| Discover | 发现应用、Frontend、Component、Action 和 State |
| Understand | 获取 GDM、语义关系、约束和运行时结构 |
| Plan | 生成修改计划和影响范围 |
| Patch | 创建结构化修改 |
| Validate | 检查类型、依赖、布局和兼容性 |
| Build & Run | 构建并运行 |
| Observe & Test | 检查结构、截图、事件、状态和测试结果 |
| Refine | 根据结果继续修改 |
| Commit | 提交验证通过的修改 |

代码生成成功不等于开发任务完成。

任务完成需要满足预先定义的验收条件。

## 22.13 AI Operation Interface

AI 不仅可以开发 GUI，也可以作为 GUI 的使用者。

需要区分两种能力：

| 方向 | 目标 |
|---|---|
| AI Development | AI 创建、修改和验证 GUI |
| AI Operation | AI 理解和操作运行中的 GUI |

AI Operation 支持：

- 查询应用状态。
- 理解界面语义。
- 查询可执行 Action。
- 请求执行 Action。
- 观察执行结果。
- 在授权范围内组织界面。
- 跨应用完成任务。

AI Operation 不应只依赖鼠标和键盘模拟。

它应能通过正式语义接口查询状态和请求 Action，同时保留视觉观察和物理输入能力。

对于没有提供语义接口的旧应用，可以退回屏幕识别和输入模拟。

AI Operation 只能访问被授权的应用能力，不能因为能够理解 GUI 就自动获得应用内部数据或系统权限。

## 22.14 Security and Permissions

AI 开发和操作必须遵循 Neora 的统一安全模型。

区分：

- Development Interface。
- Application Runtime Interface。
- System Administration Interface。

开发环境中的 AI 可以在授权范围内修改、构建、运行和调试。

以下操作需要明确授权：

- 安装系统级组件。
- 修改应用权限。
- 访问其他应用的数据。
- 发布应用。
- 覆盖正式版本。
- 修改系统级 GUI 组件。

所有修改和执行操作应能够追踪来源、主体、权限和结果。

开发环境与生产环境的权限必须明确分离。

---

# 23. 待进一步设计

以下问题尚未形成最终方案，不应视为已经确定。

## 23.1 GUI 基础架构

- Frontend Definition 与 Frontend Instance 的精确 Entity 关系。
- Scene、Window 的所有权和生命周期。
- View 的运行时表示。
- Component 与 View 的实例化关系。
- Application Interface 的精确契约。
- 多窗口与多前端绑定关系。
- 多前端同时活动时的状态协调。

## 23.2 Composition 与 Layout

- 声明式定义与运行时实例之间的映射。
- 增量更新机制。
- 依赖追踪。
- 批量提交和事务边界。
- 布局约束求解体系。
- 布局冲突和失败处理。
- Retained-mode 与 Immediate-mode 的边界。

## 23.3 Rendering

- 多显示器和多 Surface。
- GPU 资源共享。
- Remote Rendering。
- 跨进程渲染。
- 渲染对象与语义对象的映射。

## 23.4 Input 与 Interaction

- 多输入设备协调。
- 焦点模型。
- 多窗口输入路由。
- Gesture 与语义交互映射。
- 输入状态迁移。
- 前端切换期间的输入处理。

## 23.5 Frontend 管理

- 前端选择算法。
- 状态迁移协议。
- 切换失败恢复。
- 热更新与接口兼容。
- 前端隔离和权限模型。

## 23.6 AI-Native Development

- GDM 的具体数据结构和序列化格式。
- GDM 与源代码的映射及一致性规则。
- Semantic Model 的表达规范。
- Component Contract 的完整类型系统。
- Reflection API 的查询协议。
- GDI 的具体接口契约。
- Patch 的操作集合、事务和冲突解决。
- Runtime Observation 的数据结构。
- 视觉验证与语义验证的结合。
- 确定性测试环境。
- AI Agent 的权限、执行边界和审计机制。
- 不透明实现的反射和诊断能力。
- GDM、Semantic Model 与模块 Entity ID 的兼容机制。

## 23.7 诊断与开发工具

- GUI 结构浏览器。
- State 依赖可视化。
- Event 和 Action 追踪。
- Layout 求解诊断。
- Render 性能分析。
- GUI Diff。
- 自动测试生成。
- AI Agent 开发任务记录和回滚。

## 23.8 未来扩展

可能扩展的交互环境：

- Voice。
- Web。
- Remote。
- XR。
- Accessibility Frontend。
- Agent-generated Interface。

这些方向暂不纳入当前 GUI 实现范围，但架构不应阻碍未来扩展。

---

# 24. 当前架构结论

Neora GUI 的核心不是一套跨设备 UI 组件库，而是一套统一的界面对象、行为、运行和开发体系。

其核心架构决定：

1. 统一 API，不强制统一前端代码。
2. Application Core 与 Frontend 分离。
3. GUI 对象采用 Neora Entity。
4. Action 复用 Neora 行为体系。
5. Composition、Layout、Rendering、Input 相互解耦。
6. Environment 驱动设备适配。
7. GUI Runtime 负责运行时协调。
8. GUI Definition Model 统一 GUI 的机器可理解结构。
9. Semantic Model 描述界面与业务行为的语义关系。
10. GUI Development Interface 提供查询、修改、验证和观察能力。
11. AI Development 与 AI Operation 分离，但共享底层语义和反射机制。
12. 所有开发主体使用统一基础接口，并受统一权限体系约束。

最终目标：

**GUI 不仅是人类操作应用的界面，也是机器能够理解、构建、修改、验证和操作的结构化系统。**
