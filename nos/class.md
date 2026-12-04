# Neora OS：Class 的定义与分类语义

**设计文档 v0.2**（修订 v0.1）

**状态**：设计稿\
**日期**：2026-12-04\
**上游**：架构规范 v0.4（§1、§2、§3、§6.1、§7、§10、§11、§12）\
**跨引**：entity.md v0.1（Entity 基本模型）、action.md v0.1（Action 定义面、「支持」语义读法）、链接机制 v0.1（实现载体）\
**注**：本文不引入新的身份原语，用语沿用架构规范词表；与架构规范冲突处以架构规范为准。文中「架构规范 §N」指上游章节，未标注文档名的 §N 指本文自身章节。新增推论与读法在附录 B 登记，未登记者为对上游的直述。

**v0.2 变更**：引入 Class 层级——`parents` 关系 Tag（多值，§5）；subsumption = 分类归属 + 能力继承，不含实现继承（§7）；能力继承条入 §6；附录 B 更新。

**v0.1**：初稿。承担 P0「Class 与 Action 的完整定义」中 Class 侧部分，与 action.md v0.1 配对。

---

## 1. Class 的定位

- Class 是描述 Entity 语义分类的 Entity（架构规范 §3.1）。
- Class 本身是 Entity（架构规范 §2.1）：有 Entity ID、可带 Tag、可被引用与共享。
- Class 的职责两分：**分类身份**（这个分类是什么）与**能力面声明**（这类对象支持哪些 Action，§6）。
- Class 不是：

| 不是 | 归属 |
|---|---|
| 实现模块 | 实现载体（Library / 导出函数）负责（架构规范 §3.1、§4.1） |
| 分派机制 | Handler 绑定，执行模型（架构规范 §7.3，P1） |
| 命名空间 / 视图 | 上层组织方式（架构规范 §10） |
| 授权主体 | 访问控制由独立策略与凭证机制处理（架构规范 §2.2、§8） |
| 实例容器 | 实例是普通 Entity，经 class Tag 归属（§5） |

- 分类的判别价值：回答「这个对象是什么、支持什么行为」——语义问题；结构问题归 kind（§4）。

## 2. Class 的身份

- Class ID 即 Entity ID（架构规范 §2.2 全部要求适用）：固定长度不透明字节、生命周期内不变、不承担访问授权、不依赖名称或位置、不推断数值语义。
- name Tag 提供人类可读名（架构规范 §2.3），不构成身份；名称与视图属上层（架构规范 §10）。
- **元层次**：架构规范 §2.1 将 Class 列为 Entity 类型之一，Class 实例自身亦可被分类。class Tag 可选（架构规范 §2.3，除 ID 外均可选），故**不强制元类**（Class-of-Class）体系：自指读法与元类读法均不产生新机制。元类是否为机制性概念，待 P0（附录 B）。
- Class 与 Tag 并列：Tag 本身也是 Entity（架构规范 §2.1）；Class 与 Tag 是 Entity 的两种特化，不互为容器。
- **身份与演进的不对称**（推论）：Action 的「定义即身份」（action.md §2）**不套用于 Class**——Action 的承诺面变化即换 ID，由「ABI 不同即 Action 不同」（架构规范 §3.2）支撑；Class 无对应明文，其身份随**分类语义**定。声明的 Actions 集（§6）与 parents 集（§5）是 Class 的构成面，其演进规则待 P0，本文不预设「定义即身份」在此适用。

## 3. Class 的定义面

Class 的定义面构成：

| 要素 | 内容 | 说明 |
|---|---|---|
| 分类语义 | 「class X 意味着什么」 | 分类的承诺面；表述载体随 P0 Tag 规则 |
| name | 人类可读名 | 可选（架构规范 §2.3）；不构成身份 |
| parents | 直接父类集合 | 多值关系 Tag（§5）；决定分类层级与能力继承 |
| 声明的 Actions | 支持的 Action Entity 引用集 | §6；能力面，不含实现 |

- 定义面不含：实现（架构规范 §3.1）、分派、实例数据、schema 强制约束（约束机制开放，§8）。
- 定义载体：Class 作为 Entity，其定义以 Tag 体系承载；声明集与 parents 的载体（专用 Tag 或 tags 集合内的关系）随 P0 Tag 规则定，本文只定语义。

## 4. Class 与 Tag 体系

核心 Tag（架构规范 §2.3）中与分类相关的三槽，各司其职、不混用：

| Tag | 语义 | 与 Class 的关系 |
|---|---|---|
| class | Entity 的语义分类 | 取值 = Class Entity 引用（读法）；即「归属」表达 |
| kind | Entity 的结构或组织类型 | 与 class 正交：class 答「是什么」，kind 答「怎么组织」；词表未定 |
| tags | 自定义属性与关系集合 | 附加分类、角色、跨类关系经它表达；不承载主分类 |

- class Tag 的取值为 **Class Entity 引用**（而非字符串名）——依据：Tag 具有独立 Entity 身份、可被引用（架构规范 §2.3），且身份与名称 / 位置分离（架构规范 §1.1.1、§1.1.7）。
- class / kind 边界：分类（class）不推断结构，结构（kind）不承载语义分类。Block / Stream 是存储组织模式、**不是对象类别**（架构规范 §2.4），故不预设入 kind 词表。
- 自定义分类与关系走 tags；tags 的编码形态待 P0（架构规范 §2.3）。

## 5. Class 与实体归属

### 5.1 实例归属

- **单主类**（推论）：一个 Entity 的 class Tag 取值为**单一** Class 引用。
- 依据：
  - 架构规范 §2.3「class = Entity 的语义分类」为单数表述；
  - **惯用法范例**（架构规范 §6.1）——User 不作为独立 Class，而是没有 owner Tag 的顶层 Account：分类变体经 **Tag 差异化**表达，不经子类。单主类 + Tag 配置足以覆盖变体。
- 多面性、角色、跨类关系（「既是 A 又承担 B 角色」）经 tags Tag 的关系表达，不抬升 class Tag 为多值。
- 分类词表初值：架构规范 §2.1 列举的类型（数据与资源、Tag、Class、Action、Account、Station、Environment、Workspace、Library 等，「包括但不限于」）即初始 Class 词表；词表随系统演化，词表内容不入本文定义面。

### 5.2 Class 层级（parents）

- **parents 关系 Tag**（推论）：Class 之间通过 `parents` 关系 Tag 表达层级归属——多值绑定，取值为零到多个 Class Entity 引用。
- **DAG 结构**：多父类、菱形、深度不限制；`parents` 构成有向无环图（DAG）。
- 单主类（§5.1）约束实例的 class Tag；`parents` 约束 Class 之间的层级。两者不冲突：实例归属一个直接 Class，该 Class 可经 parents 获得多条祖先链。
- 分类归属语义：**is-a**——Dog parents Mammal 表示「Dog is-a Mammal」，Mammal 的实例即 Dog 的祖先实例。
- parents 不构成 C++ 继承或 OO subsumption（§7）；实现继承不在 Class 层面。

    Class Entity "Dog"
      ├── name → "Dog"
      ├── parents → { Mammal, Pet }
      └── actions → { bark, fetch }

    Class Entity "Mammal"
      ├── name → "Mammal"
      └── actions → { breathe, eat }

    Class Entity "Pet"
      ├── name → "Pet"
      └── actions → { play, beAdopted }

## 6. Class 与 Action

- Class 可以声明其支持的 Actions，通过引用对应的 Action Entity 表达（架构规范 §3.1）。
- Class 不负责定义 Action 的具体实现（架构规范 §3.1）。
- Action 可以被多个 Class 复用（架构规范 §3.2）。
- **「支持」的语义**（读法，承 action.md §6 转正）：**能力声明 / 适用面**——该 Class 的对象面可被相应 Action 作用，相应 Action 的契约以其为目标定义。
  - **声明 ≠ 实现**：实现入口由实现载体（Library / 导出函数）提供（架构规范 §4.1、链接机制 §4）；Class 声明存在，不承诺任何实现存在。
  - **声明 ≠ 分派**：调用如何绑定到实现属执行模型（Handler，架构规范 §7.3、§7.4，P1）；Class 不是路由表。
- **复用 ≠ 竞争**（推论）：同一 Action 被多个 Class 声明，表达适用面的共享，不构成多实现竞争或自动替换机制（与架构规范 §11.4 无竞争原则一致）；实现选择在引用侧显式钉定（action.md §5）。
- 声明的 Actions 集 = 该 Class 的**直接能力面**；含继承后 = **完整能力面**（§7）。
- 声明集的演进规则（增 / 减 / 改的兼容性影响）待 P0，本文不承诺兼容性方向。

## 7. Class 层级与 subsumption

### 7.1 层级结构

- Class 层级经 `parents` 关系 Tag 表达（§5.2）：DAG，多父类无限制。
- **subsumption**（推论）：Dog is-a Mammal 承诺两层语义——**分类归属**与**能力继承**；不含实现继承。
- 与架构规范 §7 分层的关系：「父类」不再是 OO 强义的类型承袭（那会让 Request/Execution/Handler 成为 Action 子类，与架构规范 §7 矛盾），而是**分类层级 + 能力面的传递闭包**——声明传递关系，不是类型系统。

### 7.2 分类归属

- 声明 is-a：Dog parents Mammal ⟹ Mammal 的每个实例也是 Dog 的祖先实例。
- 查询沿 parents 边传递闭包：「找所有 Mammal」返回 Mammal 及其全部子类实例。
- 分类归属不蕴含实现的任何共享。

### 7.3 能力继承

- **能力继承**（推论）：子类自动支持父类声明的所有 Action，多父取并集。
- 直接能力面（§6）+ 继承能力面 = **完整能力面**。
- 继承沿 parents 边传递闭包：Dog 的完整能力面 = Dog 直接声明 ∪ Mammal 声明 ∪ Pet 声明 ∪ Mammal 祖先声明 ∪ …
- **不构成实现竞争**：能力继承只传递声明（"支持 bark"），不传递实现（"bark 怎么写"）；实现由各实现载体提供（§6）。
- **不构成实现继承**：Dog 的 breathe 实现由 Dog 自己的实现载体决定，不从 Mammal 继承代码。

### 7.4 不取实现继承

实现继承不在 Class 层面：

| 不取 | 归属 |
|---|---|
| 代码继承 / 方法体复用 | 实现载体（Library / 导出函数）负责 |
| 虚表 / 动态派发 | Handler 绑定，执行模型（架构规范 §7.3） |
| 状态布局继承 | Tag 绑定（tag.md §5），非 Class 定义面 |

依据：Class 声明 ≠ 实现（§6）；架构规范 §3.1「Class 不负责定义 Action 的具体实现」。

### 7.5 菱形与冲突

- 多父类天然菱形（Dog → Mammal → Animal；Dog → Pet → Companion → Animal）。
- **能力并集**：声明的 Actions 沿 parents 取并集，同一 Action ID 多处出现即同一契约，无冲突。
- 分类归属同理：Dog is-a Mammal 且 is-a Pet，两者均为真。
- 实现冲突不在 Class 层面处理（§7.4）；实现载体的冲突规则归链接与装载文档。

## 8. 设计边界

以下问题不由本文解决：

- Tag 的编码、引用和存储规则（P0）；class / kind / tags 的具体载体形态；
- Class 层级的 DAG 约束执行（循环 parents 检测、深度限制）——查询层机制；
- parents 的 Tag 具体定义面（值域、基数等）随 P0 Tag 规则（tag.md 附录 B）；
- Class 的 schema / 约束机制（是否引入、如何表达）；
- 元类（Class of Class）是否为机制性概念（§2）；
- kind 的词表与语义细化（§4）；
- 声明集的演进规则（§6）；
- Action → 实现的分派与绑定（执行模型，架构规范 §7.3、§7.4，P1）；
- 访问授权与凭证策略（架构规范 §2.2、§8）；
- 命名空间与视图（架构规范 §10）；
- Class 的持久化、召回、同步与回收（通用 Entity 机制，架构规范 §2.5、§9）；
- 实现继承的任何语义（§7.4）。

## 9. 核心结论

1. Class 是语义分类的 Entity：身份 = Entity ID，定义面 = 分类语义 + 可读名 + parents + 声明的 Actions。
2. class Tag 指向 Class Entity；class（语义）、kind（结构）、tags（关系）三槽正交，不混用。
3. 单主类 + Tag 差异化：分类变体经 Tag 表达（架构规范 §6.1 User / Account 范例），不设强制子类。
4. Class 层级经 `parents` 关系 Tag 表达：DAG，多父类无限制，is-a 语义。
5. subsumption = 分类归属 + 能力继承；能力继承传递声明、不传递实现；实现继承不在 Class 层面。
6. 声明的 Actions 是能力声明：声明 ≠ 实现 ≠ 分派；Action 被多 Class 复用不构成实现竞争。
7. Class 不承担实现、分派、授权、命名空间；约束与元类机制保持开放。

---

## 附录 A：术语

| 术语 | 定义 |
|---|---|
| Class | 描述 Entity 语义分类的 Entity |
| Class ID | Class 的 Entity ID，表示分类身份 |
| 分类语义 | 「class X 意味着什么」的承诺面，Class 定义面的核心 |
| class Tag | Entity 的语义分类槽，取值指向 Class Entity |
| kind Tag | Entity 的结构或组织类型槽，与 class 正交 |
| tags Tag | 自定义属性与关系集合槽 |
| parents | Class 层级关系 Tag，多值，取值为 Class Entity 引用集 |
| 直接能力面 | Class 直接声明的 Actions 集 |
| 完整能力面 | 直接能力面 + parents 传递闭包上的继承能力面 |
| 能力声明 | 「这类对象支持这些行为」的适用面表达，不含实现与分派 |
| 能力继承 | 子类自动支持父类声明的所有 Action；传递声明、不传递实现 |
| 分类归属 | is-a 语义：Mammal 的实例是 Dog 的祖先实例 |
| subsumption | Dog is-a Mammal 的承诺：分类归属 + 能力继承，不含实现继承 |
| 单主类 | 一个 Entity 的 class Tag 取单一 Class 引用 |
| Tag 差异化 | 同一 Class 下以 Tag 配置表达变体（如无 owner Tag 的顶层 Account 即 User） |
| 元类 | Class of Class；是否为机制性概念未定 |
| DAG | 有向无环图；parents 的结构约束 |

## 附录 B：推论、读法与待核

（设计稿阶段登记项，定稿后归入正文或删除。）

| 条目 | 性质 | 说明 / 去向 |
|---|---|---|
| class Tag 取值 = Class Entity 引用 | 读法 | §4；根于架构规范 §2.3 Tag 可引用、§1.1.1 身份与位置分离 |
| class / kind 正交 | 读法 | §4；class 答「是什么」、kind 答「怎么组织」；Block / Stream 不入 kind 词表（架构规范 §2.4） |
| 单主类 | 推论 | §5.1；据架构规范 §2.3 单数表述 + §6.1 User / Account 惯用法；多面性走 tags |
| parents 关系 Tag | 推论 | §5.2；多值，DAG，is-a 语义；具体定义面随 P0 Tag 规则 |
| 分类归属 = is-a | 读法 | §5.2、§7.2；查询沿 parents 传递闭包 |
| 能力继承 | 推论 | §7.3；子类自动支持父类声明的 Action，多父取并集；传递声明不传递实现 |
| subsumption 两层语义 | 推论 | §7.1；分类归属 + 能力继承，不含实现继承 |
| 实现继承不取 | 立场 | §7.4；根于架构规范 §3.1「Class 不负责定义实现」 |
| 「支持」= 能力声明 | 读法 | §6；承 action.md §6，本文化为正文；声明 ≠ 实现 ≠ 分派 |
| 复用 ≠ 竞争 | 推论 | §6；与架构规范 §11.4 无竞争原则一致 |
| 能力继承并集无冲突 | 推论 | §7.5；同一 Action ID 多处出现即同一契约 |
| 身份与演进的不对称 | 推论 | §2；action.md「定义即身份」不套用于 Class；parents / 声明集演进规则待 P0 |
| 元类循环 | 待核 | §2；自指 / 元类两读法均不产生新机制，待 P0 |
| Class schema 约束 | 开放 | §3、§8；是否引入约束机制未定，不预设 |
| kind 词表 | 待核 | §4、§8；随 P0 Tag 规则 |
| 声明集演进规则 | 待核 | §6；增 / 减 / 改的兼容性影响待 P0 |
| class Tag 单值性的编码形态 | 待核 | §5.1；单主类为语义裁定，载体形态随 P0 Tag 规则 |
| DAG 约束执行 | 待核 | §8；循环 parents 检测、深度限制——查询层机制 |
| parents Tag 具体定义面 | 待核 | §5.2；值域、基数、编码，随 P0 Tag 规则 |
| 分类词表初值 = 架构规范 §2.1 列表 | 读法 | §5.1；「包括但不限于」，词表演化不入本文 |
