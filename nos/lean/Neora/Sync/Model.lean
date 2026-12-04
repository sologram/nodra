import Neora.VersionChain

/-!
# Neora.Sync.Model — 双站对账模型

对应 sync.md §2（同步模型）、§3.3（注销标记）、§4.1（血统）、§6（对账）。
骨架取**单实体双站**——收敛判据按实体陈述（sync.md §2.2），
多实体 = 逐实体并行。

三前提的操作化（sync.md §2.2 裁决 #16）：

* **保留**——步只增不减（`learn` / `mark` 纯前置，注销标记豁免修剪）；
* **可达 + 执行机会**——两站之间的拉取步（`Step`）最终跑完；
  跑完即 `FixPoint`（无步可走），由 Convergence 的
  `eventual_convergence` 得对齐。
-/

namespace Neora.Sync

/-- 注销标记（sync.md §3.3）：墓碑的最小持久形式。骨架取注销版号
单点（Entity ID 隐含于单实体作用域；签名与注销版哈希待
Manifest 接入）。永久保留、豁免修剪（裁决 #17）。 -/
structure Tombstone where
  no : VersionNo
  deriving DecidableEq

/-- 单实体在单站的本地状态：版本集 + 注销标记集。
收敛判据的两要素（sync.md §2.2）都在这里；版本自带前版引用
（`Version.prev`），故版本集相等即含前版引用关系对齐。 -/
structure LocalState where
  versions : List Version
  tombs : List Tombstone

/-- 采纳版本：纯前置——保留纪律的模型面（sync.md §2.2 前提 2：
变更在相关副本接收前不被修剪）。是否重复由步的前置排除。 -/
def LocalState.learn (s : LocalState) (v : Version) : LocalState :=
  { s with versions := v :: s.versions }

/-- 学习注销标记：纯前置（注销标记永久保留）。 -/
def LocalState.mark (s : LocalState) (t : Tombstone) : LocalState :=
  { s with tombs := t :: s.tombs }

/-- 双站对。 -/
structure Pair where
  a : LocalState
  b : LocalState

/-- 对账步（sync.md §6.1「拉」）：任一站从对方拉取一个未知版本或标记。
提示（§3.1）只决定何时对账，不改变步的形态；对账摘要比对
（§6.1）的产出就是缺失项列表。修剪（§4.2）不入步集——
「保留」前提禁止在对方接收前修剪，步集承载的就是该前提。 -/
inductive Step : Pair → Pair → Prop where
  | pullVersionL (p : Pair) (v : Version)
      (hv : v ∈ p.a.versions) (hnew : v ∉ p.b.versions) :
      Step p { p with b := p.b.learn v }
  | pullVersionR (p : Pair) (v : Version)
      (hv : v ∈ p.b.versions) (hnew : v ∉ p.a.versions) :
      Step p { p with a := p.a.learn v }
  | pullTombL (p : Pair) (t : Tombstone)
      (ht : t ∈ p.a.tombs) (hnew : t ∉ p.b.tombs) :
      Step p { p with b := p.b.mark t }
  | pullTombR (p : Pair) (t : Tombstone)
      (ht : t ∈ p.b.tombs) (hnew : t ∉ p.a.tombs) :
      Step p { p with a := p.a.mark t }

/-- 步迹（对账的执行机会走过的路）。 -/
inductive Steps : Pair → Pair → Prop where
  | refl (p : Pair) : Steps p p
  | tail {p q r : Pair} : Steps p q → Step q r → Steps p r

/-- 收敛判据（sync.md §2.2）：版本集（含前版引用关系）与注销标记集
完全对齐。不可变 kind 到此为止。 -/
def Aligned (p : Pair) : Prop :=
  (∀ v, v ∈ p.a.versions ↔ v ∈ p.b.versions) ∧
    (∀ t, t ∈ p.a.tombs ↔ t ∈ p.b.tombs)

/-- 对账终点 = 无步可走（fixpoint）。三前提合流的终点形态。 -/
def FixPoint (p : Pair) : Prop :=
  ∀ p', ¬ Step p p'

-- 保留纪律的单步形态 ------------------------------------------------

theorem learn_mem (s : LocalState) (v : Version) :
    v ∈ (s.learn v).versions := by
  simp [LocalState.learn, List.mem_cons]

theorem learn_preserves (s : LocalState) (v w : Version) (h : w ∈ s.versions) :
    w ∈ (s.learn v).versions := by
  simp [LocalState.learn, List.mem_cons, h]

theorem mark_mem (s : LocalState) (t : Tombstone) :
    t ∈ (s.mark t).tombs := by
  simp [LocalState.mark, List.mem_cons]

theorem mark_preserves (s : LocalState) (t u : Tombstone) (h : u ∈ s.tombs) :
    u ∈ (s.mark t).tombs := by
  simp [LocalState.mark, List.mem_cons, h]

/-- 单步保留（sync.md §2.2 前提 2）：版本与注销标记只增不减。 -/
theorem step_preserves {p p' : Pair} (h : Step p p') :
    (∀ v, v ∈ p.a.versions → v ∈ p'.a.versions) ∧
      (∀ v, v ∈ p.b.versions → v ∈ p'.b.versions) ∧
        (∀ t, t ∈ p.a.tombs → t ∈ p'.a.tombs) ∧
          (∀ t, t ∈ p.b.tombs → t ∈ p'.b.tombs) := by
  cases h with
  | pullVersionL v hv hnew =>
    exact ⟨fun w x => x, fun w x => learn_preserves _ v w x,
      fun t x => x, fun t x => x⟩
  | pullVersionR v hv hnew =>
    exact ⟨fun w x => learn_preserves _ v w x, fun w x => x,
      fun t x => x, fun t x => x⟩
  | pullTombL t ht hnew =>
    exact ⟨fun w x => x, fun w x => x,
      fun u x => x, fun u x => mark_preserves _ t u x⟩
  | pullTombR t ht hnew =>
    exact ⟨fun w x => x, fun w x => x,
      fun u x => mark_preserves _ t u x, fun u x => x⟩

/-- 步迹保留：任意长度的对账步迹不丢任何内容。 -/
theorem steps_preserves {p p' : Pair} (h : Steps p p') :
    (∀ v, v ∈ p.a.versions → v ∈ p'.a.versions) ∧
      (∀ v, v ∈ p.b.versions → v ∈ p'.b.versions) ∧
        (∀ t, t ∈ p.a.tombs → t ∈ p'.a.tombs) ∧
          (∀ t, t ∈ p.b.tombs → t ∈ p'.b.tombs) := by
  induction h with
  | refl =>
    exact ⟨fun w x => x, fun w x => x, fun t x => x, fun t x => x⟩
  | tail s st ih =>
    obtain ⟨a1, b1, c1, d1⟩ := ih
    obtain ⟨a2, b2, c2, d2⟩ := step_preserves st
    exact ⟨fun w x => a2 w (a1 w x), fun w x => b2 w (b1 w x),
      fun t x => c2 t (c1 t x), fun t x => d2 t (d1 t x)⟩

/-- 注销标记永久保留（sync.md §3.3 裁决 #17）：任何步迹之后，
学到过的标记仍在。 -/
theorem tombstone_permanent {p p' : Pair} (h : Steps p p') {t : Tombstone}
    (ht : t ∈ p.a.tombs ∨ t ∈ p.b.tombs) :
    t ∈ p'.a.tombs ∨ t ∈ p'.b.tombs := by
  obtain ⟨_, _, c1, d1⟩ := steps_preserves h
  rcases ht with hl | hr
  · exact Or.inl (c1 t hl)
  · exact Or.inr (d1 t hr)

-- 保留前提的反面：修剪（sync.md §4.2） --------------------------------

/-- 修剪步（sync.md §4.2）：本地回收版本。「保留」前提（§2.2 前提 2）
禁止的正是对方接收前的这一步——`Step` 步集不含修剪，
即该前提的模型面。注销标记豁免修剪（裁决 #17），故
`versions` 可换、`tombs` 不动。 -/
inductive StepPrune : Pair → Pair → Prop where
  | ofStep {p p' : Pair} : Step p p' → StepPrune p p'
  | pruneA (p : Pair) (vs : List Version)
      (hsub : ∀ w ∈ vs, w ∈ p.a.versions) :
      StepPrune p { p with a := { versions := vs, tombs := p.a.tombs } }
  | pruneB (p : Pair) (vs : List Version)
      (hsub : ∀ w ∈ vs, w ∈ p.b.versions) :
      StepPrune p { p with b := { versions := vs, tombs := p.b.tombs } }

/-- 修剪步下的缺席保持：拉取只搬运既有版本，修剪只删——
两站都没有的版本，任何步迹都无法复原。 -/
theorem absence_preserved {p p' : Pair} (h : StepPrune p p') (v : Version)
    (ha : v ∉ p.a.versions) (hb : v ∉ p.b.versions) :
    v ∉ p'.a.versions ∧ v ∉ p'.b.versions := by
  cases h with
  | ofStep s =>
    cases s with
    | pullVersionL w hw hnew =>
      exact ⟨ha, fun hmem => by
        simp [LocalState.learn, List.mem_cons] at hmem
        rcases hmem with rfl | hmem
        · exact ha hw
        · exact hb hmem⟩
    | pullVersionR w hw hnew =>
      exact ⟨fun hmem => by
        simp [LocalState.learn, List.mem_cons] at hmem
        rcases hmem with rfl | hmem
        · exact hb hw
        · exact ha hmem, hb⟩
    | pullTombL t ht hnew => exact ⟨ha, hb⟩
    | pullTombR t ht hnew => exact ⟨ha, hb⟩
  | pruneA vs hsub =>
    exact ⟨fun hmem => ha (hsub v hmem), hb⟩
  | pruneB vs hsub =>
    exact ⟨ha, fun hmem => hb (hsub v hmem)⟩

/-- 「保留」前提的非空洞性（sync.md §2.2 前提 2、§4.2）：一旦允许
修剪步，版本可以在对方接收前消失——合流内容（并集）不被保持，
离线副本永远缺员。 -/
theorem prune_loses_version (v : Version) :
    ∃ p q, StepPrune p q ∧ v ∈ p.a.versions ∧
      v ∉ q.a.versions ∧ v ∉ q.b.versions := by
  refine ⟨⟨⟨[v], []⟩, ⟨[], []⟩⟩, ⟨⟨[], []⟩, ⟨[], []⟩⟩, ?_, ?_, ?_, ?_⟩
  · exact StepPrune.pruneA _ [] (fun w hw => by cases hw)
  · simp [List.mem_cons]
  · intro h; cases h
  · intro h; cases h

-- 分叉检测（sync.md §4.1、§4.4） ------------------------------------

/-- 分叉判据（sync.md §4.4）：同号不同内容——「同号不同哈希即分叉」。
不可变 kind 上这是血统异常（污染信号，§4.1）；可变 kind 上是
预期行为，合并语义归应用层。 -/
def IsFork (v w : Version) : Prop :=
  v.no = w.no ∧ v.content ≠ w.content

/-- 成员即有索引。 -/
theorem mem_iff_get? (c : Chain) (v : Version) :
    v ∈ c ↔ ∃ i, c.get? i = some v := by
  induction c with
  | nil =>
    constructor
    · intro h; cases h
    · intro h; obtain ⟨i, hi⟩ := h; simp [Chain.get?] at hi
  | cons x c' ih =>
    constructor
    · intro h
      simp only [List.mem_cons] at h
      rcases h with rfl | h
      · exact ⟨0, by simp [Chain.get?]⟩
      · obtain ⟨i, hi⟩ := ih.mp h
        exact ⟨i + 1, by simp [Chain.get?]; exact hi⟩
    · intro h
      obtain ⟨i, hi⟩ := h
      rcases i with _ | i
      · simp [Chain.get?] at hi
        cases hi
        simp [List.mem_cons]
      · simp [Chain.get?] at hi
        have hmem := ih.mpr ⟨i, hi⟩
        simp [List.mem_cons]
        exact Or.inr hmem

/-- 单调链严格递减（沿新→旧方向）：索引大者版本号小。 -/
theorem monotone_strict :
    ∀ (c : Chain), c.Monotone →
      ∀ i j v w, i < j → c.get? i = some v → c.get? j = some w → v.no > w.no := by
  intro c
  induction c with
  | nil =>
    intro _ i j v w _ hi _
    simp [Chain.get?] at hi
  | cons x c' ih =>
    intro h i j v w hij hi hj
    rcases i with _ | i
    · simp only [Chain.get?] at hi
      cases hi
      rcases j with _ | j
      · omega
      · simp only [Chain.get?] at hj
        rcases c' with _ | ⟨y, rest⟩
        · simp [Chain.get?] at hj
        · have h1 : x.no = y.no + 1 := h.1
          have h2 : Chain.Monotone (y :: rest) := h.2
          rcases j with _ | j
          · simp [Chain.get?] at hj
            cases hj
            rw [h1]
            exact Nat.lt_succ_self w.no
          · have hyw : y.no > w.no :=
              ih h2 0 (j + 1) y w (by omega) (by simp [Chain.get?]) hj
            rw [h1]
            exact Nat.lt_trans hyw (Nat.lt_succ_self y.no)
    · rcases j with _ | j
      · omega
      · simp only [Chain.get?] at hi hj
        rcases c' with _ | ⟨y, rest⟩
        · simp [Chain.get?] at hi
        · exact ih h.2 i j v w (by omega) hi hj

/-- 不可变 kind 分叉不可能（sync.md §4.1）：单调链上版本号两两相异——
同号即同版本。不同内容而同号（血统异常）在结构上不可能，
出现即污染信号（§7.3），不是合并候选。 -/
theorem monotone_no_fork (c : Chain) (h : c.Monotone) (v w : Version)
    (hv : v ∈ c) (hw : w ∈ c) (hf : IsFork v w) : False := by
  obtain ⟨hfno, hfne⟩ := hf
  obtain ⟨i, hi⟩ := (mem_iff_get? c v).mp hv
  obtain ⟨j, hj⟩ := (mem_iff_get? c w).mp hw
  rcases Nat.lt_trichotomy i j with hij | heq | hji
  · have := monotone_strict c h i j v w hij hi hj
    rw [hfno] at this
    exact absurd this (Nat.lt_irrefl w.no)
  · subst heq
    have : v = w := by
      have h1 := hi
      rw [hj] at h1
      cases h1
      rfl
    exact hfne (congrArg Version.content this)
  · have := monotone_strict c h j i w v hji hj hi
    rw [hfno] at this
    exact absurd this (Nat.lt_irrefl w.no)

end Neora.Sync
