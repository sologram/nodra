# Neora OS 系统调用面（syscall）

P0 规格 v0.1

**状态**：设计稿
**日期**：2026-12-01
**归属**：README-2.md §7「运行与执行体系」、§12「P1：运行时」；与《Entity ID、分配与完整性绑定》配套
**注**：本稿中出现的调用名称均为文档助记。ABI 身份为 Action ID（见 §3.3 绑定分派）。

## 0. 范围与目的

本稿定义系统调用面：内核对外的行为契约、Action Request 与 Execution 的基本结构，以及大量小实体场景下的成本纪律。

三条总则：

* **系统调用 = 内核实现的 Action。** 不为内核另立调用哲学；遵守推荐 ABI 规约（README-2.md §3.3）。
* **两级调用。** 本地操作由基座库在用户态完成，内核只经营边界（晋升、召回、进程派生、执行提交）。
* **沿用执行机制。** ELF 装载、动态链接、进程内存隔离、线程与信号沿用传统系统，不重新发明（README-2.md §5）。

## 1. 调用面总则

### 1.1 系统调用即内核 Action

* 每个系统调用是一个内核 Action：定义行为契约、参数与返回值约定及 ABI。
* syscall 表即内核的 Action 导出表。内核接口的演化遵守「ABI 不同即 Action 不同」（README-2.md §3.2），版本化不另立规则。
* API 层维持统一对象模型，内核内部采用紧凑结构与内联优化（README-2.md 原则 8）。用户库 Action 与内核 Action 是同一种东西，仅实现者不同。

### 1.2 两级调用

| 层 | 机制 | 内容 | 成本 |
| --- | --- | --- | --- |
| Tier 0：本地 CRUD | 基座库，用户态函数 | create / read / write / tag_* / release；request 的构造 | 零系统调用 |
| Tier 1：边界操作 | 系统调用 | promote / recall / delete_shared / serialize / spawn / submit / wait | 一次进入内核 |
| 本地直调 | ELF Symbol（Action ID）直调 | 应用间行为调用 | 函数调用，不进内核（README-2.md §5） |

* 同一 Action 契约，实现者可为库或内核；选择由实体的共享状态决定，API 层无感知。
* **内核对象数跟随共享圈大小，不跟随实体总量。** 未共享实体对内核不可见。

### 1.3 参数与通用约定

* 句柄参数：本地句柄（见 ID 规格 §5）。全局 ID 仅出现在 promote / recall / serialize 族。
* 保留 credential 句柄参数位：授权语义不在本稿，归凭证与策略层。
* 超时与异步：凡可能等待的调用带超时参数；跨节点操作一律异步语义（§3.2）。
* flags 保留位，未定义值必须为零。
* ID 类参数一律为 16 字节块；句柄为不透明 u64。内核无文本 ID 通道。
* 文本表示属推荐规约，见 ID 规格 §2.2；文本解析与格式化全部在用户态完成。
  
## 2. 调用清单

### 2.1 Tier 0（基座库）

| 调用 | 签名（示意） | 要点 |
| --- | --- | --- |
| create | `create(class?, content?) → handle` | **无 ID 参数**；ID 不可设置。默认裸实体、句柄形态 |
| read | `read(handle, offset?, len?) → data` | 就绪内容读取（§3.2） |
| write | `write(handle, data, offset?)` | 增长与覆盖统一 |
| tag_set / tag_get / tag_list / tag_remove | `tag_*(handle, ...)` | 关系同走 Tag。无查询引擎（README-2.md 原则 9） |
| release | `release(handle)` | 释放句柄引用；实体回收由可达性决定 |
| request | `request(action, target, params) → req` | Action Request 为本地对象（§4.1） |

### 2.2 Tier 1（系统调用）

| 调用 | 签名（示意） | 要点 |
| --- | --- | --- |
| promote | `promote(handle) → global_id` | 显式晋升；闭包规则在此执行（ID 规格 §6） |
| promote_many | `promote_many(handles[]) → ids[]` | 边界批量 |
| recall | `recall(global_id) → handle` | 异步；句柄即得，内容按需拉取 |
| recall_set | `recall_set(ids[]) → handles[]` | scatter-gather；部分成功语义待定 |
| delete | `delete(handle)` | 分叉：未共享 → 本地回收（Tier 0 语义）；已共享 → 签名墓碑 |
| serialize | `serialize(handle, out)` | 出口强制闭包：句柄 → 全局 ID 解析替换（ID 规格 §5） |
| spawn | `spawn(elf_entity, ...) → proc` | 装载沿用 ELF；实现入口按 Action 绑定（README-2.md §5.1） |
| submit | `submit(req) → exec` | 进入执行体系（§4） |
| wait | `wait(handles[], timeout) → events` | 就绪、执行完成、墓碑到达统一入口 |

* `delete` 的分叉由实体共享状态决定，对调用者是同一契约——「注销随共享而生」在调用面的表达。
* `await(exec)` 不单设：等价于对单个 Execution 的 wait。

### 2.3 绑定分派

* 调用不携带 128 位 ID 走热路径。`bind(action_id) → token` 在进程内解析一次（内核哈希一次），此后按槽位调用——与 ELF 的 GOT/PLT 同构，是「装载时绑定实现入口」在内核侧的镜像。
* token 生命周期随进程，进程内有效。
* **引导例外**：内核 Action ID 是唯一随内核清单钉住的 ID 集（名字解析与 lockfile 机制运行之前即需确定）。此例外不违反「ID 不可设置」——那是创建接口的规则；内核清单是分配协议认可的钉住记录（ID 规格 §15）。

## 3. 契约决定

### 3.1 错误码合并

* 召回族（recall / recall_set）的「不存在」「无权 / 不可达」「私有域外」合并为单一 `NOT_FOUND` 响应。
* 此为 ID 规格 §7 不变量的 ABI 落点：Recall 不得成为存在性预言机。
* 本地操作（Tier 0、句柄域内）的错误可以精确；跨边界必须糊。

### 3.2 就绪与可达分离

* `recall` 立即返回句柄，内容异步落地——「按需召回 + 分级缓存」的接口表达，缓存全部隐藏在就绪语义之后。
* `read` 在内容未就绪时等待就绪，或按 flags 返回 `PENDING`。
* `wait` 是唯一的阻塞汇聚点：内容就绪、执行完成、墓碑到达均为事件。
* 验证失败的响应不改变本地状态（完整性绑定 §13），就绪事件不因失败响应触发。

### 3.3 未验证不进执行路径

* `spawn` 与 `submit` 的目标内容必须已完成完整性验证（完整性绑定 §13）。
* 验证在 recall 就绪链内完成；未通过即 `NOT_FOUND`，与未命中不可区分。

## 4. Action Request 与 Execution

### 4.1 Action Request

一次行为请求，为对象（Entity）。最小字段：

| 字段 | 含义 |
| --- | --- |
| id | 自身身份：共享时为全局 ID，否则为本地句柄 |
| action | 目标 Action 的 Entity ID |
| target | 目标 Entity 引用 |
| params | 参数内容（内容根可选，待定） |
| requester | 请求方上下文，由会话携带（可选） |

* 请求的构造是 Tier 0：本地对象，malloc 级。
* 请求的提交是 Tier 1：进入执行体系后不可变。
* 超时、优先级、重试策略字段待定。

### 4.2 Execution

一次具体执行，为对象（Entity）。最小字段：

| 字段 | 含义 |
| --- | --- |
| id | 自身身份 |
| request | 对应 Action Request 引用 |
| handler | 执行实现引用（§4.3） |
| state | pending / running / done / failed / cancelled |
| result | 结果内容引用 |
| error | 失败信息（若失败） |

* Execution 与 Action、Action Request 三者分离（README-2.md §7），各自为 Entity，可审计、可召回。
* Execution 只描述一次实际发生的执行，不承担重试语义。

### 4.3 Handler 与 Runtime

* **Handler**：独立的执行实现实体。本稿仅约束：Execution 由 Handler 产出；Handler 不得改写 Action 契约（README-2.md §4.1）。注册、发现与绑定方式待定。
* **Runtime**：负责动态库装载及调用执行（README-2.md §7.4），驻进程。完整职责边界，及其与 Process、Execution、Handler 的关系，待定。
* 内核 Action 的 Handler 即内核自身；用户 Action 的 Handler 经 ELF Symbol 直调路径执行。

## 5. 小实体支持

大量小实体（数据库行、Tag、临时对象）是常态负载。边际成本必须为 malloc 级，不是 open 级。

* **本地 CRUD 不进内核、不 hash、不签名。** create / read / write / tag_* / release 为函数调用。
* **内容内联阈值**：小内容驻留句柄表槽位，不启用 Block / Stream 机制。存储布局由实现自选（README-2.md §2.4），不向上层暴露。
* **句柄表为稠密槽位数组**（槽位 + 世代），O(1) 分配与释放；实体即槽位条目，裸实体的物理形态为「句柄 + 内容」。
* **本地 Tag 内联**为父记录属性；Tag 的实体化沿晋升闭包在晋升时完成（与「句柄不出境」同一条规则的两面）。
* **区域分配与批量回收**：成片创建、成片丢弃为单次操作，无逐实体簿记。
* **内容根推迟计算**：本地实体不 hash、不签名；内容根与清单在晋升时产生（ID 规格 §9）。
* **边界批量**：promote_many / recall_set 为一等接口；Recall 按引用图预取（ELF 依赖树即预取计划）。
* **并发**：槽位分配为每线程缓存 + 无锁 freelist；释放可批。

### 成本模型

| 操作 | 成本 |
| --- | --- |
| create / read / write / tag_* / release（本地） | O(1)，无系统调用，无 hash |
| promote | 一次系统调用 + 内容根 + 签名 |
| recall | 一次系统调用（异步），验证按需 |
| delete（未共享 / 已共享） | 一次释放 / 一次签名墓碑 |
| bind | 首次一次系统调用，其后槽位调用 |

## 6. 边界

以下不作为本稿职责：

* 无路径 / 名称查找：人类可读视图归兼容层（README-2.md §10）；系统内不存在名称解析路径。
* 无全局查询与事务：归上层系统（README-2.md 原则 9）。
* 无动态链接调用面：Action 直调沿用 ELF 机制。
* 无存储策略接口：Block / Stream 不作为公开接口（README-2.md §11）。
* 无授权语义：仅保留 credential 参数位。
* 不重新发明内存、线程、信号：沿用传统机制。
* 不为小实体改变对象模型：性能差异由实现层吸收，API 层语义统一。

## 7. 安全不变量

| 不变量 | 防御 / 保障目标 |
| --- | --- |
| create 无 ID 参数 | ID 不可设置，不可瞄准撞号 |
| 召回族错误合并 | Recall 无存在性预言机 |
| 未验证不进执行路径 | 伪造代码不可执行 |
| serialize 强制闭包 | 句柄不出境，重用不跨节点混淆 |
| delete 分叉由共享状态决定 | 墓碑仅随共享而生 |
| 本地 CRUD 零系统调用 | 小实体 malloc 级成本 |
| 内核对象数 ∝ 共享圈 | 内核负载不随数据总量增长 |
| 晋升是唯一付验证成本处 | 本地生灭零簿记 |
| 同一契约、实现可换 | API 对象模型统一 |

## 8. 待定

* 推荐 ABI 规约的 syscall 定稿（传参、返回、错误通道）。
* bind token 生命周期与跨线程语义。
* Handler 的注册、发现与绑定。
* Runtime 的完整职责边界（与 Process、Execution、Handler 关系）。
* Action Request 的参数编码与可选字段（超时、优先级、重试）。
* recall_set 部分成功语义与预取策略。
* credential 参数位的确切形态。
* 内联阈值数值、区域回收语义、世代号细则。
* 内核 Action 清单的钉住载体（随内核二进制或独立清单 Entity）。
* wait 事件集的完整枚举。
