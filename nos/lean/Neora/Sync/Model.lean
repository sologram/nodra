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

end Neora.Sync
