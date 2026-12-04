# Neora OS（nos）架构规范 v0.4

**Global Entity-Centric Operating System**

**状态**：架构设计稿  \
**日期**：2026-11-30\
**原理**：principle-of-os.md v0.2（操作系统原理——从「事物原理」到系统设计的推导）

## 1. 核心定位

Neora 是一种以全局 Entity 为基本组织单位、以分布式同步与按需召回为核心机制的操作系统。

Neora 不再以传统文件—目录树作为底层对象组织模型，而是以稳定的全局 Entity ID 组织数据、资源、属性、行为及运行时对象。

### 1.1 核心设计原则

1. **身份与位置分离**：Entity 具有稳定的逻辑身份，不依赖路径、名称或物理节点地址。
2. **统一对象模型**：系统中的基本对象统一表示为 Entity。
3. **接口与实现分离**：Action 定义行为契约，具体模块提供实现。
4. **存储与访问分离**：Block / Stream 描述存储组织方式，访问行为由 Action 表达。
5. **局部演化与全局共享**：支持对象状态变化及不可变内容的跨节点共享。
6. **同步与召回驱动**：通过主动同步、按需召回及分级缓存支持分布式访问。
7. **命名空间解耦**：人类使用的目录、名称和视图属于上层组织方式，不构成底层 Entity 身份。
8. **逻辑统一，实现内联**：API 层维持统一对象模型，内核可以采用紧凑结构和内联优化。
9. **职责保持简单**：内核提供基础设施，复杂关系查询、事务和业务策略由上层系统或应用承担。

## 2. Entity 基本模型

### 2.1 Entity 定义

一切系统对象均以 Entity 表示。

包括但不限于：

- 数据与资源；
- Tag；
- Class；
- Action；
- Account；
- Station；
- Environment；
- Workspace；
- Library；
- 其他系统对象及应用对象。

Tag 本身也是 Entity。

### 2.2 Entity ID

每个 Entity 拥有唯一、稳定的全局身份。

基本要求：

- ID 在 Entity 生命周期内保持不变；
- ID 不随内容变化、引用变化或物理位置迁移而改变；
- ID 使用固定长度的不透明字节表示；
- 上层不得依赖 ID 的数值大小或顺序推断语义；
- ID 表示身份，不直接承担访问授权职责。

初期可以采用中心化权威分配，并支持向 Station 批量签发 ID，以支持离线创建。

具体 ID 二进制布局待定。

### 2.3 Entity 的属性与关系

Entity 的属性和关系通过 Tag 描述。

Tag 具有独立 Entity 身份，可以被引用、共享和复用。

核心 Tag 包括：

| Tag | 含义 |
|---|---|
| id | Entity 的唯一身份 |
| class | Entity 的语义分类 |
| kind | Entity 的结构或组织类型 |
| name | 人类可读名称 |
| owner | 归属账户 |
| tags | 自定义属性与关系集合 |

除 ID 外，其他 Tag 均可选。

Tag 的具体编码、存储与查询方式待定。

### 2.4 Entity 的结构与可变性

Block 与 Stream 是两种存储组织模式，不是互斥的对象类别，也不要求作为 OS 公开接口。

**Block**

- 以独立、不可变的数据块为基本单位；
- 内容确定后保持不变；
- 内容发生变化时，创建新的 Block；
- 引用关系可以变化，不影响原 Block 的不可变性；
- 适合内容共享、去重及分布式传输。

**Stream**

- 以连续字节流为基本单位；
- 可以是动态的、可增长的 Stream；
- 也可以是已经确定的、不可变的 Stream；
- 适合连续数据及流式存储。

Block 与 Stream 是存储实现可以采用的组织方式。内核可以利用其特性，但不必将其作为特殊系统调用接口暴露。

### 2.5 生命周期与删除

Entity 的逻辑注销与物理回收分离。

- 删除操作使 Entity 进入注销状态；
- 注销后阻止正常的全局召回；
- 各节点和缓存可以异步回收物理数据；
- 不保证离线节点副本立即完成物理抹除。

具体注销协议和回收机制待定。

## 3. Class、Tag 与 Action

### 3.1 Class

Class 是描述 Entity 语义分类的 Entity。

Class 可以声明其支持的 Actions，通过引用对应的 Action Entity 表达。

Class 不负责定义 Action 的具体实现。

### 3.2 Action

Action 是描述行为及其调用契约的 Entity。

Action 定义至少包括：

- 行为接口；
- 参数与返回值约定；
- ABI 定义；
- 行为语义。

Action 的完整定义包含 ABI。

**ABI 不同，Action 就不同。** 即使两个 Action 的业务语义相同，只要 ABI 定义不同，也不能视为同一个 Action。

Action 可以被多个 Class 复用。

Action 是行为类 Entity 的共同父类，此项暂定，保留后续调整可能。

### 3.3 推荐 ABI 规约

Neora 系统提供推荐的 ABI 规约。

其目的在于形成统一的实现约定，降低模块之间的互操作成本。

推荐 ABI 规约不等同于 Action 定义本身。Action 仍然必须明确其 ABI；不同 ABI 对应不同 Action。

具体 ABI 规约及兼容策略待定。

## 4. Action 与实现模块

### 4.1 接口与实现分离

Action Entity 定义接口契约。

实现模块负责提供具体执行入口。

两者具有不同职责：

| 对象 | 职责 |
|---|---|
| Action Entity | 定义行为契约及 ABI |
| Library Entity | 标识动态库及其具体版本 |
| 导出函数 | 提供 Action 的实现入口 |
| Runtime | 负责模块装载及调用执行 |

动态库导出函数不负责重新定义 Action 的接口契约。

### 4.2 动态库与 Action 的关系

动态库可以实现一个或多个 Action。

一个 Action 的实现可以由不同动态库提供，但这不意味着系统必须建立多实现竞争或自动替换机制。

不同应用可以直接引用各自需要的 Library Entity。

普通终端应用通常固定引用具体的 Library Entity ID。

### 4.3 动态库身份与版本

动态库通过 Library Entity ID 确定身份。

不同版本的动态库具有不同的 Entity ID。

不可变代码固定引用 Library Entity ID，即可固定其直接依赖的具体动态库版本。

不额外要求建立独立的版本选择机制。

### 4.4 动态库依赖

动态库之间的依赖通过 Entity 引用关系表达。

例如：

```text
Application
  ├── Library A
  │     ├── Library B
  │     └── Library C
  └── Library D
        └── Library B
```

依赖关系本身不要求固定整个传递依赖闭包。

使用者可以只固定直接依赖，也可以自行固定完整依赖闭包。

系统提供确定性引用能力，不强制所有使用者采取相同的依赖固定策略。

依赖兼容性由相应模块的维护者负责。

### 4.5 静态引用与动态引用

两种引用方式均支持。

**静态引用**

- 在编译时确定 Action Entity ID；
- 适合依赖关系明确的常规应用。

**动态引用**

- 在运行时确定 Action Entity ID；
- 适合插件、扩展及运行时选择行为的场景；
- 预计使用频率低于静态引用。

两者引用的都是同一种 Action Entity，不构成不同的 Action 类型。

## 5. 动态库运行机制

### 5.1 装载

动态库装载由 Runtime 负责。

装载过程沿用传统动态库机制，包括：

- 获取代码；
- 映射内存；
- 重定位；
- 解析外部符号；
- 绑定实现入口；
- 执行模块初始化。

Entity 引用与实际装载是两个不同的过程。

存在 Library Entity 引用不意味着必须立即将其装载到内存。

### 5.2 初始化与终止

动态库初始化及终止机制与传统系统一致。

包括：

- 装载时初始化；
- 卸载时终止；
- Constructor / Destructor；
- 模块级静态对象及其生命周期。

Neora 不另行发明动态库初始化和终止机制。

### 5.3 动态库与进程

动态库与进程的关系沿用传统系统。

- 同一动态库可以被多个进程使用；
- 不同进程具有各自的模块数据和运行状态；
- 代码段可以在满足条件时共享；
- 进程地址空间隔离由 Process 负责。

内存隔离属于进程机制，不作为动态库机制单独设计。

### 5.4 卸载

动态库卸载条件与传统系统一致。

需要考虑：

- 是否仍有执行中的调用；
- 是否仍有线程使用模块代码；
- 是否仍有相关资源或引用；
- 是否可以安全执行终止流程。

Neora 不另行建立动态库卸载规则。

## 6. 核心账户与运行环境

### 6.1 Account

Account 表示权限与资源归属主体。

带有 owner Tag 的组织账户可以构成层级归属关系。

User 不作为独立 Class，而是没有 owner Tag 的顶层 Account。

### 6.2 Environment

Environment 表示归属于 User 的持久化配置及工作环境状态。

Environment 可以跨 Station 持续存在。

### 6.3 Station

Station 表示物理设备或计算节点。

一个 Station 可以承载多个运行实例。

### 6.4 Workspace

Workspace 是 User 登录 Station 后，根据其 Environment 建立的运行实例。

Workspace 绑定特定 User 与 Station。

Workspace 承载运行时上下文，不代替 Environment 保存持久化状态。

用户退出时，对应 Workspace 可以被销毁。

## 7. 运行与执行体系

本节区分行为定义、行为请求、具体执行及执行环境。

### 7.1 Action Request

Action Request 表示一次行为请求。

它表达需要执行的行为及其请求内容。

具体结构待设计。

### 7.2 Execution

Execution 表示一次具体执行。

它对应一次实际发生的执行过程，不等同于 Action 定义或 Action Request。

具体结构待设计。

### 7.3 Handler

Handler 是独立的执行实现实体。

它承担具体执行实现职责，不与 Action Entity 的接口定义混为一体。

其注册、发现和绑定方式待设计。

### 7.4 Runtime

Runtime 负责运行时行为，包括动态库装载及 Action 调用执行等。

Runtime 的完整职责边界，以及它与 Process、Execution、Handler 的关系，仍待进一步设计。

## 8. 标准会话与访问流程

一次典型的跨节点资源访问：

1. **Station.Signin**：认证身份并加载 User.Environment，创建 Workspace。
2. **Recall**：根据全局 Entity ID 定位资源，建立本地可达性，并按需拉取数据。
3. **Action 执行**：通过当前 Workspace 上下文发起相应行为，对目标 Entity 执行操作。
4. **Station.Signout**：将会话变更写回 Environment，完成必要的记录，销毁对应 Workspace。

Recall 负责资源发现与缓存拉取，不直接承担访问授权职责。

访问控制由独立的策略与凭证机制处理。

## 9. 分布式机制与存储

### 9.1 主动同步

关键生命周期事件可以跨节点传播。

具体同步范围、协议及一致性要求待定。

### 9.2 按需召回

通过全局 Entity ID 定位资源。

在需要访问时，按需获取相应数据。

### 9.3 分级缓存

系统可以在多个层级设置缓存。

缓存是访问性能基础设施，不改变 Entity 的逻辑身份。

### 9.4 Block 与 Stream 的物理实现

底层存储可以根据数据规模、访问方式和实现条件选择合适的布局。

Block 与 Stream 的存储组织特性可以被内核和存储实现利用，但不要求向上层暴露专门的存储策略接口。

具体物理布局与优化方式由实现决定。

## 10. 命名空间与传统系统兼容

人类可读的目录、名称和层级组织属于上层视图。

它们不构成 Entity 的底层身份体系。

传统文件系统及 POSIX、网络程序可以通过兼容层映射到 Neora 的对象和行为模型。

具体兼容接口待设计。

## 11. 当前设计边界

以下事项明确不作为当前架构的额外机制：

1. 不将 Block / Stream 强制定义为 OS 公开接口。
2. 不为存储模式增加独立的 Storage Policy 机制。
3. 不要求内核根据对象行为自动推断最优存储模式。
4. 不为动态库增加独立的多实现竞争机制。
5. 不强制固定完整的传递依赖闭包。
6. 不将进程内存隔离归入动态库机制。
7. 不为动态库重新设计初始化、终止和卸载规则。
8. 不将不同 ABI 的接口视为同一个 Action。

## 12. 后续设计任务

### P0：基础契约

- [ ] Entity ID 的二进制布局与分配协议。
- [ ] Tag 的编码、引用和存储规则。
- [ ] Class 与 Action 的完整定义。
- [ ] Action ABI 的规范及推荐规约。
- [ ] Action Request 的结构。
- [ ] Execution 的结构。

### P1：运行时

- [ ] Handler 的定义、发现及绑定。
- [ ] Runtime 的职责边界。
- [ ] Process 与 Runtime 的关系。
- [ ] 动态库装载和 Action 调用的具体接口。
- [ ] 动态 Action 引用的运行时解析方式。

### P1：基础系统

- [ ] Entity 持久化机制。
- [ ] Entity 删除与物理回收协议。
- [ ] Workspace 生命周期。
- [ ] Station 与 Environment 的交互。
- [ ] 分布式同步和 Recall 协议。
- [ ] 最小单机原型。

### P2：兼容与优化

- [ ] Block / Stream 的物理存储实现。
- [ ] 分级缓存策略。
- [ ] 传统文件系统及 POSIX 兼容层。
- [ ] 分布式存储优化。
- [ ] 性能与资源管理。

---

## 附录 A：核心术语

| 术语 | 定义 |
|---|---|
| Entity | Neora 的基本对象单位 |
| Entity ID | Entity 的稳定全局身份 |
| Tag | 描述 Entity 属性或关系的 Entity |
| Class | 描述 Entity 语义分类的 Entity |
| Action | 定义行为及其 ABI 契约的 Entity |
| Action Request | 一次行为请求 |
| Execution | 一次具体执行 |
| Handler | 独立的执行实现实体 |
| Runtime | 运行时环境及执行管理机制 |
| Library | 动态库对应的 Entity |
| ABI | Action 的二进制调用接口定义 |
| Block | 独立、不可变的数据块存储模式 |
| Stream | 连续字节流存储模式 |
| Account | 权限与资源归属主体 |
| Environment | 持久化配置与工作环境状态 |
| Station | 物理设备或计算节点 |
| Workspace | User 在 Station 上的运行实例 |
| Recall | 根据 Entity ID 定位并按需获取资源 |
| Execution | 一次具体行为执行过程 |

---

# Neora OS：ELF 与 Action 的链接机制

**设计补丁 v0.1**

## 1. 设计目标

Neora 沿用 ELF 现有的目标文件、动态链接、符号表、重定位和装载机制。

核心调整是将传统符号名称寻址改为 Entity ID 寻址，使 Action Entity ID 成为行为接口的权威身份，使 ELF Entity ID 确定具体二进制实现。

不重新设计编译器、连接器和动态链接器的基本工作流程。

## 2. 身份与编码

### 2.1 Action ID

- Action 使用全局唯一的 Entity ID。
- ID 长度为 128 bit。
- ELF Symbol Name 使用 Action ID 的 Base64URL 无填充编码。
- 编码长度固定为 22 个字符。
- 编码无损，不包含 NUL 字符。
- Symbol 直接代表 Action ID，不需要额外映射表。

### 2.2 ELF Entity ID

- ELF Entity 使用全局唯一的 Entity ID。
- ELF Entity ID 标识具体二进制对象。
- ELF Entity ID 用于确定链接所采用的具体实现。
- ELF Entity ID 与 Action ID 职责不同。

## 3. Symbol 机制

沿用 ELF 原有 Symbol 机制。

| 项目 | Neora 语义 |
|---|---|
| Symbol Name | Action ID 的编码 |
| Defined Symbol | 提供对应 Action 的实现入口 |
| Undefined Symbol | 对应需要引用的 Action |
| Symbol Table | 保存 Action ID 及其符号信息 |
| Symbol Hash | 沿用 ELF 符号查找机制 |

Action ID 标识行为契约，不代表实际函数地址。

## 4. 编译与链接

### 4.1 编译阶段

- 编译器通过 Action 定义识别行为接口。
- 源代码使用可读名称。
- 编译器生成以 Action ID 为身份的 ELF Symbol。
- 生成传统 ELF 目标文件（ET_REL）。

### 4.2 链接阶段

- 连接器解析 Action 引用。
- 根据 ELF Entity ID 确定具体实现对象。
- 在 ELF Symbol Table 中通过 Action ID 匹配实现入口。
- 生成最终 ELF。
- 保留必要的动态重定位信息。

核心关系：

- Action ID：确定调用哪个行为契约。
- ELF Entity ID：确定使用哪个具体实现。

同一个 Action 可以有不同实现，但一次链接使用的具体实现由 ELF Entity ID 确定。

## 5. 动态依赖

沿用 ELF 的 `.dynamic` 和 `DT_NEEDED` 机制。

- `DT_NEEDED` 仍然表达动态依赖。
- 依赖内容改为 ELF Entity ID 的 22 字符 Base64URL 编码。
- 动态链接器读取依赖 ID。
- 通过 Neora Recall 获取对应 ELF Entity。
- 不依赖文件名、搜索路径或系统库目录确定依赖身份。

ELF Entity ID 标识对象，不标识其物理存储位置。

## 6. 重定位

沿用 ELF 原有重定位机制。

- Action ID 用于确定符号身份。
- ELF Entity ID 用于确定实现来源。
- 重定位负责将符号入口绑定到实际运行地址。
- Action ID 不直接作为机器指令中的函数地址。

静态链接和动态链接继续遵循 ELF 原有机制。

## 7. ELF 类型

沿用 ELF Header 中的 `e_type`：

| 类型 | 含义 |
|---|---|
| ET_REL | 可重定位目标文件 |
| ET_EXEC | 可执行文件 |
| ET_DYN | 共享对象，也可用于 PIE 可执行文件 |

不引入 Library 作为独立的 Neora 系统概念。

动态库是传统软件工程对特定 ELF 对象的称呼。

ELF Entity 是统一的二进制对象，其具体用途由 ELF 自身的类型和结构描述。

## 8. 程序入口

区分两种机制：

- `e_entry`：可执行程序的启动入口。
- Symbol：行为接口及其实现入口。

普通 Action 通过 Action ID 对应 Symbol。

程序启动入口继续沿用 ELF 的 `e_entry`，不强行定义为普通 Action。

## 9. 初始化与终止

沿用 ELF 现有生命周期机制：

- `.init_array`
- `.fini_array`
- `DT_INIT`
- `DT_FINI`

初始化、终止时机及调用顺序沿用传统动态链接机制。

不要求将 Constructor、Destructor 重新定义为 Action。

## 10. 暂缓讨论

以下内容不属于本补丁当前确定范围：

- Symbol Binding 与 Visibility 的完整规则。
- Weak Symbol 的处理。
- TLS。
- ELF Entity 的通用内容管理规则。
- ELF 格式之外的二进制格式。
- 动态库卸载及复杂运行时条件。

## 11. 核心结论

Neora 沿用 ELF 的既有二进制组织、符号表、动态依赖、重定位和装载机制。

主要变化集中在身份寻址：

1. Action ID 取代传统函数名称，成为 Symbol 的权威身份。
2. ELF Entity ID 确定具体二进制实现。
3. ELF Entity ID 取代传统动态库名称，成为动态依赖的寻址依据。
4. Neora Recall 负责根据 ELF Entity ID 获取二进制对象。

**逻辑上使用 Entity ID，执行层复用 ELF。**
