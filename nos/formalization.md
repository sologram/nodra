# Neora 形式化路线：可行性拆解与 Lean 项目结构

**版本**：v0.1\
**状态**：设计稿\
**日期**：2026-12-04\
**上游**：syscall.md v0.4（契约规格）、README.md v0.4（架构规范）\
**跨引**：id.md v0.1（Entity ID）；hotswap.md v0.7（热切换协议）；hotswap-tiers.md v0.5（感知档位）；sync.md v0.3（同步与分布式协作）；boot.md v0.8（自举与升级）；proc.md v0.1（进程模型）；station.md v0.1（Station 与域边界）

**注**：本文是形式化可行性研究，不是系统规格。凡本文表述与规格文档冲突处，以规格文档为准。本文不引入新契约原语、不另立花名；被形式化对象的术语一律沿用各规格文档的词表。

---

## 0. 范围与目的

回答一个问题：**Neora 设计能否用 Lean 形式化，以及从哪里切入。**

结论：

1. 能。规格语言已经处于半形式化状态——「安全不变量表 + 判据 + 前提」结构可直接翻译为定理陈述。
2. 全量形式化不现实（GUI、接口设计意图、部署层策略、以及一批明确标注的待定项）。
3. 正确切入点是**协议内核**：Entity ID 不变量、版本链、热切换状态机、token 与晋升。形式化会逼出规格中隐藏的矛盾与欠定处，这是主要收益。
4. 载荷与协议全链使用**逻辑序**（sync.md §2.4 物理时钟不进判据），对形式化友好。

---

## 1. 可行性分层

| 层 | 内容 | 可行性 | 产物形态 |
| --- | --- | --- | --- |
| L0 载荷 | ID 字节、版本信封、清单、交接块结构 | 完全可行 | `def` / `structure` |
| L1 单实体状态机 | 版本链、ID 生命周期、token 表、晋升 / 注销 | 完全可行 | 状态机 + 归纳证明 |
| L2 安全不变量 | id.md、syscall.md §15、hotswap.md §9 的不变量表 | 可行，核心价值 | `theorem` |
| L3 分布式 | 对账、最终一致、修剪、离线合流 | 可行但重（并发模型量级） | 状态机 + 收敛证明 |
| L4 外围 | GUI、pi/mi/ui/si 设计意图、部署策略 | 不可 / 不值 | 出范围 |

---

## 2. 文档到 Lean 模块的映射

### 2.1 id.md 身份字节 → `Neora.Id`（入门最佳）

**定义**：`GlobalId`（128 bit 不透明——无结构、无语义位、上层不依赖数值序）；`LocalHandle`（槽位 × 世代）；生成机制（PRF(seed, counter) 与 Feistel(counter) 二选一先留抽象接口）；晋升（句柄出境、引用闭包传递）；ID 生命周期（领取 / 晋升 / 注销）。

**定理**：

* `id_no_reuse`——注销后全局 ID 永不复用（状态机不变量）；
* `handle_not_exported`——serialize 强制闭包，句柄不出境（可做类型级保证）；
* `promotion_closure`——晋升沿引用闭包传递；
* `unpromoted_invisible`——未晋升，同步机器不可见（结构不可能）。

**公理**：密码学假设（PRF 不可预测、派生单向、批内不可推断）。「最小熵 ≥ 128 bit」是计算不可行性，无法在 Lean 内证明，公理化或以计数表述。

### 2.2 版本链 / sync.md → `Neora.VersionChain` / `Neora.Sync`

**定义**：版本 =（versionNo, prevRefHash, contentHash）；血统链（不可变 kind）；墓碑；修剪判据（回滚视界一代 + 可达性）；对账协议（拉 + 提示 + 对账）。

**定理**：

* `version_monotone`——版本号沿前版引用单调（结构归纳）；
* 因果序 = 哈希链导出的偏序（接近定义）；
* `replay_impossible`——回放 / 降级不可行（哈希碰撞抗性公理下）；
* `no_fork_immutable`——不可变 kind 分叉不可能；血统异常即污染信号（hotswap-tiers.md 之外的不变量）；
* `eventual_convergence`——**最终一致**：可达 + 保留 + 执行机会 ⟹ 各 Station 的版本集（含前版引用关系）与注销标记集完全对齐（sync.md §2.2 三前提）。Station 建模为状态机、对账为消息交换，这是真正的分布式收敛证明，为本路线最重的定理。

**公理 / 出范围**：可变 kind 合并语义（sync.md §4.4 明言「系统不承诺」，参考框架不形式化）；物理时钟不进判据（全协议逻辑序，已规避）。

### 2.3 hotswap.md 热切换 → `Neora.HotSwap`（核心价值）

**定义**：活进程 = 影子进程 + 执行（影子 = 一切减执行）；交接块 = token 表 + 调度上下文 + 在途调用 + Environment 绑定 + 资源区；两级闭包判据（影子进程 = 不可重建状态才进；悬停执行 = 仅地板切换随行）；**指针判据**（闭包内活指针 ∈ token ∪ 悬停执行自指，谓词可直接写）；五步状态机（发现 → 验证 → 符号绑定 → 切换 → 落账）；试用期 = 切换后、落账前；三笔债（状态可交接、引用走 token、版本可诊断）。

**定理**：

* `switch_linearizable`——切换可线性化（「换手时刻即线性化点」，hotswap.md §3c）。**落法：每条调用的线性化，不是全局点**——切换不是瞬时全局事件，每条调用各有自己的换手点；协议只承诺逐调用成立，且合法换手中各点允许互不相同（`per_call_not_global`）。
* `call_no_tear`——调用帧不跨代撕裂：一个调用整体归属一代的投递语义（hotswap.md §3b）；
* `pointer_sound`——闭包内无违规活指针（指针判据的可验收改写）；
* `invariants_preserved`——切换前后 syscall.md §15 各条安全不变量成立（hotswap.md §9 的对照口径）；
* `rollback_not_undo`——回滚 = 冷入 + 状态进，版本链只向前，不是撤销（hotswap.md §5）；
* `trial_side_effect_constraint`——试用期内不可逆共享提交禁令（要么可逆、要么推迟到落账后）；
* 12 档感知偏序（hotswap-tiers.md）——序理论，容易。

**待定挡路**：交接块字节布局、闭包载荷选边（hotswap.md §10 明确挂待定）——`structure` 字段先留 `abstract`，不阻塞上层定理。

### 2.4 syscall.md 调用面 → `Neora.Call`

**定义**：单一入口 `call(token, frame)`；全异步模型（Action Request / Execution / poll / PENDING）；token 链根收口（装载器种入初始 token）。

**定理**：

* `unverified_not_exec`——未验证不进执行路径；
* 验证失败不改本地状态（无污染缓存）；
* 版本链生长点唯一——签名版本仅由 promote / commit 产生（构造器受限）；
* 「验证材料仅在晋升产生」（syscall.md §15 成本口径）——ghost state 记账；
* `call_bounded_return`——call 有界返回（hotswap.md §3c 的前提）——liveness，需公平性 / 时间假设。

**出范围**：「契约无隐式阻塞点」需完整调度模型才可表述，先做结构近似。

### 2.5 boot.md / station.md → `Neora.Boot` / `Neora.Domain`（外围，后置）

* boot：boot 记录、锚轮换、「签名链 → anchor」的信任传递可证；**固件验证第一块 Live USB = 天然公理**（boot.md §0 已承认是模型边界）。
* station：三层域（Account / Station / Cluster）= 偏序结构；「隔离不传递」是其上的定理。

---

## 3. 定理候选清单（第一批）

| 定理 | 陈述 | 出处 |
| --- | --- | --- |
| `id_no_reuse` | 注销后全局 ID 永不复用 | id.md §ID 生命周期、syscall.md §15 |
| `handle_not_exported` | 句柄不出境（serialize 强制闭包） | id.md §本地句柄 |
| `version_monotone` | 版本号沿前版引用单调 | syscall.md §10.3、sync.md §2.2 |
| `no_fork_immutable` | 不可变 kind 不分叉；分叉即污染信号 | sync.md §4.1 |
| `replay_impossible` | 回放 / 降级不可行 | sync.md §2.2 |
| `pointer_sound` | 闭包内无违规活指针 | hotswap.md §3a 指针判据 |
| `call_no_tear` | 调用帧不跨代撕裂 | hotswap.md §3b |
| `switch_linearizable` | 每条调用的线性化点（非全局点）落在调用区间内且与调用同代 | hotswap.md §3c |
| `rollback_not_undo` | 回滚不撤销版本链 | hotswap.md §5 |
| `unverified_not_exec` | 未验证不进执行路径 | syscall.md §15 |
| `eventual_convergence` | 三前提 ⟹ 版本集 + 墓碑集对齐 | sync.md §2.2 |

---

## 4. Lean 项目结构

```text
nos/lean/                     # Lean 4 项目（工具链见 lean-toolchain）
├── lakefile.toml              # Lake 构建
├── lean-toolchain             # 固定 Lean 版本
├── README.md
└── Neora/
    ├── Crypto.lean            # 公理层：PRF / 签名 / 哈希抗碰撞，全部安全定理的挂点
    ├── Basic.lean             # 基础类型：EntityId、Hash、Version、Token、Kind
    ├── Id.lean                # id.md：全局 ID / 本地句柄 / 晋升 / 生命周期
    ├── Manifest.lean          # 清单、内容根、完整性绑定（syscall.md §10）
    ├── VersionChain.lean      # 版本链：单调、因果序、血统异常、修剪
    ├── Call.lean              # 调用面：call(token,frame)、异步模型（syscall.md §1–5）
    ├── Proc.lean              # 进程 / 影子进程 / 交接块 / 悬停执行（proc.md、hotswap.md §3a）
    ├── HotSwap/
    │   ├── Basic.lean         # 核心模型、三笔债、两级闭包判据、指针判据
    │   ├── Protocol.lean      # 五步状态机、切换协商、试用期、落账
    │   ├── Linearization.lean # 线性化证明 + 不跨代撕裂（最难的单点）
    │   └── Tiers.lean         # 12 档感知偏序（hotswap-tiers.md）
    ├── Sync/
    │   ├── Model.lean         # Station 状态机、对账协议、变更传播（含墓碑/注销，§3.3、§4.2）
    │   └── Convergence.lean   # eventual_convergence（最重的定理）
    ├── Boot.lean              # boot 记录、锚、信任链（固件信任根留 axiom）
    ├── Domain.lean            # 三层域、隔离不传递（station.md）
    ├── Invariants.lean        # syscall.md §15 / id.md 安全不变量的统一陈述
    └── Examples.lean          # 小场景可执行规格（切换/对账两场景同文件）
```

依赖链：`Crypto → Id → VersionChain → Call → Proc → HotSwap → Sync`；Invariants 横切。M1–M2 可不依赖 mathlib（纯结构 + 归纳）；序理论（Tiers、Domain）与偏序证明再引入 mathlib。

---

## 5. 里程碑

| 里程碑 | 内容 | 产出 | 量级 | 状态 |
| --- | --- | --- | --- | --- |
| M1 | Crypto + Basic + Id + VersionChain | 单实体不变量（`id_no_reuse`、`version_monotone` 等） | 天级 | ✅ 完成（`0bbce63`） |
| M2 | Proc + HotSwap/Basic + Protocol + Invariants | 状态机 + 不变量保持（`pointer_sound`、`rollback_not_undo`） | 周级 | ✅ 完成（`8bb5485`） |
| M3 | HotSwap/Linearization | `switch_linearizable`、`call_no_tear` | 月级 | ✅ 完成（`8bb5485`，每条调用的线性化） |
| M4 | Sync/Convergence | `eventual_convergence`（+ `exists_fixpoint_reachable`、`prune_loses_version`、`monotone_no_fork`） | 月级 | ✅ 完成（`8fd1445`、`2a0bcab`） |
| M5 | Boot + Domain + Tiers | 外围补全（`trust_transfers`、`quarantine_not_transitive`、`le_trans`） | 周级 | ✅ 完成（`7db13cd`） |
| M6 | Call + Manifest + Examples | 补齐模块树（`unverified_not_exec`、`token_chain_root`、`swap_scenario`） | 周级 | ✅ 完成（`b2346a1`） |
| M7 | 定理清单收口 | `unbound_handle_blocks_export`、`promotion_closure`、`unpromoted_invisible`、`replay_rejected`、`growth_only_at_commit`、`material_only_at_promote` | 周级 | ✅ 完成 |

M1 + M2 做完即兑现「逼出规格矛盾」的价值。最易藏矛盾处：指针判据与悬停执行豁免的交界；试用期副作用约束与落账语义的一致性；三笔债的强制点（工具链 / 就绪 / 切换）与 hotswap.md §10 待定的相互依赖。

**完成注记**：§6 验收口径已满——第一批定理清单全部落成 Lean 语句，`id_no_reuse`、`version_monotone`、`pointer_sound`、`rollback_not_undo` 四条完整证明。M2/M3 建模逼出的四处规格欠定已写回 hotswap.md §10（见 §6 回馈记录）。全套在 nos/lean/ 构建通过、无 `sorry`。

---

## 6. 边界与待定

**出范围（不形式化）**：GUI（gui.md）与渲染 / 布局；pi/mi/ui/si 的设计意图（interface.md）；mi 的学习语义；部署层策略（对账频率、修剪代数、健康否决时长）；可变 kind 合并语义（系统不承诺）。

**公理（不可证，只能假设）**：

* 密码学三条——PRF 不可预测 / 派生单向、签名不可伪造、哈希抗碰撞；
* 「最小熵 ≥ 128 bit」「批内不可推断」的计算不可行性；
* 物理信任根——固件验证第一块 Live USB（boot.md §0 模型边界）；
* 公平性假设——「call 有界返回」「对账最终获得调度」。

**待定依赖（形式化将逼其收口）**：交接块字节布局与闭包载荷选边（hotswap.md §10）；ABI / 清单扩展字段（syscall.md §16）；悬停执行入口语义（proc.md §10）。处理方式：先以 `abstract` 字段占位，不阻塞上层定理；定稿后替换。

**回馈记录（M2/M3 建模逼出的规格欠定，已写回 hotswap.md §10 待定）**：

1. **试用期旧闭包的实义**——§3a「影子进程不换」与 §5「旧闭包驻留、落账后释放」的关系、消费方、释放时机均未定义；
2. **换手点的端点约定**——未跨越切换的调用，其线性化点在区间端点还是生命之外；逐调用读法下必选（M3 按端点约定建模）；
3. **调用帧的组成粒度**——「半帧」所指的撕裂形态未定义，`call_no_tear` 只在整帧粒度上有意义；
4. **试用期副作用约束的第二分支**——「旧代可解析格式」分支的适用条件与判据，倾向与「切换回旧版细则」合并裁决。

**验收口径**：形式化开发的完成判据不是「全部定理证毕」，而是——第一批定理清单中的陈述全部落成 Lean 语句（含公理挂点），且 `id_no_reuse`、`version_monotone`、`pointer_sound`、`rollback_not_undo` 四条完整证明。这四条覆盖身份、版本链、闭包安全、回滚语义四个面，足以检验规格内核的自洽性。
