# Neora GUI

**Unified Cross-Device GUI Architecture**

设计纲要 v0.3

## 1. 核心定位

Neora GUI 是 Neora OS 提供的统一图形界面与交互系统。

设计目标：

- 统一手机、平板、桌面等不同设备的 GUI API。
- 允许不同设备采用独立的前端实现。
- 允许多个前端共享同一个 Application Core。
- 支持根据运行环境选择和切换前端。
- 支持多窗口、多显示器和不同输入设备。
- 提供从高层界面组件到低层渲染原语的完整开发能力。
- 保持 GUI 对象模型与 Neora Entity 体系统一。

核心原则：

**统一 API，不强制统一前端实现。**

一个 Application 可以使用一套自适应前端，也可以提供多套平行前端。不同前端可以独立设计、开发、测试、部署和更新，但共享统一的应用数据、状态、行为和系统 API。

GUI 不等同于 Application。Application 不依赖某一个具体界面。

## 2. 总体架构

系统分为四个主要层次：

1. Application Core：应用核心。
2. Frontend：前端实现。
3. GUI Runtime：统一 GUI 运行时。
4. OS Presentation Services：系统呈现服务。

整体结构：

```text
Application
│
├── Application Core
│   ├── State
│   ├── Data
│   ├── Action
│   ├── Handler
│   ├── Resource
│   └── Session
│
└── Frontends
    ├── Mobile Frontend
    ├── Tablet Frontend
    ├── Desktop Frontend
    └── Other Frontends
         │
         ▼
    Unified GUI Runtime
         │
         ▼
    Neora OS Services
        ├── Window
        ├── Display
        ├── Surface
        ├── Input
        └── Compositor
```

上述为逻辑架构，不要求每个部分分别运行在独立进程中。

## 3. 基本对象模型

GUI 对象统一采用 Neora Entity，不另外建立平行的对象体系。

### 3.1 Entity 类型

| Entity | 职责 |
|---|---|
| Application | 应用 |
| Application Core | 应用核心 |
| Frontend | 前端定义 |
| Frontend Instance | 前端运行实例 |
| Scene | 界面场景 |
| Window | 系统窗口 |
| View | 界面描述单元 |
| Component | 可复用界面定义 |
| Slot | 组件内容插入位置 |
| Layout | 空间布局规则 |
| Surface | 图形呈现表面 |
| State | 可变状态 |
| Style | 视觉样式 |
| Resource | 图片、字体、图标等资源 |
| Animation | 动画定义 |
| Event | 已发生的事件 |
| Action | 行为请求 |

以上是逻辑类型，是否全部需要独立 Entity 定义，后续根据运行时需求确定。

### 3.2 对象关系

主要关系：

- Application owns Application Core
- Application owns Frontend
- Frontend creates Frontend Instance
- Frontend Instance presents Scene
- Scene contains Window
- Window presents View
- View contains View
- View uses Layout
- View observes State
- View handles Event
- View requests Action
- Component defines View composition

界面组合关系通常是树状的，但整个 GUI 对象关系是图状的。

多个 View 可以共享 State、Resource 和 Action。

### 3.3 View 与 Component

View 是一次具体的界面描述。

Component 是可复用的界面定义。

Component 可以包含：

- 参数
- Slot
- 内部 View
- State 声明
- Action 声明
- Style
- 默认 Layout

Component 实例化后形成具体的 View 组合。

不要求 Component 必须是特殊的运行时对象。

## 4. Application Core

Application Core 是应用共享的逻辑部分，不依赖任何特定 Frontend。

主要职责：

- 业务逻辑
- 数据管理
- 应用状态
- Action 定义与执行
- 数据持久化
- 网络和系统服务访问
- 应用级任务
- 会话管理

例如文档编辑器：

```text
Document Application
│
├── Document Model
├── Document State
├── Editing Actions
├── File Actions
├── Synchronization
└── Persistence
```

Application Core 不负责决定文档在手机上如何显示，也不负责桌面工具栏如何排列。

## 5. Frontend

Frontend 是一个完整的界面实现单元。

它不只是 Layout，也不只是主题。

Frontend 可以独立定义：

- View
- Component
- Navigation
- Layout
- Interaction
- Animation
- Presentation State
- 界面资源

### 5.1 多前端

一个 Application 可以包含任意数量的 Frontend。

例如：

```text
Document Application
│
├── Application Core
│
├── Mobile Frontend
│
├── Tablet Frontend
│
└── Desktop Frontend
```

三套前端可以完全不同，但操作的是同一个文档模型，调用同一套编辑 Action。

不要求必须提供三套前端，也不要求每套前端完全独立。

允许：

- 一套前端适配所有设备。
- 手机和平板共用一套前端，桌面使用另一套。
- 手机、平板、桌面分别实现。
- 一个应用包含其他专用前端。

### 5.2 Frontend Contract

每个 Frontend 遵循统一的前端契约。

```text
Frontend
    Identity
    Compatibility
    Requirements
    Lifecycle
    Presentation
    StateMapping
```

| 属性 | 含义 |
|---|---|
| Identity | 前端 Entity ID |
| Compatibility | 适用环境条件 |
| Requirements | 必需系统能力 |
| Lifecycle | 前端生命周期 |
| Presentation | 界面入口 |
| StateMapping | 状态保存与恢复规则 |

Compatibility 描述适用条件，Requirements 描述必需能力，两者不能混为一谈。

## 6. Frontend Manager

Frontend Manager 负责前端选择、生命周期管理和切换。

### 6.1 前端选择

前端选择依据：

- 当前运行环境
- 可用系统能力
- 前端兼容性
- 应用优先级
- 用户或应用的显式选择

选择过程：

1. 排除不满足必要能力的前端。
2. 排除不满足兼容性约束的前端。
3. 计算当前环境的适配程度。
4. 根据应用声明的优先级选择。
5. 没有合适前端时，使用声明的默认回退前端。

前端可以显式请求使用某个实现，但系统仍需检查必要能力。

### 6.2 前端生命周期

```text
Available
    ↓
Selected
    ↓
Initialized
    ↓
Active
    ↓
Suspended
    ↓
Resumed
    ↓
Released
```

Suspended 和 Released 不同：

- Suspended：保留可恢复状态，暂时停止活动。
- Released：释放运行资源，需要时可以重新创建。

建议接口：

```text
Frontend
    initialize(context)
    activate(context)
    suspend()
    resume(context)
    save_state()
    restore_state(state)
    release()
```

上述是逻辑接口，不要求每次都执行完整的初始化和销毁。

### 6.3 前端切换

前端切换由 Frontend Manager 协调。

```text
Environment Change
        ↓
Frontend Manager
        ↓
Evaluate Compatibility
        ↓
Select Target Frontend
        ↓
Prepare Target Frontend
        ↓
Transfer Presentation State
        ↓
Activate Target Frontend
        ↓
Release / Suspend Old Frontend
```

采用准备、提交、清理三个阶段：

| 阶段 | 工作 |
|---|---|
| Prepare | 创建新前端、加载资源、恢复状态 |
| Commit | 将呈现权切换给新前端 |
| Cleanup | 暂停或释放旧前端 |

先准备新前端，再切换显示，最后处理旧前端。

Prepare 失败时继续使用旧前端。

Commit 失败时也应保留旧前端的可恢复状态。

前端切换不要求重启 Application Core。

## 7. 状态模型

状态分为四类：

| 状态 | 所属 | 示例 |
|---|---|---|
| Application State | 应用核心 | 当前文档、用户数据 |
| Session State | 应用会话 | 当前工作任务、活动上下文 |
| Presentation State | 前端 | 侧栏展开、工具栏位置 |
| Ephemeral State | 界面实例 | 鼠标悬停、按压状态 |

前端切换时：

- Application State 必须保持。
- Session State 原则上保持。
- Presentation State 由新前端映射或恢复。
- Ephemeral State 通常不迁移。

前端可以定义自己的状态迁移规则。

不要求不同前端的界面状态完全对应。

State 是独立 Entity，不与 View 生命周期绑定。

支持：

- 临时状态
- 场景状态
- 应用状态
- 持久化状态
- 共享状态

持久化是额外的存储能力，不是 State 的默认属性。

## 8. Application Interface

Frontend 不直接访问 Application Core 的所有内部对象，而是通过统一的 Application Interface 使用应用能力。

```text
Application Interface
    State Access
    Action Requests
    Data Queries
    Resource Access
    Event Subscription
    Session Management
```

例如：

```swift
struct DocumentFrontend {
    let app: ApplicationInterface

    func save() {
        app.request(SaveDocument())
    }

    func loadDocument(_ id: EntityID) {
        app.query(DocumentQuery(id))
    }
}
```

接口可以在进程内调用，也可以跨进程调用。

不将其限定为 RPC。

不同语言实现的前端可以使用相同的接口契约。

## 9. Composition API

采用声明式界面组合。

API 形式示意：

```swift
Window {
    VStack(spacing: 12) {
        Text("Hello Neora")
            .font(.title)

        Button("Submit") {
            submit()
        }
    }
    .padding()
}
```

此处仅示意高层 API 形式，不限定 Swift 语法。

### 9.1 基本组合原语

| 原语 | 用途 |
|---|---|
| Group | 逻辑组合，不产生独立布局 |
| Stack | 单方向排列 |
| Grid | 网格排列 |
| Overlay | 重叠排列 |
| Scroll | 可滚动区域 |
| Clip | 裁剪 |
| Transform | 几何变换 |
| Canvas | 自定义绘制区域 |
| Portal | 跨组合层级呈现内容 |

这些原语原则上都是普通 Component，不要求特殊内核支持。

### 9.2 Slot

Component 可以定义内容插槽：

```swift
Component Card {
    Slot header
    Slot content
    Slot footer
}
```

调用：

```swift
Card {
    header: Text("Title")
    content: Text("Description")
    footer: Button("OK")
}
```

Slot 可以具有默认内容，也可以允许调用方替换。

### 9.3 动态组合

支持条件组合：

```swift
if state.isLoading {
    ProgressIndicator()
} else {
    ContentView()
}
```

支持动态列表：

```swift
ForEach(items) { item in
    ItemView(item)
}
```

运行时应支持增量更新，不要求整个界面重新创建。

## 10. Environment API

Environment 是 GUI Runtime 提供的运行环境描述。

不根据设备名称决定布局，而是根据实际可用空间、输入能力和显示环境进行适配。

### 10.1 环境对象

```text
Environment
    WindowEnvironment
    DisplayEnvironment
    InputEnvironment
    DevicePosture
    Capabilities
```

主要属性：

| 属性 | 含义 |
|---|---|
| availableSize | 当前可用空间 |
| safeArea | 安全区域 |
| displayScale | 显示缩放比例 |
| orientation | 当前方向 |
| displayRegions | 可用显示区域 |
| inputDevices | 可用输入设备 |
| pointer | 指针输入能力 |
| keyboard | 物理键盘能力 |
| touch | 触摸能力 |
| posture | 折叠设备姿态 |
| windowMode | 窗口运行模式 |

必须区分：

- Device：物理设备。
- Display：显示设备。
- Window：应用窗口。
- Viewport：具体界面可用区域。

四者不能混为一谈。

### 10.2 自适应布局

Layout 可以根据实际空间选择布局策略。

```swift
AdaptiveLayout {
    Compact {
        VStack {
            Sidebar()
            Content()
        }
    }

    Medium {
        HStack {
            Sidebar()
            Content()
        }
    }

    Expanded {
        HStack {
            Sidebar()
            Content()
            Inspector()
        }
    }
}
```

Compact、Medium、Expanded 是空间类别，不是设备类别。

支持自定义断点。

同时支持局部空间判断：

```swift
Container {
    AdaptiveLayout {
        // 根据 Container 实际获得的空间布局
    }
}
```

不能只在 Window 层判断一次，因为同一个窗口里的不同 View 可能拥有不同的可用空间。

### 10.3 典型适配

- 手机全屏：单栏布局。
- 手机横屏：可能使用双栏布局。
- 平板分屏：根据实际窗口宽度调整。
- 桌面小窗口：可以使用紧凑布局。
- 桌面最大化：可以使用多栏布局。
- 折叠屏：根据显示区域和铰链遮挡调整。

系统不强制应用采用某一种布局。

## 11. Input 与 Event API

输入设备与界面事件分离。

输入设备产生原始输入，系统将其转换为语义事件。

### 11.1 输入类型

- Keyboard
- Pointer
- Touch
- Pen
- Gamepad
- Accessibility Input

不将鼠标和触摸设计为两套互不兼容的 API。

### 11.2 语义交互

统一提供：

```text
Activate
Select
Navigate
Scroll
Drag
Drop
Resize
Context
Focus
Edit
```

### 11.3 Event 类型

```text
PointerEvent
KeyboardEvent
FocusEvent
GestureEvent
ScrollEvent
WindowEvent
DragEvent
```

### 11.4 事件传播

采用三个阶段：

1. Capture：从祖先向目标传播。
2. Target：目标处理。
3. Bubble：从目标向祖先传播。

事件处理可以：

- 继续传播
- 阻止传播
- 标记已处理
- 请求默认行为

### 11.5 Hit Testing

Hit Testing 独立于 Renderer。

Renderer 可以提供几何数据，但交互系统负责判断输入命中的交互目标。

支持：

- 矩形命中
- 路径命中
- 自定义命中
- 穿透
- 命中优先级

### 11.6 设备输入映射

| 操作 | 手机 | 平板 | 桌面 |
|---|---|---|---|
| Activate | 点击 | 点击 | 鼠标点击 / Enter |
| Select | 触摸 | 触摸 / 鼠标 | 鼠标 / 键盘 |
| Context | 长按 | 长按 / 右键 | 右键 / 菜单键 |
| Navigate | 手势 | 手势 / 键盘 | 键盘 / 鼠标 |
| Drag | 手指拖动 | 触摸 / 鼠标 | 鼠标拖动 |
| Resize | 通常不提供 | 可选 | 窗口调整 |

开发者主要处理语义交互，特殊场景才访问物理输入事件。

## 12. Navigation API

导航不能假设手机只有页面栈、桌面只有窗口。

统一采用 Navigation 抽象。

```swift
Navigation {
    Destination("Home") {
        HomeView()
    }

    Destination("Documents") {
        DocumentList()
    }

    Destination("Settings") {
        SettingsView()
    }
}
```

由 Navigation Runtime 根据环境决定呈现方式：

- Compact：单页面导航、返回栈。
- Medium：侧边导航或双栏。
- Expanded：持久侧边栏、多区域导航。

开发者可以指定导航策略，但不必为不同设备重写业务逻辑。

不同 Frontend 也可以使用完全不同的 Navigation 实现。

## 13. Window API

Window 是系统级 Entity，不是普通 View。

统一支持：

- 创建和销毁
- 移动和调整尺寸
- 最大化和最小化
- 全屏
- 多窗口
- 窗口分组
- 模态窗口
- 窗口层级
- 独立 Surface

示例：

```swift
Application {
    Window("Main") {
        MainView()
    }

    Window("Inspector") {
        InspectorView()
    }
}
```

手机也使用统一的 Window 抽象，具体窗口行为由系统能力决定。

| 能力 | 手机 | 平板 | 桌面 |
|---|---|---|---|
| Window | 支持 | 支持 | 支持 |
| 多窗口 | 系统决定 | 支持 | 支持 |
| Resize | 受限 | 视模式而定 | 支持 |
| Minimize | 系统管理 | 系统管理 | 支持 |
| Fullscreen | 支持 | 支持 | 支持 |
| Window Group | 系统管理 | 支持 | 支持 |

### 13.1 多窗口与多前端

一个 Application 可以同时运行多个 Frontend，也可以同时运行多个 Window。

两者不是一回事。

```text
Application
│
├── Application Core
│
├── Frontend Instance A
│   ├── Window A1
│   └── Window A2
│
└── Frontend Instance B
    ├── Window B1
    └── Window B2
```

Frontend Definition 是实现定义。

Frontend Instance 是实际运行实例。

同一个 Frontend Definition 可以创建多个 Instance。

同一个 Application 可以同时运行不同的 Frontend Definition。

## 14. Layout API

Layout 独立于 View 和 Renderer。

布局系统负责计算几何关系，不负责绘制。

### 14.1 基本接口

```text
Layout
    measure(children, constraints) -> Size
    arrange(children, bounds) -> Placements
```

其中：

- Constraints：可用空间约束。
- Size：测量结果。
- Bounds：布局区域。
- Placements：子元素的位置和尺寸。

### 14.2 约束模型

支持：

- Fixed：固定尺寸
- Min / Max：尺寸范围
- Fit：适应内容
- Fill：填充可用空间
- Fraction：比例分配
- AspectRatio：宽高比
- Intrinsic：内容固有尺寸

同时支持：

- 水平与垂直布局
- 网格
- 流式布局
- 绝对定位
- 相对定位
- 自定义布局算法

每个 Layout 自己定义约束求解规则。

布局冲突必须有确定的处理结果，不能依赖未定义行为。

## 15. Rendering API

View 描述内容，Renderer 决定如何呈现。

### 15.1 渲染原语

| 原语 | 用途 |
|---|---|
| Rect | 矩形 |
| Path | 路径 |
| Text | 文字 |
| Image | 图片 |
| Shape | 几何图形 |
| Layer | 独立合成层 |
| Effect | 图形效果 |
| Surface | 图形输出表面 |

### 15.2 Renderer

```text
Renderer
    create_surface()
    update_scene()
    render()
    release()
```

支持多种实现：

- GPU Renderer
- Software Renderer
- Remote Renderer
- Specialized Renderer

应用不需要知道具体使用哪种 Renderer。

### 15.3 自定义绘制

提供 Canvas：

```swift
Canvas { context, size in
    context.fill(
        Rect(0, 0, size.width, size.height),
        color: .blue
    )
}
```

Canvas 不是所有自定义界面的唯一扩展方式。

复杂控件还应能实现自己的布局、渲染和交互逻辑。

## 16. State API

State 是独立 Entity，不是 View 的私有属性。

```swift
let count = State(0)

Button("Increment") {
    count.value += 1
}

Text(count.value)
```

### 16.1 状态能力

View 可以：

- 创建 State
- 持有 State 引用
- 观察 State
- 修改具有写权限的 State
- 派生计算状态

多个 View 可以共享同一个 State。

### 16.2 响应式更新

状态发生变化后：

1. 确定受影响的依赖。
2. 标记相关 View。
3. 重新计算必要的组合和布局。
4. 更新渲染数据。
5. 提交新的显示结果。

不应该因为一个数字变化就重新构建整个窗口。

## 17. Action API

GUI 使用 Neora 统一的 Action 体系。

例如：

```text
Button
    on_activate -> Action
```

Action 可以：

- 直接由 Handler 执行。
- 通过系统调度执行。
- 请求其他 Entity 提供服务。
- 异步执行。
- 返回结果。
- 被取消。

示例：

```swift
Button("Save") {
    SaveDocument(documentID)
}
```

SaveDocument 是 Action，而不是必须绑定到某个按钮回调的函数。

### 17.1 Event 与 Action

| Event | Action |
|---|---|
| 描述已经发生的事情 | 请求执行某项行为 |
| 由系统或实体产生 | 由调用方请求 |
| 参与事件传播 | 进入 Action 执行体系 |
| ButtonActivated | SaveDocument |

## 18. Style API

Style 与 View 分离。

支持：

- 字体
- 颜色
- 背景
- 边框
- 圆角
- 阴影
- 透明度
- 间距
- 主题
- 状态样式

采用组合式 Modifier：

```swift
Text("Hello")
    .font(.title)
    .foreground(.primary)
    .background(.surface)
    .padding(12)
```

Style 优先级：

1. View 显式指定。
2. Component 默认值。
3. 继承的 Style。
4. Theme 默认值。
5. 系统默认值。

Theme 是独立 Entity，可以在运行时切换。

## 19. Animation API

Animation 不局限于 View 转场。

任何允许动画化的属性都可以参与动画。

```swift
withAnimation(.spring(duration: 0.3)) {
    state.expanded = true
}
```

支持：

- Tween Animation
- Spring Animation
- Keyframe Animation
- Transition
- Timeline Animation
- Gesture-driven Animation

Animation 可以驱动：

- 位置
- 尺寸
- 颜色
- 透明度
- Transform
- 自定义属性

动画系统与渲染系统分离，Renderer 负责最终呈现。

## 20. Resource 与显示单位

统一采用逻辑单位，而非物理像素。

要求：

- 布局尺寸与显示密度分离。
- 字体支持动态缩放。
- 图片支持多分辨率和矢量资源。
- 安全区域由系统提供。
- 支持不同屏幕比例和显示区域。
- 资源可以由多个 Frontend 共享。

开发者不应需要针对每种屏幕分辨率制作独立布局。

## 21. Accessibility API

辅助访问是 GUI 的基础能力，不是后期附加功能。

每个交互元素可以提供语义描述：

```swift
Button("Delete") {
    DeleteItem(itemID)
}
.accessibilityLabel("Delete item")
.accessibilityHint("Permanently deletes this item")
```

支持：

- 语义树
- 屏幕阅读器
- 键盘导航
- 焦点顺序
- 高对比度
- 动态字体
- 辅助输入设备

Accessibility 使用独立的语义描述，不依赖视觉树推断全部信息。

## 22. Runtime

GUI Runtime 负责把上述 API 转换为实际执行。

主要流程：

```text
Input / State / Action
        ↓
Dependency & Event Processing
        ↓
Composition Update
        ↓
Layout Calculation
        ↓
Render Update
        ↓
Compositor
        ↓
Display
```

### 22.1 执行原则

- 支持增量更新。
- 支持异步布局和资源加载。
- 渲染与应用逻辑解耦。
- 不允许阻塞输入处理。
- 长时间任务不能占用 UI 执行线程。
- 支持多个窗口独立更新。
- 支持远程 Surface 和远程呈现。

### 22.2 线程模型

| 执行环境 | 职责 |
|---|---|
| UI Scheduler | 界面状态与事件协调 |
| Layout Worker | 布局计算 |
| Render Worker | 渲染准备 |
| GPU Queue | GPU 执行 |
| Compositor | 系统合成 |
| Application Workers | 应用任务 |

以上是逻辑职责，不强制一项职责对应一个线程。

## 23. 扩展机制

GUI 应允许开发者扩展，而不是只能使用官方组件。

扩展点：

| 扩展接口 | 能力 |
|---|---|
| Component Provider | 自定义组件 |
| Layout Provider | 自定义布局 |
| Renderer Provider | 自定义渲染 |
| Input Handler | 自定义输入处理 |
| Event Handler | 自定义事件处理 |
| State Provider | 自定义状态来源 |
| Animation Provider | 自定义动画 |
| Accessibility Provider | 自定义语义能力 |

扩展实现通过 Entity ID 确定。

接口定义与具体实现分离。

不要求所有扩展都运行在同一个进程中。

## 24. 前端独立部署与更新

Frontend 是独立的可部署模块。

```text
Document Application
│
├── Core Entity
│
├── Mobile Frontend Entity
│
├── Tablet Frontend Entity
│
└── Desktop Frontend Entity
```

各前端可以拥有独立的：

- 代码
- 资源
- 依赖
- 入口
- 兼容性声明
- 实现模块

但共享同一个 Application Core。

前端可以单独更新，不要求整个应用一起重新发布。

应用开发者可以先发布桌面版本，再逐步增加移动端版本。

### 24.1 运行隔离

支持两种运行方式：

| 模式 | 特点 | 适用场景 |
|---|---|---|
| In-process | 直接调用，开销低 | 普通应用 |
| Isolated | 独立执行环境，故障隔离 | 高复杂度或不可信前端 |

系统不强制每个前端独立进程。

接口契约应允许以后将前端迁移到独立进程，而不改变应用的基本模型。

## 25. 统一架构原则

### 25.1 API Unification

所有设备使用同一套 GUI API，不设置独立的移动端、平板和桌面 API。

### 25.2 Frontend Independence

前端可以独立设计、开发、测试、部署和更新。

### 25.3 Application Consistency

不同前端遵循统一的应用数据、行为和状态契约。

### 25.4 Environment Independence

应用不依赖设备类型编写布局，而是依据实际环境和能力适配。

### 25.5 Adaptive Composition

同一界面内容可以根据空间改变组合、排列和呈现方式。

### 25.6 Input Independence

界面语义不依赖某一种特定物理输入设备。

### 25.7 Capability-based Adaptation

系统能力不足时允许降级，但不改变应用的基本对象模型。

### 25.8 Runtime Adaptability

运行时可以根据环境变化选择或切换前端，切换失败时有明确的回退策略。

## 26. 扩展方向

Frontend 是一般性概念，不限定为传统 GUI。

未来可以扩展：

- Voice Frontend：语音交互。
- Web Frontend：浏览器交互。
- Remote Frontend：远程呈现。
- XR Frontend：空间交互。
- Accessibility Frontend：辅助交互。

它们可以共享同一个 Application Core。

这意味着统一 GUI API 可以进一步演变为统一的 Application Presentation API。

GUI 是其中一种呈现形式。

以上扩展暂不纳入本版 GUI 的实现范围。

## 27. 待研究问题

### 27.1 对象模型

- Frontend Definition 与 Instance 的精确 Entity 关系。
- Scene 与 Window 的所有权和生命周期。
- View 的运行时表示。
- Component 与 View 的实例化关系。

### 27.2 多前端

- Application Interface 的精确接口。
- 多窗口与多前端的绑定关系。
- 前端选择算法。
- 前端状态迁移协议。
- 前端切换期间的输入、焦点和动画处理。
- 多个前端同时活动时的状态协调。

### 27.3 运行时

- 声明式描述与运行时实例的关系。
- 是否采用独立的中间层。
- 增量更新算法。
- 依赖追踪与批量提交。
- 事务边界。
- 跨线程和跨进程状态一致性。

### 27.4 布局与渲染

- 传统约束布局、Flex 与 Constraint Solver 的组合。
- retained-mode 与 immediate-mode 的边界。
- 多显示器与多 Surface 管理。
- GPU 资源共享。
- 远程渲染机制。

### 27.5 系统集成

- 前端权限与安全隔离。
- 跨应用嵌入。
- 输入隔离与可信呈现。
- 前端热更新与接口兼容。
- GUI 诊断、事件追踪和渲染分析。

---

## 28. 当前架构结论

Neora GUI 采用统一的跨设备 API 和多前端架构。

核心设计：

1. Application 不等同于某一个界面。
2. 一个 Application 可以包含多个 Frontend。
3. Frontend 可以独立实现、部署和更新。
4. 不同 Frontend 共享 Application Core。
5. 所有 Frontend 使用统一 GUI API。
6. 前端选择依据环境、能力和兼容性。
7. 前端切换不要求重启 Application Core。
8. 一个 Application 可以同时运行多个 Frontend Instance。
9. GUI Runtime 与系统呈现服务分离。
10. GUI 对象统一采用 Neora Entity 模型。

**最终目标：应用逻辑与呈现实现解耦，GUI API 与设备形态解耦，前端实现与具体运行环境解耦。**

手机、平板、桌面以及未来其他交互设备，均属于同一套 Application 与 GUI 架构。 
