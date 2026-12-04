import Neora.Sync.Model
import Neora.Sync.Convergence
import Neora.HotSwap.Protocol
import Neora.Invariants
import Neora.Call

/-!
# Neora.Examples — 小场景可执行规格

M1–M6 定理在具体（抽象值）场景上的走查：切换步保持安全不变量、
对账拉取一步收敛。场景值用 `Crypto.hash` 的抽象字节构造——
编码待定不影响场景形态（故全体 `noncomputable`）。
-/

namespace Neora.Examples

/-- 场景哈希（编码待定，取抽象空字节的像）。 -/
noncomputable def h : Crypto.Hash :=
  Crypto.hash ⟨#[]⟩

/-- v0 创世版本；v1 其后继（前版引用 v0 的内容根）。 -/
noncomputable def v0 : Version :=
  ⟨0, none, h⟩

noncomputable def v1 : Version :=
  ⟨1, some h, h⟩

-- 场景一：切换步保持安全不变量（hotswap.md 五步之步 4） ---------

noncomputable def s0 : HotSwap.SysState where
  chain := [v1, v0]
  running := 0
  committed := 0
  trial := false
  block := ⟨[]⟩

noncomputable def s1 : HotSwap.SysState where
  chain := [v1, v0]
  running := 1
  committed := 0
  trial := true
  block := ⟨[]⟩

theorem s0_mono : s0.chain.Monotone := by
  simp [s0, v0, v1, Chain.Monotone]

theorem s0_inv : HotSwap.SafetyInv s0 where
  chain_mono := s0_mono
  running_in := ⟨v0, by simp [s0], rfl⟩
  committed_in := ⟨v0, by simp [s0], rfl⟩
  block_sound := fun _ hp => by
    simp [s0, HotSwap.ptrsOf] at hp
  trial_ok := fun htri => by
    simp [s0] at htri

theorem swap_preserves_inv : HotSwap.SafetyInv s1 :=
  HotSwap.invariants_preserved s0_inv
    (HotSwap.Step.switch s0 1 ⟨[]⟩
      ⟨v1, by simp [s0], rfl⟩
      (by decide)
      (by simp [HotSwap.ptrJudgement, HotSwap.ptrsOf, HotSwap.survivorsOf]))

/-- 场景一的结论：切换后试用期成立、现役字节在链上、不变量束保持。 -/
theorem swap_scenario :
    HotSwap.SafetyInv s1 ∧ s1.trial = true ∧ s1.running = 1 :=
  ⟨swap_preserves_inv, rfl, rfl⟩

-- 场景二：两站对账拉取一步即对齐（sync.md §2.2 收敛判据） ---------

noncomputable def p0 : Sync.Pair where
  a := ⟨[v0], []⟩
  b := ⟨[], []⟩

noncomputable def p1 : Sync.Pair where
  a := ⟨[v0], []⟩
  b := ⟨[v0], []⟩

theorem sync_one_pull : Sync.Step p0 p1 :=
  Sync.Step.pullVersionL p0 v0 (by simp [p0]) (by simp [p0])

theorem sync_one_pull_trace : Sync.Steps p0 p1 :=
  Sync.Steps.tail (Sync.Steps.refl p0) sync_one_pull

theorem p1_aligned : Sync.Aligned p1 :=
  ⟨fun _ => Iff.rfl, fun _ => Iff.rfl⟩

/-- 场景二的结论：一步拉取后两站对齐；任意初态都存在可达的
对齐 fixpoint（M4 的 `exists_fixpoint_reachable`）。 -/
theorem sync_scenario :
    (∃ q, Sync.Steps p0 q ∧ Sync.Aligned q) ∧ Sync.Aligned p1 :=
  ⟨⟨p1, sync_one_pull_trace, p1_aligned⟩, p1_aligned⟩

/-- 合流可达在本场景上的实例化。 -/
theorem sync_reachable_fixpoint :
    ∃ q, Sync.Steps p0 q ∧ Sync.FixPoint q ∧ Sync.Aligned q :=
  Sync.exists_fixpoint_reachable p0

end Neora.Examples
