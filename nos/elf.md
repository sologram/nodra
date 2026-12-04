# ELF 与 Neora 系统架构衔接

设计补丁 v0.3（修订 v0.2）

**版本**：v0.3\
**状态**：设计稿\
**日期**：2026-12-04\
**上游**：syscall.md v0.4（契约规格）、boot.md v0.8（自举与升级）\
**跨引**：hotswap.md v0.7（热切换协议——闭包、指针判据、降级纪律）\
**注**：本文不引入新契约原语，不另立花名；用语遵循 syscall.md 词表。与契约冲突处以 syscall.md 为准。\

**v0.3 变更**（依 v0.2 内审）：A12 域界判据——域界以控制转移为准，跨闭包裸数据指针不违 A11 但不获闭包保护；违约后果 = 契约违约、行为未定义（§2.1、§2.2）；B40 符号:Action 基数裁定——别名 = 同 ID 多条目（传统 Binding / Visibility 择一），边界禁多名字别名（§2.1）；B41 Data ID 命名（仅命名与寻址键，非管理机制）+ C44 修订为符号 ID 需求集（Action / Data 分列）（§2.1、§2.2）；B42 精确钉效力范围——钉装载单元不钉解析结果 + 多版本共存注（§3）；B43 需求集未满足处置并入错误条（§3）；B44 边界符号判据——全局绑定 + 对外可见，落地 = 动态符号表（§2.1）；B45 「推荐表示」力度协调——编码义务规范性，「推荐」限表示版本选择（§2.1）；B46 ID 限定词规约——Action ID / ELF Entity ID / Data ID，裸 Entity ID 仅作泛指（全文）；C45 版本并存形态注（§5）；C46 entry stub / 调用桩术语注（§2.1、§4.4）；C47 上游待核项入附录 A。\
**v0.2 变更**：A11 跨实体交互域界裁定——同闭包直调、跨闭包走 call(token)（§2.1）；B35 符号命名作用域拆分（实体边界符号用 Entity ID、内部符号沿用传统名）+ 版本锁定（推荐表示规约版本 1，24 字符含校验，采纳者义务落链接/装载侧）；B36 DT_NEEDED 定精确钉（ELF Entity ID），迁移 = 重链接，动态引用挂边界（§3、§6）；B37 依赖解析二分（机制沿用、寻址键 = Entity ID）、补 DT_SONAME 与查找域（§3）；B38 进程启动 stub 桥（与 boot.md §3 entry stub 同构）、「内核不识别 ELF」措辞统一为契约面/实现面二分（§4）；B39 Data Symbol 重定位接点注 + 跨实体数据引用入 hotswap.md 降级纪律清单（§2.2）；C44 Undefined Symbol 集 = Action ID 需求集导出形态（§2.1）；C38 补上游与交叉引用；C39 class 标签注（§1）；C40 传统机制与闭包注（§5）；C41 内核 ELF Entity 注（§4）；C42 Symbol Versioning 替代表述（§5）；C43 符号:Action 基数（§2.1）。

---

## 1. ELF 的系统定位

- ELF 是一个 Class（class 语义见 README.md §2.3，本文取「内容格式与处理能力」义）。
- ELF 目前没有父类。
- ELF 的特殊性在于内容格式及相应处理能力。

## 2. 符号机制

### 2.1 Action Symbol

沿用既定设计：

- Symbol Name 使用 Action Entity ID 的 Base64URL 无填充编码。
  - **编码规格**：推荐表示（syscall.md §9.6）**规约版本 1**——24 字符（16 字节 ID + 2 字节校验），无填充。
  - **力度协调**（B45）：边界符号必须为 ID 编码——此为本补丁的规范性硬约束；「推荐」（syscall.md §9.6）限定**表示版本的选择**，不限定编码义务本身。采用规约版本 1 的实现负**采纳者义务**（syscall.md §9.6）：校验不通过即拒绝——链接 / 装载侧拒绝，不得进入运行。本协调与 §9.6 原文不一致处，以 §9.6 为准。
  - **命名作用域**：参与实体边界的符号（导出 / 导入）使用 ID 编码；实体内部符号（静态函数、内部数据）沿用传统名称——内部名称属工具链 / 调试域（syscall.md §12.2）。
    - **边界判据**（B44）：全局绑定且对外可见（STV_DEFAULT、STV_PROTECTED）的符号参与实体边界，必须 ID 命名；局部绑定、STV_HIDDEN、STV_INTERNAL 不出边界，沿用传统名。ELF 落地形态 = 动态符号表条目。
- Defined Symbol 表示提供 Action 实现入口。
  - **基数裁定**（B40，C43）：符号 : Action 基数 = n:1。「别名」指**同 ID 多条目**——同一 Action ID 编码名在链接集内出现多个 Defined 条目（分布于不同 ELF Entity），实现体由传统 Binding / Visibility 与链接 scoping 择一（interposition 语义不变）。边界符号**不允许多名字别名**：一个 Action 至多一个边界名（即其 ID）；多名字（传统名并存）仅存在于实体内部。
  - 实现入口由 **ELF Entity ID** + 符号定位。
- Undefined Symbol 表示引用 Action（Data 引用形态见 §2.2）。
  - **Undefined Symbol 集 = 符号 ID 需求集的导出形态**（C44 修订，B41）：需求集分 **Action ID** 与 **Data ID** 两列，同一导出容器、同一导出机制；升级预检分别消费（boot.md §12 步 3、hotswap.md §5 步 3，输入形态见附录 A）。
- Action ID 确定行为契约。
- ELF Entity ID 确定具体实现。
- **术语注**（C46）：**entry stub** 专指 §4.4 的格式自知前导代码（与 boot.md §3 同名同指）；内核 Action 封装的 bind + call 用户态桩称**调用桩**（call stub）。二者不混用。

**跨实体交互域界**（A11、A12）：

- **同闭包内**（同进程链接集）交互走 ELF Symbol 直调（含内核 Action 经基座库封装——符号解析为 bind + call 的调用桩）。
- **跨闭包**交互走 `call(token, frame)`（syscall.md §2.3）。
- **域界判据**（A12）：域界以**控制转移**（call）为准。跨闭包裸数据指针（§2.2）不构成 A11 违约，但不获闭包保护；其降级纪律全权依 hotswap.md §3a 指针判据与 §10 闭包判据细则。经访问器 Action 的跨闭包数据访问走标准 `call(token)` 路径。
- **违约后果**（A12）：违反域界的跨闭包直调属契约违约，行为未定义；检测机制（工具链 lint / 运行时检查）待定（§6）。
- 闭包即交换安全域（hotswap.md §3d「状态交接粒度 = 闭包粒度」）。

### 2.2 Data Symbol

- Data Symbol 与 Action Symbol 使用一致的 ID 编码和寻址机制。
  - **Data ID**（B41）：数据对象的边界身份 ID，与 Action ID 同一表示规约（推荐表示规约版本 1，syscall.md §9.6）。Data ID 仅服务符号命名与边界寻址。
- 沿用传统 ELF Symbol Type 区分函数与数据对象。
- 不从 Data Symbol 推导独立的全局 Data Entity 管理机制（Data ID 为命名与寻址键，非管理机制）。
- 数据存储及访问语义不属于本补丁范围。
- **重定位接点**（B39）：传统 Relocation 沿用，寻址对象 = 经 **ELF Entity ID** + **Data ID** 定位后的运行时地址。**跨实体数据引用**的交换安全域 = 闭包（§2.1）；跨闭包裸数据指针的域界定性见 §2.1 A12（不违 A11、不获闭包保护）；被依赖实体换代时，跨实体数据指针的降级纪律见 hotswap.md §3a 指针判据与 §10 闭包判据细则。

## 3. 依赖机制

- ELF 依赖通过 ELF Entity ID 标识（**精确钉**——持有依赖实体的具体 Entity ID）。
  - **效力范围**（B42）：精确钉钉**装载单元集合**，不钉**符号解析结果**——可达集内同 ID 多实现时，择一规则沿用传统 scoping / interposition（§2.1 基数裁定）。
  - 迁移路径 = 重链接（被依赖方自身换代，新 Entity ID）或维持旧版（多版本共存，boot.md §13）。动态引用（运行时解析）挂 §6 边界。
  - **多版本共存注**（B42）：不同代的不兼容部分（ID 不同）天然无符号冲突；兼容部分（同 Action ID）落入传统 interposition——菱形依赖较传统 ELF 更干净。
- 沿用 DT_NEEDED。
- **DT_SONAME**（库自述身份）同为 ELF Entity ID 编码。
- 不依赖文件名或路径确定依赖对象身份。
- **依赖解析二分**：
  - **寻址键** = **ELF Entity ID**（经 Recall / 缓存槽位解析）；
  - **解析算法**沿用传统机制（搜索序、去重、循环处理、共享依赖）。
- **查找域** = DT_NEEDED 可达集（传统 scoping 语义不变）。
- 依赖对象不可取得时，按一般依赖解析错误处理（syscall.md §3.1 错误糊化）。
- **需求集未满足**（B43）：Undefined Symbol 集中存在无人定义的符号 ID 时，按一般符号解析错误处理（syscall.md §3.1 错误糊化）。

## 4. 内核边界

### 4.1 基本原则

**契约面：内核不识别 ELF。**
**实现面：不要求内核解析 ELF。**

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

ELF 的解析、链接、装载和启动由内核外的软件完成（Runtime，syscall.md §5.3）。

ELF 处理机制使用 Neora 提供的通用系统能力。

不增加 ELF 专用内核接口。

不预设 ELF 处理组件的数量、组织形式或具体实现。

### 4.4 进程启动的 stub 约定

`spawn(elf_entity, ...)`（syscall.md §2.2）以格式无关约定（固定偏移 / 首段）装载并跳入 **entry stub**——被验证字节的前导代码，认得自己的格式（映射段、取真入口、跳转）。与 boot.md §3 自举 entry stub **同构**：格式知识随镜像走，内核 / bootloader 零镜像格式知识。

**内核自身为 ELF Entity**（syscall.md §11）：其 ELF 格式处理在自举路径由 entry stub 完成（boot.md §3），运行期契约面无 ELF 概念。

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

ELF Symbol Versioning 不作为 Neora 的基础机制重新引入——版本兼容语义由 Action ID 身份与清单承担（ABI 不同即 Action 不同，syscall.md §1.1）。

**并存形态注**（C45）：传统版本并存（同一符号名的多版本定义）在替代表述下 = **多个 Action ID、多个定义**，并存不构成 §2.1 的 n:1 别名；n:1 仅指同 ID 多条目。

**§5 各机制的跨代交接形态**（init/fini 状态、TLS 驻留位置等）随闭包判据定界（hotswap.md §10 闭包载荷选边）。

## 6. 设计边界

以下问题不由本补丁解决：

- 一般 Entity 的 Recall、Load 与生命周期机制；
- 通用执行模型；
- Bootstrap（boot.md）；
- 通用内存管理及地址空间机制；
- Data 的存储与访问语义；
- ELF32 / ELF64 的支持范围（syscall.md §1.4：v1 仅 LP64）；
- 调试器及工具链细节；
- 动态引用（运行时解析 DT_NEEDED）的语义——默认精确钉（§3），动态引用待定；
- 跨实体交互域界的运行期强制（同闭包 / 跨闭包判别）——契约后果已定（§2.1 A12），工具链 lint 与运行时检查待定。

这些问题分别属于 Neora 通用架构或其他专项设计。

## 7. 核心结论

Neora 保留传统 ELF 的主体格式与链接机制。

主要调整：

1. 符号身份使用 Entity ID（参与实体边界的符号）。
2. ELF 依赖使用 ELF Entity ID（精确钉——钉装载单元，不钉解析结果）。
3. ELF 处理与内核解耦（契约面无 ELF；实现面可选）。
4. 跨实体交互域界：同闭包直调，跨闭包走 call(token)；域界以控制转移为准。

除上述衔接变化外，不为 ELF 增加不必要的 Neora 专用机制。

---

## 附录 A：上游待核项

（设计稿阶段开放项，核毕即删。冲突处以 syscall.md 为准。）

| 本句 | 上游出处 | 核对点 |
|---|---|---|
| 表示规约版本 1 / 24 字符 / 校验 / 采纳者义务 | syscall.md §9.6 | 版本、字节构成、拒绝位（链接 / 装载侧）逐字核；B45 力度协调是否与原文一致 |
| `call(token, frame)` | syscall.md §2.3 | 参数形态 |
| `spawn(elf_entity, ...)` | syscall.md §2.2 | 若上游参数为 `spawn(entity, ...)`，本文 §4.4 不必写 `elf_entity` |
| 错误糊化 | syscall.md §3.1 | 确认为词表定词 |
| Runtime 居内核外 | syscall.md §5.3 | — |
| 内核自身为 ELF Entity 与「运行期契约面无 ELF」 | syscall.md §11 | 两表述相容性由上游裁定 |
| LP64 限定 / ABI 不同即 Action 不同 / 工具链调试域 | syscall.md §1.4 / §1.1 / §12.2 | — |
| entry stub 同构 | boot.md §3 | 「同构」是本文判定还是上游明文 |
| 升级预检步 3 / 多版本共存 | boot.md §12 / §13 | 需求集输入形态需覆盖 B41 分列（Action ID + Data ID） |
| 指针判据 / 闭包粒度 / 降级纪律清单 / 载荷选边 | hotswap.md §3a / §3d / §10 | 确认 v0.7 降级纪律清单已含跨实体数据指针条目（B39 双向义务） |
