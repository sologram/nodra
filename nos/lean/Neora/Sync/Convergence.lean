import Neora.Sync.Model

/-!
# Neora.Sync.Convergence — 最终一致

对应 sync.md §2.2（最终一致 + 版本链单调、收敛判据、三前提）。
核心定理 `eventual_convergence`：对账跑完（`FixPoint`）即两站
版本集与注销标记集完全对齐。

「最终」的出处（诚实边界）：三前提中**可达性**与**执行机会**
是活性假设（sync.md §2.2：协议假设对账最终跑；永久离线的
Station 不在承诺范围）；**保留**是安全性质，由 Model 的
只增不减步集承载。本模块证明：

* 收敛判据本身——`eventual_convergence`（到头必对齐）；
* 合流可达——`exists_fixpoint_reachable`（任意初态都有可达的
  对齐 fixpoint，即对账跑完的形态）。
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

/-- 对齐即终点：双方互有全部，无步可走。 -/
theorem aligned_fixpoint (p : Pair) (h : Aligned p) : FixPoint p := by
  intro p' hs
  cases hs with
  | pullVersionL v hv hnew => exact hnew ((h.1 v).mp hv)
  | pullVersionR v hv hnew => exact hnew ((h.1 v).mpr hv)
  | pullTombL t ht hnew => exact hnew ((h.2 t).mp ht)
  | pullTombR t ht hnew => exact hnew ((h.2 t).mpr ht)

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

-- 步迹复合与逐项吸收 ------------------------------------------------

theorem Steps.trans {p q r : Pair} (h1 : Steps p q) (h2 : Steps q r) : Steps p r := by
  induction h2 with
  | refl => exact h1
  | tail s st ih => exact Steps.tail ih st

theorem steps_learn_b (p : Pair) (v : Version)
    (hv : v ∈ p.a.versions) (hnew : v ∉ p.b.versions) :
    Steps p { p with b := p.b.learn v } :=
  Steps.tail (Steps.refl p) (Step.pullVersionL p v hv hnew)

theorem steps_learn_a (p : Pair) (v : Version)
    (hv : v ∈ p.b.versions) (hnew : v ∉ p.a.versions) :
    Steps p { p with a := p.a.learn v } :=
  Steps.tail (Steps.refl p) (Step.pullVersionR p v hv hnew)

theorem steps_mark_b (p : Pair) (t : Tombstone)
    (ht : t ∈ p.a.tombs) (hnew : t ∉ p.b.tombs) :
    Steps p { p with b := p.b.mark t } :=
  Steps.tail (Steps.refl p) (Step.pullTombL p t ht hnew)

theorem steps_mark_a (p : Pair) (t : Tombstone)
    (ht : t ∈ p.b.tombs) (hnew : t ∉ p.a.tombs) :
    Steps p { p with a := p.a.mark t } :=
  Steps.tail (Steps.refl p) (Step.pullTombR p t ht hnew)

/-- 把源站的版本表全部拉进 b（逐项；可达 + 执行机会走完的形态）。 -/
theorem absorb_versions_b : ∀ (vs : List Version) (p : Pair),
    (∀ v ∈ vs, v ∈ p.a.versions) →
      ∃ q, Steps p q ∧ ∀ v ∈ vs, v ∈ q.b.versions := by
  intro vs
  induction vs with
  | nil =>
    intro p _
    exact ⟨p, Steps.refl p, fun v hv => by cases hv⟩
  | cons v vs' ih =>
    intro p hmem
    by_cases hin : v ∈ p.b.versions
    · obtain ⟨q, hq, hqmem⟩ := ih p (fun w hw => hmem w (by simp [hw]))
      refine ⟨q, hq, ?_⟩
      intro w hw
      simp only [List.mem_cons] at hw
      rcases hw with hw | hw
      · rw [hw]
        exact (steps_preserves hq).2.1 v hin
      · exact hqmem w hw
    · have hvin : v ∈ p.a.versions := hmem v (by simp)
      obtain ⟨q, hq, hqmem⟩ := ih { p with b := p.b.learn v }
        (fun w hw => hmem w (by simp [hw]))
      refine ⟨q, Steps.trans (steps_learn_b p v hvin hin) hq, ?_⟩
      intro w hw
      simp only [List.mem_cons] at hw
      rcases hw with hw | hw
      · rw [hw]
        have hv1 : v ∈ ({ p with b := p.b.learn v } : Pair).b.versions :=
          learn_mem p.b v
        exact (steps_preserves hq).2.1 v hv1
      · exact hqmem w hw

/-- 把源站的版本表全部拉进 a。 -/
theorem absorb_versions_a : ∀ (vs : List Version) (p : Pair),
    (∀ v ∈ vs, v ∈ p.b.versions) →
      ∃ q, Steps p q ∧ ∀ v ∈ vs, v ∈ q.a.versions := by
  intro vs
  induction vs with
  | nil =>
    intro p _
    exact ⟨p, Steps.refl p, fun v hv => by cases hv⟩
  | cons v vs' ih =>
    intro p hmem
    by_cases hin : v ∈ p.a.versions
    · obtain ⟨q, hq, hqmem⟩ := ih p (fun w hw => hmem w (by simp [hw]))
      refine ⟨q, hq, ?_⟩
      intro w hw
      simp only [List.mem_cons] at hw
      rcases hw with hw | hw
      · rw [hw]
        exact (steps_preserves hq).1 v hin
      · exact hqmem w hw
    · have hvin : v ∈ p.b.versions := hmem v (by simp)
      obtain ⟨q, hq, hqmem⟩ := ih { p with a := p.a.learn v }
        (fun w hw => hmem w (by simp [hw]))
      refine ⟨q, Steps.trans (steps_learn_a p v hvin hin) hq, ?_⟩
      intro w hw
      simp only [List.mem_cons] at hw
      rcases hw with hw | hw
      · rw [hw]
        have hv1 : v ∈ ({ p with a := p.a.learn v } : Pair).a.versions :=
          learn_mem p.a v
        exact (steps_preserves hq).1 v hv1
      · exact hqmem w hw

/-- 把源站的注销标记表全部拉进 b。 -/
theorem absorb_tombs_b : ∀ (ts : List Tombstone) (p : Pair),
    (∀ t ∈ ts, t ∈ p.a.tombs) →
      ∃ q, Steps p q ∧ ∀ t ∈ ts, t ∈ q.b.tombs := by
  intro ts
  induction ts with
  | nil =>
    intro p _
    exact ⟨p, Steps.refl p, fun t ht => by cases ht⟩
  | cons t ts' ih =>
    intro p hmem
    by_cases hin : t ∈ p.b.tombs
    · obtain ⟨q, hq, hqmem⟩ := ih p (fun u hu => hmem u (by simp [hu]))
      refine ⟨q, hq, ?_⟩
      intro u hu
      simp only [List.mem_cons] at hu
      rcases hu with hu | hu
      · rw [hu]
        exact (steps_preserves hq).2.2.2 t hin
      · exact hqmem u hu
    · have htin : t ∈ p.a.tombs := hmem t (by simp)
      obtain ⟨q, hq, hqmem⟩ := ih { p with b := p.b.mark t }
        (fun u hu => hmem u (by simp [hu]))
      refine ⟨q, Steps.trans (steps_mark_b p t htin hin) hq, ?_⟩
      intro u hu
      simp only [List.mem_cons] at hu
      rcases hu with hu | hu
      · rw [hu]
        have ht1 : t ∈ ({ p with b := p.b.mark t } : Pair).b.tombs :=
          mark_mem p.b t
        exact (steps_preserves hq).2.2.2 t ht1
      · exact hqmem u hu

/-- 把源站的注销标记表全部拉进 a。 -/
theorem absorb_tombs_a : ∀ (ts : List Tombstone) (p : Pair),
    (∀ t ∈ ts, t ∈ p.b.tombs) →
      ∃ q, Steps p q ∧ ∀ t ∈ ts, t ∈ q.a.tombs := by
  intro ts
  induction ts with
  | nil =>
    intro p _
    exact ⟨p, Steps.refl p, fun t ht => by cases ht⟩
  | cons t ts' ih =>
    intro p hmem
    by_cases hin : t ∈ p.a.tombs
    · obtain ⟨q, hq, hqmem⟩ := ih p (fun u hu => hmem u (by simp [hu]))
      refine ⟨q, hq, ?_⟩
      intro u hu
      simp only [List.mem_cons] at hu
      rcases hu with hu | hu
      · rw [hu]
        exact (steps_preserves hq).2.2.1 t hin
      · exact hqmem u hu
    · have htin : t ∈ p.b.tombs := hmem t (by simp)
      obtain ⟨q, hq, hqmem⟩ := ih { p with a := p.a.mark t }
        (fun u hu => hmem u (by simp [hu]))
      refine ⟨q, Steps.trans (steps_mark_a p t htin hin) hq, ?_⟩
      intro u hu
      simp only [List.mem_cons] at hu
      rcases hu with hu | hu
      · rw [hu]
        have ht1 : t ∈ ({ p with a := p.a.mark t } : Pair).a.tombs :=
          mark_mem p.a t
        exact (steps_preserves hq).2.2.1 t ht1
      · exact hqmem u hu

-- 起源：步迹不造新内容 ------------------------------------------------

theorem step_origin {p p' : Pair} (h : Step p p') :
    (∀ v, v ∈ p'.a.versions → v ∈ p.a.versions ∨ v ∈ p.b.versions) ∧
      (∀ v, v ∈ p'.b.versions → v ∈ p.a.versions ∨ v ∈ p.b.versions) ∧
        (∀ t, t ∈ p'.a.tombs → t ∈ p.a.tombs ∨ t ∈ p.b.tombs) ∧
          (∀ t, t ∈ p'.b.tombs → t ∈ p.a.tombs ∨ t ∈ p.b.tombs) := by
  cases h with
  | pullVersionL v hv hnew =>
    refine ⟨fun w x => Or.inl x, fun w x => ?_, fun u x => Or.inl x,
      fun u x => Or.inr x⟩
    simp [LocalState.learn, List.mem_cons] at x
    rcases x with rfl | x
    · exact Or.inl hv
    · exact Or.inr x
  | pullVersionR v hv hnew =>
    refine ⟨fun w x => ?_, fun w x => Or.inr x, fun u x => Or.inl x,
      fun u x => Or.inr x⟩
    simp [LocalState.learn, List.mem_cons] at x
    rcases x with rfl | x
    · exact Or.inr hv
    · exact Or.inl x
  | pullTombL t ht hnew =>
    refine ⟨fun w x => Or.inl x, fun w x => Or.inr x, fun u x => Or.inl x,
      fun u x => ?_⟩
    simp [LocalState.mark, List.mem_cons] at x
    rcases x with rfl | x
    · exact Or.inl ht
    · exact Or.inr x
  | pullTombR t ht hnew =>
    refine ⟨fun w x => Or.inl x, fun w x => Or.inr x, fun u x => ?_,
      fun u x => Or.inr x⟩
    simp [LocalState.mark, List.mem_cons] at x
    rcases x with rfl | x
    · exact Or.inr ht
    · exact Or.inl x

theorem steps_origin {p p' : Pair} (h : Steps p p') :
    (∀ v, v ∈ p'.a.versions → v ∈ p.a.versions ∨ v ∈ p.b.versions) ∧
      (∀ v, v ∈ p'.b.versions → v ∈ p.a.versions ∨ v ∈ p.b.versions) ∧
        (∀ t, t ∈ p'.a.tombs → t ∈ p.a.tombs ∨ t ∈ p.b.tombs) ∧
          (∀ t, t ∈ p'.b.tombs → t ∈ p.a.tombs ∨ t ∈ p.b.tombs) := by
  induction h with
  | refl =>
    exact ⟨fun v x => Or.inl x, fun v x => Or.inr x,
      fun t x => Or.inl x, fun t x => Or.inr x⟩
  | tail s st ih =>
    obtain ⟨a1, b1, c1, d1⟩ := ih
    obtain ⟨a2, b2, c2, d2⟩ := step_origin st
    exact ⟨fun v x => (a2 v x).elim (a1 v) (b1 v),
      fun v x => (b2 v x).elim (a1 v) (b1 v),
      fun t x => (c2 t x).elim (c1 t) (d1 t),
      fun t x => (d2 t x).elim (c1 t) (d1 t)⟩

/-- 双向吸收即对齐。 -/
theorem aligned_of_absorbed {p q : Pair} (h : Steps p q)
    (ha : ∀ v, v ∈ p.a.versions → v ∈ q.a.versions ∧ v ∈ q.b.versions)
    (hb : ∀ v, v ∈ p.b.versions → v ∈ q.a.versions ∧ v ∈ q.b.versions)
    (hta : ∀ t, t ∈ p.a.tombs → t ∈ q.a.tombs ∧ t ∈ q.b.tombs)
    (htb : ∀ t, t ∈ p.b.tombs → t ∈ q.a.tombs ∧ t ∈ q.b.tombs) :
    Aligned q := by
  obtain ⟨oa, ob, ota, otb⟩ := steps_origin h
  refine ⟨?_, ?_⟩
  · intro v
    constructor
    · intro hv
      rcases oa v hv with h' | h'
      · exact (ha v h').2
      · exact (hb v h').2
    · intro hv
      rcases ob v hv with h' | h'
      · exact (ha v h').1
      · exact (hb v h').1
  · intro t
    constructor
    · intro ht
      rcases ota t ht with h' | h'
      · exact (hta t h').2
      · exact (htb t h').2
    · intro ht
      rcases otb t ht with h' | h'
      · exact (hta t h').1
      · exact (htb t h').1

/-- 合流可达：任意初态都存在**可达**的对齐 fixpoint——
对账（拉取）跑完的形态。三前提的活性面落在此构造的安全面之内。 -/
theorem exists_fixpoint_reachable (p : Pair) :
    ∃ q, Steps p q ∧ FixPoint q ∧ Aligned q := by
  obtain ⟨q1, h1, m1⟩ := absorb_versions_b p.a.versions p (fun v hv => hv)
  obtain ⟨q2, h2, m2⟩ := absorb_versions_a p.b.versions q1
    (fun v hv => (steps_preserves h1).2.1 v hv)
  obtain ⟨q3, h3, m3⟩ := absorb_tombs_b p.a.tombs q2
    (fun t ht => (steps_preserves (Steps.trans h1 h2)).2.2.1 t ht)
  obtain ⟨q4, h4, m4⟩ := absorb_tombs_a p.b.tombs q3
    (fun t ht =>
      (steps_preserves (Steps.trans (Steps.trans h1 h2) h3)).2.2.2 t ht)
  have hall : Steps p q4 :=
    Steps.trans h1 (Steps.trans h2 (Steps.trans h3 h4))
  have haligned : Aligned q4 :=
    aligned_of_absorbed hall
      (fun v hv => ⟨(steps_preserves hall).1 v hv,
        (steps_preserves (Steps.trans h2 (Steps.trans h3 h4))).2.1 v (m1 v hv)⟩)
      (fun v hv => ⟨(steps_preserves (Steps.trans h3 h4)).1 v (m2 v hv),
        (steps_preserves hall).2.1 v hv⟩)
      (fun t ht => ⟨(steps_preserves hall).2.2.1 t ht,
        (steps_preserves h4).2.2.2 t (m3 t ht)⟩)
      (fun t ht => ⟨m4 t ht,
        (steps_preserves hall).2.2.2 t ht⟩)
  exact ⟨q4, hall, aligned_fixpoint q4 haligned, haligned⟩

end Neora.Sync
