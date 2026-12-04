import Neora.Basic
import Neora.Crypto

/-!
# Neora.VersionChain — 版本链

对应 syscall.md §10.3（版本单调 + 前版引用哈希链）与 sync.md §2.2、§4
（血统链、因果序、修剪）。本模块覆盖 L0/L1：版本信封结构与
`version_monotone`（第一批定理清单，formalization.md §3）。
血统异常（同父两子即污染）与修剪纪律随 M4 的 Sync 模块展开。
-/

namespace Neora

/-- 版本信封：版本号 + 前版引用 + 内容根（syscall.md §10.3）。
前版引用的语义是出处与因果（sync.md §4.1），不是竞争历史。 -/
structure Version where
  /-- 版本号：沿链单调递增。 -/
  no : VersionNo
  /-- 前版引用（哈希链）。链首（创世版本）为 `none`。 -/
  prev : Option Crypto.Hash
  /-- 内容根（内容哈希）。 -/
  content : Crypto.Hash

/-- 版本链：新版本在表头（newest-first）。 -/
abbrev Chain := List Version

/-- 取链上第 `k` 个版本（0 = 最新）。核心库无 `List.get?`，骨架自备。 -/
def Chain.get? : Chain → Nat → Option Version
  | [], _ => none
  | v :: _, 0 => some v
  | _ :: rest, k + 1 => Chain.get? rest k

/-- 单调性：相邻版本号恰好差一（「版本号单调递增 + 前版引用哈希链」
的 M1 骨架形态；完整形态还要求 `prev` 指向前版内容哈希，随
Manifest / 共享提交接入后补全）。 -/
def Chain.Monotone : Chain → Prop
  | [] => True
  | [_] => True
  | v :: v' :: rest => v.no = v'.no + 1 ∧ Chain.Monotone (v' :: rest)

/-- `version_monotone`：单调链上任意相邻两版，新版号恰为旧版号加一。
骨架形态；全序推论（任意 i < j ⟹ 第 i 个版本号 > 第 j 个）由归纳直接可得，
随 M2 的索引引理库一并补全。 -/
theorem version_monotone :
    ∀ (c : Chain), c.Monotone →
      ∀ k v v', c.get? k = some v → c.get? (Nat.succ k) = some v' →
        v.no = v'.no + 1 := by
  intro c
  induction c with
  | nil =>
    intro h k v v' hk _
    simp [Chain.get?] at hk
  | cons w c' ih =>
    intro h k v v' hk hk'
    cases hc' : c' with
    | nil =>
      subst hc'
      simp [Chain.get?] at hk'
    | cons x rest =>
      subst hc'
      rcases k with _ | k
      · simp only [Chain.get?] at hk hk'
        injection hk with heq
        subst heq
        injection hk' with heq'
        subst heq'
        exact h.1
      · simp only [Chain.get?] at hk hk'
        exact ih h.2 k v v' hk hk'

-- 版本链生长点（syscall.md §15、§10.3） ----------------------------

/-- 版本链生长点（syscall.md §15）：签名版本仅由共享提交（commit）产生。 -/
inductive Grow : Chain → Chain → Prop where
  | commit (c : Chain) (v : Version) (hmono : Chain.Monotone (v :: c)) :
      Grow c (v :: c)

/-- 链状态：版本链 + 本地未共享写入（syscall.md §6.2——本地写入
不产生版本，§10.3）。 -/
structure ChainState where
  chain : Chain
  dirty : Bool

/-- 本地操作：写（不触链）与共享提交（链的唯一生长点）。 -/
inductive ChainOp : ChainState → ChainState → Prop where
  | write (s : ChainState) : ChainOp s { s with dirty := true }
  | commit (s : ChainState) (v : Version)
      (hmono : Chain.Monotone (v :: s.chain)) :
      ChainOp s { s with chain := v :: s.chain, dirty := false }

/-- 版本链生长点唯一：链变化只经 commit——本地写入不产生版本
（syscall.md §10.3、§6.2）。 -/
theorem growth_only_at_commit {s s' : ChainState} (h : ChainOp s s')
    (hgrow : s'.chain ≠ s.chain) :
    ∃ v, s'.chain = v :: s.chain ∧ Chain.Monotone s'.chain := by
  cases h with
  | write => exact absurd rfl hgrow
  | commit v hmono => exact ⟨v, rfl, hmono⟩

end Neora
