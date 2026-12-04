import Neora.VersionChain
import Neora.HotSwap.Basic

/-!
# Neora.HotSwap.Protocol — 五步状态机、试用期、落账、回滚

对应 hotswap.md §5（五步与试用期）、§6（落账与持久化）。
核心定理 `rollback_not_undo`：回滚 = 冷入 + 状态进——字节回、
状态进，版本链只向前，状态整体倒拨（撤销）在版本链上不存在。
-/

namespace Neora.HotSwap

/-- 系统状态（骨架）：版本链、现役字节、落账点、试用期、当前交接块。
交接块字节布局与闭包载荷选边待定（hotswap.md §10）——交接块以
抽象值携带，不建字节布局。 -/
structure SysState where
  chain : Chain
  running : VersionNo
  committed : VersionNo
  trial : Bool
  block : Proc.HandoffBlock

/-- 落账 = 提交（hotswap.md §6）：生效点恒当场——落笔那一刻，
世界认定新版本（或回退后的旧版本）。落账后试用期结束，旧闭包释放。 -/
def settle (s : SysState) : SysState :=
  { s with trial := false, committed := s.running }

/-- 回滚 = 冷入 + 状态进（hotswap.md §5）：字节回（执行换给旧字节的
冷入装载）、状态进（旧代码接手链上当前状态，以自己的字节继续写未来）。
回滚不是撤销，是又一次切换——不产生新版本、不删旧版本、不动交接块。 -/
def rollback (s : SysState) : SysState :=
  { s with running := s.committed, trial := false }

/-- `rollback_not_undo`：回滚不撤销——字节回、状态进。
旧闭包保得住的只有本地未共享写入与现场作证；状态整体倒拨
（撤销）在版本链上不存在（hotswap.md §5；syscall.md §10.3 版本链只向前）。 -/
theorem rollback_not_undo (s : SysState) :
    (rollback s).chain = s.chain ∧
      (rollback s).running = s.committed ∧
        (rollback s).trial = false :=
  ⟨rfl, rfl, rfl⟩

/-- 回滚带走的是当前状态：交接块原样随行（现场作证）。 -/
theorem rollback_keeps_state (s : SysState) :
    (rollback s).block = s.block :=
  rfl

/-- 热切换协议（hotswap.md §5 五步与试用期）：

1. 发现——recall 新版到缓存（不动系统状态）；
2. 验证——syscall.md §10.5 标准流程（不动系统状态）；
3. 符号绑定——bind 预检全集，dry-run 不铸 token（不动系统状态）；
4. 切换——交接 + 切换引用：影子进程过桥，执行换人；试用期开始；
5. 落账——boot 记录 / pin / token 状态持久化；试用期结束。

试用期 = 切换后、落账前：跑了但还没算数。回滚（`rollback` 步）
是又一次切换，走同一套协议。共享提交（`share`）是版本链生长点
（syscall.md §15：签名版本仅由 promote / commit 产生）；
试用期内不得产生不可逆的共享提交（hotswap.md §5 副作用约束）。 -/
inductive Step : SysState → SysState → Prop where
  | discover (s : SysState) : Step s s
  | verify (s : SysState) : Step s s
  | bind (s : SysState) : Step s s
  | switch (s : SysState) (newBytes : VersionNo) (hb : Proc.HandoffBlock)
      (hmem : ∃ v ∈ s.chain, v.no = newBytes)
      (hne : newBytes ≠ s.committed)
      (hjudg : ptrJudgement (survivorsOf hb) (ptrsOf hb)) :
      Step s { s with running := newBytes, block := hb, trial := true }
  | settle (s : SysState) (h : s.trial = true) : Step s (settle s)
  | rollback (s : SysState) (h : s.trial = true) : Step s (rollback s)
  | share (s : SysState) (v : Version)
      (hmono : Chain.Monotone (v :: s.chain))
      (hnotrial : s.trial = false) :
      Step s { s with chain := v :: s.chain }

/-- 版本链只向前：任何切换路径（含回滚）都不回拨链——
新链 = 旧链前置若干新版本（骨架：至多多一版）。 -/
theorem chain_forward {s s' : SysState} (h : Step s s') :
    ∃ pre, s'.chain = pre ++ s.chain := by
  cases h with
  | discover => exact ⟨[], rfl⟩
  | verify => exact ⟨[], rfl⟩
  | bind => exact ⟨[], rfl⟩
  | switch newBytes hb hmem hne hjudg => exact ⟨[], rfl⟩
  | settle h => exact ⟨[], rfl⟩
  | rollback h => exact ⟨[], rfl⟩
  | share v hmono hnotrial => exact ⟨[v], rfl⟩

/-- 试用期副作用约束（hotswap.md §5）：试用期内不得产生不可逆的
共享提交——迁移要么可逆、要么推迟到落账之后。骨架取保守读法：
试用期中版本链不生长。 -/
theorem trial_no_commit {s s' : SysState} (h : Step s s')
    (htr : s.trial = true) : s'.chain = s.chain := by
  cases h with
  | discover => rfl
  | verify => rfl
  | bind => rfl
  | switch => rfl
  | settle => rfl
  | rollback => rfl
  | share v hmono hnotrial =>
    rw [hnotrial] at htr
    cases htr

end Neora.HotSwap
