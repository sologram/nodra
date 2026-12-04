import Neora.HotSwap.Protocol

/-!
# Neora.HotSwap.Tiers — 12 档用户感知偏序

对应 hotswap-tiers.md §3（档位总表）、§4（偏序关系与排序假设）。
档位是验收口径，不是产品等级；本文落的是 §4 的**默认排序假设**
下的偏序——A 组全序（3/4 菱形按默认解析）、B 组正交、C 组换轴、
11 档合取顶。价值判断相反时 3/4 可对调（`LeAlt`）。
-/

namespace Neora.HotSwap.Tiers

/-- 档位：0–11（hotswap-tiers.md §3.1）。取 Nat 承载，合法性见
`Valid`；命名预设是四维空间的管理口径，不引入结构。 -/
abbrev Tier := Nat

/-- 档位合法：0 ≤ t ≤ 11。 -/
def Valid (t : Tier) : Prop := t ≤ 11

/-- 分组（hotswap-tiers.md §3.1）：A 中断量阶梯、B 正交增强、
C 执行交接轴、D 合取档。 -/
inductive Group where
  | a | b | c | d
  deriving DecidableEq, Repr

def group (t : Tier) : Group :=
  if t ≤ 5 then .a
  else if t ≤ 7 then .b
  else if t ≤ 10 then .c
  else .d

/-- 默认排序假设下的偏序（hotswap-tiers.md §4）：

* A∪B 区（0–7）按数值序——含默认解析「4 > 3」（在途失败比排队
  更不可接受）；6 ⊥ 7（正交，互不蕴含）；
* C 区（8–10）：8 ≤ 10、9 ≤ 10（同轴延伸）；8 ⊥ 9（换轴 / 一致性轴）；
* 11 为合取档，位于顶（各轴最优项的同时满足）；
* 跨区（A/B 与 C）不比（换轴）。 -/
def Le (a b : Tier) : Prop :=
  a = b ∨ b = 11 ∨
    (a ≤ 7 ∧ b ≤ 7 ∧ a < b ∧ ¬ (a = 6 ∧ b = 7) ∧ ¬ (a = 7 ∧ b = 6)) ∨
      ((a = 8 ∨ a = 9) ∧ b = 10)

/-- 备选排序（业务价值判断相反）：3/4 菱形对调——4 ≤ 3 成立、
3 ≤ 4 不成立；其余同 `Le`。 -/
def LeAlt (a b : Tier) : Prop :=
  a = b ∨ b = 11 ∨
    ((a ≤ 7 ∧ b ≤ 7 ∧ a < b ∧ ¬ (a = 3 ∧ b = 4) ∧
      ¬ (a = 6 ∧ b = 7) ∧ ¬ (a = 7 ∧ b = 6)) ∨
      (a = 4 ∧ b = 3)) ∨
        ((a = 8 ∨ a = 9) ∧ b = 10)

theorem le_refl (t : Tier) : Le t t :=
  Or.inl rfl

theorem eleven_top (t : Tier) : Le t 11 :=
  Or.inr (Or.inl rfl)

/-- 6 与 7 正交（hotswap-tiers.md §4：互不蕴含；长连接单体可到 6
而无 7，短请求组件化可到 7 而无 6）。 -/
theorem six_seven_orthogonal : ¬ Le 6 7 ∧ ¬ Le 7 6 := by
  constructor <;> intro h <;> simp [Le] at h

/-- 默认解析下 4 > 3（菱形的默认方向：在途失败比排队更不可接受）。 -/
theorem three_below_four : Le 3 4 := by
  simp [Le]

theorem not_four_below_three : ¬ Le 4 3 := by
  simp [Le]

/-- 备选解析：对调成立（业务「排队比在途失败更不可接受」时
3/4 菱形反向）。 -/
theorem alt_four_below_three : LeAlt 4 3 := by
  simp [LeAlt]

theorem alt_not_three_below_four : ¬ LeAlt 3 4 := by
  simp [LeAlt]

/-- 8 与 9 换轴（§4：8 胜在内核层作用域与小补丁零重启；9 是
一致性轴——不跨代撕裂），互不比。 -/
theorem eight_nine_incomparable : ¬ Le 8 9 ∧ ¬ Le 9 8 := by
  constructor <;> intro h <;> simp [Le] at h

/-- 10 是执行交接轴的通用化形态（§4 同轴延伸）：8 ≤ 10、9 ≤ 10。 -/
theorem ten_extends : Le 8 10 ∧ Le 9 10 := by
  constructor <;> simp [Le]

/-- A/B 区的阶梯含默认全序：0 ≤ 1 ≤ … ≤ 5。 -/
theorem a_chain : Le 0 1 ∧ Le 1 2 ∧ Le 2 3 ∧ Le 3 5 ∧ Le 4 5 := by
  refine ⟨?_, ?_, ?_, ?_, ?_⟩ <;> simp [Le]

/-- `Le` 在默认解析下是预序（自反、传递）。 -/
theorem le_trans {a b c : Tier} (hab : Le a b) (hbc : Le b c) : Le a c := by
  simp only [Le] at hab hbc ⊢
  rcases hab with hab | hab | hab | hab
  · subst hab
    exact hbc
  · subst hab
    rcases hbc with hbc | hbc | hbc | hbc
    · subst hbc
      exact Or.inr (Or.inl rfl)
    · exact Or.inr (Or.inl hbc)
    · obtain ⟨h11, _⟩ := hbc
      exact absurd h11 (by decide)
    · obtain ⟨h11, _⟩ := hbc
      exact absurd h11 (by simp)
  · obtain ⟨ha, hb, hlt, h67, h76⟩ := hab
    rcases hbc with hbc | hbc | hbc | hbc
    · subst hbc
      exact Or.inr (Or.inr (Or.inl ⟨ha, hb, hlt, h67, h76⟩))
    · exact Or.inr (Or.inl hbc)
    · obtain ⟨hb2, hc, hlt2, _, _⟩ := hbc
      refine Or.inr (Or.inr (Or.inl ⟨ha, hc, Nat.lt_trans hlt hlt2, ?_, ?_⟩))
      · intro hex
        obtain ⟨ha6, hc7⟩ := hex
        rw [ha6] at hlt
        rw [hc7] at hlt2
        exact absurd (Nat.lt_of_le_of_lt (Nat.succ_le_of_lt hlt) hlt2)
          (Nat.lt_irrefl 7)
      · intro hex
        obtain ⟨ha7, hc6⟩ := hex
        rw [ha7] at hlt
        rw [hc6] at hlt2
        exact absurd (Nat.lt_trans hlt hlt2) (by decide)
    · obtain ⟨hb89, _⟩ := hbc
      rcases hb89 with h | h <;> simp [h] at hb
  · obtain ⟨han, hb⟩ := hab
    subst hb
    rcases hbc with hbc | hbc | hbc | hbc
    · subst hbc
      exact Or.inr (Or.inr (Or.inr ⟨han, rfl⟩))
    · exact Or.inr (Or.inl hbc)
    · obtain ⟨hb10, _⟩ := hbc
      exact absurd hb10 (by decide)
    · obtain ⟨hb89, _⟩ := hbc
      exact absurd hb89 (by simp)

end Neora.HotSwap.Tiers
