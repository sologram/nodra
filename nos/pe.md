# PE 与 Neora 系统架构衔接

设计补丁 v0.2（修订 v0.1，对偶 ELF 补丁 v0.4）

**版本**：v0.2\
**状态**：设计稿\
**日期**：2026-12-04\
**上游**：syscall.md v0.4（契约规格）、boot.md v0.8（自举与升级）\
**跨引**：hotswap.md v0.7（热切换协议——闭包、指针判据、降级纪律）、ELF 补丁 v0.4（对偶基线）\
**注**：本文不引入新契约原语，不另立花名；用语遵循 syscall.md 词表。与契约冲突处以 syscall.md 为准。ELF 补丁 v0.4 既有裁定（A11、A12、B35–B46、C54）以引用方式生效，不复述变更。编号接续既有台账（ELF 补丁 v0.4 号段止于 A12 / B46 / C47；C54 为双落点共用号）；与并行补丁撞号由汇编侧统一。

**v0.2 变更**（依跨格式互操作探讨）：C54 对偶落点——跨格式互操作边界注引 ELF 补丁 §6 同条（§6、附录 A）。\
**v0.1 变更**（初稿）：A13 PE 边界身份裁定——ID 具名为唯一边界身份，ordinal 寻址、转发字符串、名称重定向不作边界寻址（§2.1、§3）；B47 import descriptor 身份字段 = PE Entity ID（精确钉对偶落点），迁移 = 重链接，动态解析挂 §6（§3）；B48 边界判据 PE 落地 = 导出表具名条目，ordinal-only 边界条目链接 / 装载侧拒绝（§2.1）；B49 符号:Action 基数 n:1 的 PE 落点——同 ID 多条目 / 多模块同 ID，按 import 指名解析，无全局 interposition（§2.1、§3）；B50 转出转发 = 依赖边 + 实现委派，目标以 ID 指称（§3）；B51 Base Relocation 接点注 + Bound Import 语义注（§2.2、§5）；B52 异常处理元数据与安全属性归属——unwind 随镜像由运行侧消费、安全属性由装载侧执行，内核不解析（§4）；C48 PE 无符号版本机制注（§5）；C49 PE 按模块解析与精确钉闭合注（§3）；C50 多版本共存注（§3）；C51 资源目录不入符号 / 依赖机制（§5）；C52 内核镜像格式既有裁定不因本补丁改变（§4）；C53 跨代交接 PE 特有项入待核（§5）。

---

## 1. PE 的系统定位

- PE 是一个 Class（class 语义见 README.md §2.3，本文取「内容格式与处理能力」义）。
- PE 目前没有父类。
- PE 的特殊性在于内容格式及相应处理能力。
- PE 与 ELF 为并列 Class；内核自身镜像格式按 syscall.md §11 既有裁定，不因本补丁改变（C52）。

## 2. 符号机制

### 2.1 Action Symbol

对偶 ELF 补丁 §2.1，以下各项全引生效：Symbol Name 使用 Action Entity ID 的 Base64URL 无填充编码（编码规格 = 推荐表示规约版本 1，24 字符含校验，力度协调 B45，采纳者义务 = 校验不过链接 / 装载侧拒绝）；命名作用域拆分（边界符号 ID 编码、内部符号沿用传统名，B35）；Undefined Symbol 集 = 符号 ID 需求集导出形态（Action ID / Data ID 分列，C44 + B41）。术语注同 C46（entry stub / 调用桩）。

PE 落点：

- **边界判据落地**（B48，对偶 B44）：参与实体边界的符号 = 导出表（Export Directory）**具名条目**与 import 表（INT / IAT）**具名条目**；实体内部符号不出导出 / 导入面，沿用传统名。
- Defined Symbol = 导出表具名条目，表示提供 Action 实现入口。实现入口由 **PE Entity ID** + 符号定位（对偶 B46 限定词规约：Action ID / Data ID / PE Entity ID）。
- **基数裁定落地**（B49，对偶 B40）：符号 : Action 基数 = n:1。别名 = **同 ID 多条目**——同一 Action ID 编码名在多个导出条目 / 多个模块导出面出现；**PE 无全局 interposition**，实现体不按 scoping 择一，而按 import 指名解析（§3，C49）。边界禁多名字别名（一个 Action 至多一个边界名 = 其 ID）。
- Undefined Symbol = import 表具名条目，表示引用 Action。
- Action ID 确定行为契约。PE Entity ID 确定具体实现。

**ordinal 裁定**（A13，B48）：

- ordinal 寻址（ordinal-only 导出、ordinal 导入）**不构成边界身份**，不得参与跨实体边界——ordinal 为位置寻址，与 ID 身份体系不兼容，且无校验载体，采纳者义务（校验拒绝）不可履行。ordinal-only 边界条目**链接 / 装载侧拒绝**（对偶 B35 拒绝位）。
- 具名导出的序号槽沿用传统工具链面（工具链 / 调试域，syscall.md §12.2），不参与身份解析。

**跨实体交互域界**：对偶 A11 / A12 全文生效——同闭包（同进程链接集）走符号直调（含内核 Action 经基座库调用桩），跨闭包走 `call(token, frame)`（syscall.md §2.3）；域界以控制转移为准；违约 = 契约违约，行为未定义，检测机制待定（§6）。闭包即交换安全域（hotswap.md §3d）。

### 2.2 Data Symbol

对偶 ELF 补丁 §2.2，以下各项全引生效：Data ID 与 Action ID 同一表示规约（B41）；沿用传统 Symbol Type 区分函数与数据对象；不从 Data Symbol 推导独立的全局 Data Entity 管理机制；数据存储及访问语义不在本补丁范围。

- **重定位接点**（B51，对偶 B39）：Base Relocation（.reloc）沿用，寻址对象 = 经 **PE Entity ID** + **Data ID** 定位后的运行时地址；rebasing / ASLR 语义不变。**跨实体数据引用**的交换安全域 = 闭包（§2.1）；跨闭包裸数据指针的域界定性见 A12（不违 A11、不获闭包保护）；被依赖实体换代时的降级纪律见 hotswap.md §3a 指针判据与 §10 闭包判据细则（附录 A 增列 PE 指针条目待核）。

## 3. 依赖机制

- PE 依赖通过 import descriptor 标识；**身份字段 = PE Entity ID 的 Base64URL 编码**（B47，精确钉对偶落点 B36 / B42）。
  - 不依赖文件名、路径、传统 DLL 名字符串或名称重定向确定依赖对象身份（A13）。
  - 编码规格与拒绝位对偶 B35 / B45：24 字符含校验，校验不过链接 / 装载侧拒绝。
  - 迁移路径 = 重链接（被依赖方换代，新 Entity ID）或维持旧版（多版本共存，boot.md §13）。动态引用挂 §6 边界。
  - **效力范围**（对偶 B42）：精确钉钉**装载单元集合**。
  - **解析闭合注**（C49）：PE 依赖解析天然**按模块**（import 指名装载单元 + 符号），无全局 interposition——精确钉下解析结果随钉定闭合，较 ELF 的 scoping 择一更确定；经转发者除外（下条）。
  - **多版本共存注**（C50，同 B42）：不同代（ID 不同）天然无符号冲突；同 Action ID 多实现按 import 指名各得其所，不发生全局择一。
- **转出转发**（B50）：Export Forwarding 沿用机制，语义 = **依赖边 + 实现委派**——转发目标以 ID 指称（目标符号 ID，目标实体经依赖边进入 import 面钉定）；传统「DLL.Func」字符串形式不作边界身份（A13）。
- **自述身份**：PE 无 DT_SONAME 对应字段；库自述身份以 PE Entity ID 承载，载体形式待定（附录 A）——不依赖文件名。
- **依赖解析二分**（对偶 B37）：
  - **寻址键** = **PE Entity ID**（经 Recall / 缓存槽位解析）；
  - **解析算法**沿用传统机制（import descriptor 遍历、传递依赖、去重、循环处理）。
- **查找域** = import table 可达集（传统 scoping 语义不变）。
- **名称重定向兼容面**（API Set、SxS、路径搜索）不参与边界身份解析（A13）；兼容实现属工具链 / 装载域（§6）。
- 依赖对象不可取得时，按一般依赖解析错误处理（syscall.md §3.1 错误糊化）；需求集未满足同（对偶 B43）。
- **动态引用**（LoadLibrary / GetProcAddress / Delay-load 解析）= 运行时解析，挂 §6 边界，默认精确钉；GetProcAddress 取符号须 ID 具名，ordinal 获取同 A13 不作边界寻址。

## 4. 内核边界

### 4.1 基本原则

**契约面：内核不识别 PE。**
**实现面：不要求内核解析 PE。**

PE 处理能力尽可能置于内核之外。

### 4.2 内核职责

内核提供格式无关的底层系统能力。

不要求内核：

- 解析 PE；
- 识别 PE / COFF Header；
- 解析 PE 依赖；
- 执行 PE 符号解析；
- 执行 PE 重定位；
- 理解 PE 的入口及初始化机制；
- 解析异常处理元数据（.pdata / .xdata）；
- 执行镜像安全校验（CFG 等）。

### 4.3 内核外处理

PE 的解析、链接、装载和启动由内核外的软件完成（Runtime，syscall.md §5.3）。

PE 处理机制使用 Neora 提供的通用系统能力。

不增加 PE 专用内核接口。

不预设 PE 处理组件的数量、组织形式或具体实现。

**异常与安全属性归属**（B52）：异常调度为格式无关系统能力；unwind 元数据（.pdata / .xdata）随镜像内容走，由运行侧消费。安全属性声明（DllCharacteristics：DEP / ASLR / CFG 等）由装载 / 运行侧执行。二者均不构成内核的 PE 知识。

### 4.4 进程启动的 stub 约定

`spawn(pe_entity, ...)`（syscall.md §2.2）以格式无关约定（固定偏移 / 首段）装载并跳入 **entry stub**——被验证字节的前导代码，认得自己的格式（映射段、取真入口 AddressOfEntryPoint、跳转）。与 boot.md §3 自举 entry stub、ELF 补丁 §4.4 **同构**：格式知识随镜像走，内核 / bootloader 零镜像格式知识。

**内核自身镜像格式**按 syscall.md §11 既有裁定（C52），其自举路径不变（boot.md §3）；本补丁不改变内核自身的格式语义，运行期契约面无 PE 概念。

## 5. 传统机制沿用

原则上沿用传统 PE 机制，不重新设计。

包括：

- Import / Export Directory、IAT / INT；
- Base Relocation；
- TLS Directory 与 TLS callback；
- 异常处理元数据（.pdata / .xdata）；
- Load Config（安全 cookie、CFG 元数据）；
- 资源目录（.rsrc）；
- 节表与映射属性；
- Bound Import、Delay-load；
- CRT 初始化机制（入口 / TLS callback 序）。

**Bound Import 注**（B51）：绑定导入为优化语义，不变；精确钉下钉定相符即沿用缓存绑定，不符即重绑定（重链接 / 换代触发）。

**符号版本注**（C48）：PE 无符号版本机制，ELF 补丁 C42 的替代表述在 PE 下恒真——版本兼容语义由 Action ID 身份与清单承担（ABI 不同即 Action 不同，syscall.md §1.1）。

**资源目录注**（C51）：资源目录不参与符号 / 依赖机制，随镜像内容走；Data ID 不覆盖资源。

**§5 各机制的跨代交接形态**（CRT 状态、TLS 驻留位置等）随闭包判据定界（hotswap.md §10 闭包载荷选边）；**PE 特有交接项**（C53）= 异常展开中帧、TLS callback 序，入附录 A 待核。

## 6. 设计边界

以下问题不由本补丁解决：

- 一般 Entity 的 Recall、Load 与生命周期机制；
- 通用执行模型；
- Bootstrap（boot.md）——内核 / 自举镜像格式按 syscall.md §11 既有裁定；
- 通用内存管理及地址空间机制；
- Data 的存储与访问语义；
- PE32 / PE32+ 的支持范围（syscall.md §1.4：v1 仅 LP64，对应 PE32+）；
- 调试器及工具链细节（PDB / CodeView）；
- 动态引用（LoadLibrary / GetProcAddress / Delay-load）的语义——默认精确钉（§3），动态引用待定；
- 库自述身份的载体形式（§3）——待定；
- 名称重定向兼容面（API Set、SxS）的实现——工具链 / 装载域；
- 安全机制（CFG / DEP / ASLR）的强制粒度——装载 / 运行侧专项；
- 跨实体交互域界的运行期强制——契约后果已定（§2.1 对偶 A12），工具链 lint 与运行时检查待定。
- **跨格式互操作**（C54）：对偶 ELF 补丁 §6 同条——符号机制以同格式链接集为域，跨格式符号级互操作不在承诺范围，既有路径为 `call(token, frame)`（syscall.md §2.3）；域界判据待裁——预留项，非承诺项。

这些问题分别属于 Neora 通用架构或其他专项设计。

## 7. 核心结论

Neora 保留传统 PE 的主体格式与机制。

主要调整：

1. 边界符号身份使用 Entity ID（Action ID / Data ID 具名；ordinal 不作边界身份）。
2. PE 依赖使用 PE Entity ID（精确钉）；转发与名称重定向不构成身份。
3. PE 处理与内核解耦（契约面无 PE；实现面可选）。
4. 跨实体交互域界对偶 ELF：同闭包直调，跨闭包走 call(token)；域界以控制转移为准。

除上述衔接变化外，不为 PE 增加不必要的 Neora 专用机制。

---

## 附录 A：上游待核项

（设计稿阶段开放项，核毕即删。冲突处以 syscall.md 为准。ELF 补丁附录 A 已列共通项——表示规约 v1、call(token, frame)、错误糊化、Runtime、LP64 限定、entry stub 同构、升级预检、多版本共存——不重列，仅列本补丁新增与扩大项。）

| 本句 | 上游出处 | 核对点 |
|---|---|---|
| `spawn(pe_entity, ...)` | syscall.md §2.2 | 参数形态；格式参数是否宜统一为 `entity` |
| 库自述身份载体（§3） | —（新） | PE 无 DT_SONAME 对应字段，载体形式（注释段 / 专用目录 / 导出约定）待专项定；不得新增内核接口 |
| 同一实现换格式表示（ELF ↔ PE）的 ID 连续性 | README.md §2.3 / syscall.md | 内容格式属 Entity 身份与否——换格式 = 新 ID 还是同 ID 新表示 |
| 跨格式互操作域界（C54） | ELF 补丁 §6 | 对偶引生效，不重列 |
| 升级预检输入形态 | boot.md §12 步 3 | 需覆盖符号 ID 需求集分列（Action ID + Data ID），对偶 ELF B41 钩子 |
| 降级纪律清单 | hotswap.md §3a / §10 | 确认含（或按闭包粒度等价涵盖）**PE** 跨实体数据指针条目 |
| 闭包载荷选边 | hotswap.md §10 | 覆盖 PE 特有交接项：异常展开中帧、TLS callback 序、CRT 状态（C53） |
| 异常调度为格式无关系统能力 | syscall.md | unwind 元数据运行侧消费的归属（B52）与词表相容性 |
| LP64 → PE32+ 对应 | syscall.md §1.4 | 对偶表述确认 |
| A11 / A12 / B35–B46 引用生效 | ELF 补丁 v0.4 | 对偶基线确认；ELF 侧 v0.4 定稿前，本补丁引用视为暂挂 |

## 附录 B：与 ELF 补丁 v0.4 的对偶映射

| ELF 补丁 | PE 落点 | 备注 |
|---|---|---|
| A11 / A12 域界 | §2.1 全引 | 机制无关，零改写 |
| B35 命名作用域 + 拒绝位 | §2.1 | 同文引生效 |
| B40 基数裁定 | B49 | 落点改写：无 interposition，按 import 指名 |
| B41 Data ID / C44 需求集分列 | §2.1 / §2.2 | 同文引生效 |
| B42 精确钉效力范围 | §3 + C49 | PE 下解析结果随钉定闭合，注改写 |
| B43 需求集未满足 | §3 | 同文引生效 |
| B44 边界判据 | B48 | 落地 = 导出 / 导入表具名条目 + ordinal 拒绝 |
| B45 力度协调 | §2.1 | 同文引生效 |
| B46 ID 限定词 | §2.1 | 增补限定词「PE Entity ID」 |
| C42 版本替代表述 | C48 | PE 下恒真 |
| C46 术语注 | §2.1 | 同文引生效 |
| C54 跨格式互操作域界 | §6 / 附录 A | 双落点共用号；倾向口径见 ELF 补丁附录 A |
| DT_NEEDED / DT_SONAME | B47 / §3 自述身份 | SONAME 无对应字段，载体待定 |
| —（ELF 无对应） | A13 / B50 / B51 / B52 / C51 / C53 | ordinal、转发、Bound Import、SEH/CFG、资源、PE 交接项 |
