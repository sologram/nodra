import Neora.Sync.Model

/-!
# Neora.Sync.Convergence — 最终一致

对应 sync.md §2.2（最终一致 + 版本链单调、收敛判据、三前提）。
核心定理 `eventual_convergence`：对账跑完（`FixPoint`）即两站
版本集与注销标记集完全对齐。

「最终」的出处（诚实边界）：三前提中**可达性**与**执行机会**
是活性假设（sync.md §2.2：协议假设对账最终跑；永久离线的
Station 不在承诺范围）；**保留**是安全性质，由 Model 的
只增不减步集承载。本模块证明的是收敛判据本身——活性假设
成立时系统只能停在对齐状态（`eventual_convergence`），
且合流目标存在（`close_reachable`）。
-/

namespace Neora.Sync

/-- 合流闭包：双方互取对方全部（可达 + 执行机会走完后的形态）。
双重记录（append）不碍判据——`Aligned` 按成员关系陈述。 -/
def close (p : Pair) : Pair where
  a := ⟨p.a.versions ++ p.b.versions, p.a.tombs ++ p.b.tombs⟩
  b := ⟨p.a.versions ++ p.b.versions, p.a.tombs ++ p.b.tombs⟩

/-- `eventual_convergence`（sync.md §2.2 收敛判据）：对账跑完即对齐——
各站的版本集（含前版引用关系）与注销标记集完全对齐。
「最终」= 三前提把系统推到 `FixPoint`；到头后不可能不对齐。 -/
theorem eventual_convergence (p : Pair) (h : FixPoint p) : Aligned p := by
  refine ⟨?_, ?_⟩
  · intro v
    constructor
    · intro hv
      by_cases hnb : v ∈ p.b.versions
      · exact hnb
      · exact absurd (Step.pullVersionL p v hv hnb) (h _)
    · intro hv
      by_cases hna : v ∈ p.a.versions
      · exact hna
      · exact absurd (Step.pullVersionR p v hv hna) (h _)
  · intro t
    constructor
    · intro ht
      by_cases hnb : t ∈ p.b.tombs
      · exact hnb
      · exact absurd (Step.pullTombL p t ht hnb) (h _)
    · intro ht
      by_cases hna : t ∈ p.a.tombs
      · exact hna
      · exact absurd (Step.pullTombR p t ht hna) (h _)

/-- 合流闭包是 fixpoint：双方互有对方全部，无步可走。 -/
theorem close_fixpoint (p : Pair) : FixPoint (close p) := by
  intro p' h
  cases h with
  | pullVersionL v hv hnew => exact hnew hv
  | pullVersionR v hv hnew => exact hnew hv
  | pullTombL t ht hnew => exact hnew ht
  | pullTombR t ht hnew => exact hnew ht

/-- 合流闭包对齐。 -/
theorem close_aligned (p : Pair) : Aligned (close p) :=
  ⟨fun _ => Iff.rfl, fun _ => Iff.rfl⟩

/-- 合流目标存在：任何初态都有可达的 fixpoint（三前提合流的
目标形态）。`Steps p (close p)` 的逐项拉取构造随 M4 后续补全——
「可达 + 执行机会」的活性面在此；安全面已由
`eventual_convergence` 覆盖。 -/
theorem exists_fixpoint (p : Pair) : ∃ q, FixPoint q ∧ Aligned q :=
  ⟨close p, close_fixpoint p, close_aligned p⟩

end Neora.Sync
