# ELF 与 Neora 系统架构衔接

设计补丁 v0.1

## 1. ELF 的系统定位

- ELF 是一个 Class。
- ELF 目前没有父类。
- ELF Entity 是普通 Entity，具有全局 Entity ID。
- ELF 的特殊性在于内容格式及相应处理能力。
- 不为 ELF 另设身份、权限或生命周期机制。
- ELF Entity 的可变性由 Entity 的 kind 决定。

## 2. 符号机制

### 2.1 Action Symbol

沿用既定设计：

- Symbol Name 使用 Action Entity ID 的 Base64URL 无填充编码。
- Defined Symbol 表示提供 Action 实现入口。
- Undefined Symbol 表示引用 Action。
- Action ID 确定行为契约。
- ELF Entity ID 确定具体实现。

### 2.2 Data Symbol

- Data Symbol 与 Action Symbol 使用一致的 ID 编码和寻址机制。
- 沿用传统 ELF Symbol Type 区分函数与数据对象。
- 不从 Data Symbol 推导独立的全局 Data Entity 管理机制。
- 数据存储及访问语义不属于本补丁范围。

## 3. 依赖机制

- ELF 依赖通过 ELF Entity ID 标识。
- 沿用 DT_NEEDED。
- 不依赖文件名或路径确定依赖对象身份。
- 依赖解析、重复依赖、循环依赖及共享依赖处理沿用传统机制。
- 依赖对象不可取得时，按一般依赖解析错误处理。

## 4. 内核边界

### 4.1 基本原则

内核不识别 ELF。

ELF 处理能力尽可能置于内核之外。

### 4.2 内核职责

内核提供格式无关的底层系统能力。

不要求内核：

- 解析 ELF；
- 识别 ELF Header；
- 解析 ELF 依赖；
- 执行 ELF 符号解析；
- 执行 ELF 重定位；
- 理解 ELF 的入口及初始化机制。

### 4.3 内核外处理

ELF 的解析、链接、装载和启动由内核外的软件完成。

ELF 处理机制使用 Neora 提供的通用系统能力。

不增加 ELF 专用内核接口。

不预设 ELF 处理组件的数量、组织形式或具体实现。

## 5. 传统机制沿用

原则上沿用传统 ELF 机制，不重新设计。

包括：

- Symbol Table、Binding、Visibility；
- Relocation；
- TLS；
- Lazy Binding / Eager Binding；
- 初始化与终止机制；
- ELF 类型及入口字段；
- 动态链接机制。

ELF Symbol Versioning 不作为 Neora 的基础机制重新引入。

## 6. 设计边界

以下问题不由本补丁解决：

- 一般 Entity 的 Recall、Load 与生命周期机制；
- 通用执行模型；
- Bootstrap；
- 通用内存管理及地址空间机制；
- Data 的存储与访问语义；
- ELF32 / ELF64 的支持范围；
- 调试器及工具链细节。

这些问题分别属于 Neora 通用架构或其他专项设计。

## 7. 核心结论

Neora 保留传统 ELF 的主体格式与链接机制。

主要调整：

1. 符号身份使用 Entity ID。
2. ELF 依赖使用 ELF Entity ID。
3. ELF 处理与内核解耦。

除上述衔接变化外，不为 ELF 增加不必要的 Neora 专用机制。
