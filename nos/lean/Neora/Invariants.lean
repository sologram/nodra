import Neora.HotSwap.Protocol

/-!
# Neora.Invariants — 安全不变量统一陈述

对应 hotswap.md §9（安全不变量对照，对照 syscall.md §15 验收口径）。
核心定理 `invariants_preserved`：五步状态机的每一步都保持安全不变量束。
-/

namespace Neora.HotSwap

/-- 安全不变量束（骨架五项；syscall.md §15 全集随 M3/M4 补全）：

* 版本链单调——回放、降级不可行（syscall.md §15 完整性）；
* 现役字节在链上——执行的字节是链上版本（switch 步的 `hmem`）；
* 落账点在链上——落账认定的版本来自链上；
* 交接块指针判据——闭包内无违规活指针（hotswap.md §3a，`pointer_sound`）；
* 试用期一致性——试用期中现役 ≠ 落账点（切换后、落账前）。 -/
structure SafetyInv (s : SysState) : Prop where
  chain_mono : s.chain.Monotone
  running_in : ∃ v ∈ s.chain, v.no = s.running
  committed_in : ∃ v ∈ s.chain, v.no = s.committed
  block_sound : ∀ p ∈ ptrsOf s.block, ¬ dangling (survivorsOf s.block) p
  trial_ok : s.trial = true → s.running ≠ s.committed

/-- `invariants_preserved`：状态机迁移保持安全不变量束
（hotswap.md §9 对照 syscall.md §15 验收口径）。 -/
theorem invariants_preserved {s s' : SysState} (inv : SafetyInv s)
    (h : Step s s') : SafetyInv s' := by
  cases h with
  | discover => exact inv
  | verify => exact inv
  | bind => exact inv
  | switch newBytes hb hmem hne hjudg =>
    exact ⟨inv.chain_mono, hmem, inv.committed_in,
      block_no_dangling hb hjudg, fun _ => hne⟩
  | settle htr =>
    refine ⟨inv.chain_mono, inv.running_in, inv.running_in, inv.block_sound, ?_⟩
    intro hfalse
    simp [settle] at hfalse
  | rollback htr =>
    refine ⟨inv.chain_mono, inv.committed_in, inv.committed_in, inv.block_sound, ?_⟩
    intro hfalse
    simp [rollback] at hfalse
  | share v hmono hnotrial =>
    refine ⟨hmono, ?_, ?_, inv.block_sound, ?_⟩
    · obtain ⟨w, hw_mem, hw_no⟩ := inv.running_in
      exact ⟨w, by simp only [List.mem_cons]; exact Or.inr hw_mem, hw_no⟩
    · obtain ⟨w, hw_mem, hw_no⟩ := inv.committed_in
      exact ⟨w, by simp only [List.mem_cons]; exact Or.inr hw_mem, hw_no⟩
    · intro hfalse
      simp [hnotrial] at hfalse

end Neora.HotSwap
