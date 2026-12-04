import Neora.Proc

/-!
# Neora.HotSwap.Basic — 指针判据、闭包过桥、三笔债

对应 hotswap.md §3a（交接块与影子进程）与 §4（三笔债）。
核心定理 `pointer_sound`：满足指针判据的交接块过桥后无悬空指针。
-/

namespace Neora.HotSwap

/-- 指针（hotswap.md §3a 指针判据）：token 引用或活指针（裸地址）。
跨实体引用只允许 token 形态（proc.md §4.3 降级纪律——跨实体数据
指针须降为符号引用或 token）。 -/
inductive Ptr where
  | token (t : Nat)
  | raw (a : Nat)
  deriving DecidableEq

/-- 单指针合格：token 恒合格；活指针仅当指向悬停执行的未变字节
（唯一豁免——不会悬空）。指向将死字节的活指针违规，无豁免。 -/
def ptrOk (unchanged : Proc.Unchanged) : Ptr → Prop
  | .token _ => True
  | .raw a => a ∈ unchanged

/-- 交接块中的指针全集：
core 条目只携带 token 表引用（raw 指针不得入闭包）；
悬停执行条目的自指以 raw 形态落于其未变字节区。 -/
def ptrsOfItem : Proc.ClosureItem → List Ptr
  | .core s => s.tokens.tokens.map Ptr.token
  | .suspended _ unchanged => unchanged.map Ptr.raw

/-- 悬停执行的未变字节 = 过桥后唯一存活区（旧字节随执行同生共死）。 -/
def survivorsOfItem : Proc.ClosureItem → Proc.Unchanged
  | .core _ => []
  | .suspended _ unchanged => unchanged

def ptrsOf (hb : Proc.HandoffBlock) : List Ptr :=
  hb.items.flatMap ptrsOfItem

def survivorsOf (hb : Proc.HandoffBlock) : Proc.Unchanged :=
  hb.items.flatMap survivorsOfItem

/-- 交接时刻的指针判据（hotswap.md §3a）：闭包内出现非 token 的
活指针即违规。唯一豁免：悬停执行内部指向自己未变字节的指针。 -/
def ptrJudgement (unchanged : Proc.Unchanged) : List Ptr → Prop
  | [] => True
  | p :: rest => ptrOk unchanged p ∧ ptrJudgement unchanged rest

/-- 切换后悬空判定：token 永不悬空；raw 指针指向已死字节即悬空。 -/
def dangling (surviving : Proc.Unchanged) : Ptr → Prop
  | .token _ => False
  | .raw a => a ∉ surviving

/-- 判据蕴含逐指针合格。 -/
theorem ptrJudgement_ok {unchanged : Proc.Unchanged} {ps : List Ptr}
    (h : ptrJudgement unchanged ps) : ∀ p ∈ ps, ptrOk unchanged p := by
  induction ps with
  | nil => intro p hp; cases hp
  | cons q rest ih =>
    intro p hp
    simp only [List.mem_cons] at hp
    rcases hp with rfl | hmem
    · exact h.1
    · exact ih h.2 p hmem

/-- `pointer_sound`：满足指针判据的交接块过桥后无悬空指针
（hotswap.md §3a）。旧字节随执行同生共死；未变字节是唯一存活区，
指针判据保证 raw 指针全部落在此区。 -/
theorem pointer_sound :
    ∀ (ps : List Ptr) (unchanged : Proc.Unchanged),
      ptrJudgement unchanged ps →
        ∀ p ∈ ps, ¬ dangling unchanged p := by
  intro ps
  induction ps with
  | nil =>
    intro _ _ p hp
    cases hp
  | cons q rest ih =>
    intro unchanged hjudg p hp
    have hok := ptrJudgement_ok hjudg p hp
    cases p with
    | token t =>
      intro hd
      exact hd
    | raw a =>
      intro hd
      exact hd hok

/-- 交接块级推论。 -/
theorem block_no_dangling (hb : Proc.HandoffBlock)
    (h : ptrJudgement (survivorsOf hb) (ptrsOf hb)) :
    ∀ p ∈ ptrsOf hb, ¬ dangling (survivorsOf hb) p :=
  pointer_sound (ptrsOf hb) (survivorsOf hb) h

/-- 三笔债（hotswap.md §4）：公民义务——你欠这三笔债，不只为了自己
被换的那天，也为了地板被换的那天。强制点：影子进程不合格
（含膨胀、违规指针）不切换，保持原状。骨架阶段：

* 状态可交接 / 引用走 token——以指针判据承载（不获 ready 不切换）；
* 版本可诊断——依赖 Action ID 需求集与失效诊断，归 M3/M4。 -/
structure ThreeDebts (hb : Proc.HandoffBlock) : Prop where
  /-- 状态可交接：交接块满足指针判据。 -/
  state_handoff : ptrJudgement (survivorsOf hb) (ptrsOf hb)
  /-- 引用走 token：闭包内引用逐项合格——活指针只允许悬停自指豁免。 -/
  refs_via_token : ∀ p ∈ ptrsOf hb, ptrOk (survivorsOf hb) p
  /-- 版本可诊断：调用方可诊断失效、自己能诊断依赖换代。骨架留待。 -/
  version_diagnosable : True

/-- 前两笔债由指针判据一体给出。 -/
theorem threeDebts_of_judgement (hb : Proc.HandoffBlock)
    (h : ptrJudgement (survivorsOf hb) (ptrsOf hb)) :
    ThreeDebts hb :=
  ⟨h, ptrJudgement_ok h, trivial⟩

end Neora.HotSwap
