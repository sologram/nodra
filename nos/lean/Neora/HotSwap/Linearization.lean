import Neora.HotSwap.Protocol

/-!
# Neora.HotSwap.Linearization — 每条调用的线性化

对应 hotswap.md §3b（在途调用）、§3c（切换点与线性化）。

M3 的核心落法：「一次切换在每条调用上都可看成发生在某一点」
做成了**每条调用的线性化**，不是全局点——切换不是瞬时的全局事件，
每条调用各有自己的换手点（线性化点）；协议只承诺逐调用成立，
不承诺全历史共用一个点（`per_call_not_global`）。

定理：

* `switch_linearizable`——协议的逐调用换手点落在各调用区间内，
  且与调用返回同代（`PerCallLinearizable`）；
* `call_no_tear`——调用帧不拆分：帧的所有部件同点跨界
  （hotswap.md §3b「不跨代撕裂」的可验收改写）；
* `per_call_not_global`——合法换手中各调用的线性化点允许互不相同。
-/

namespace Neora.HotSwap.Linearization

/-- 执行代。 -/
abbrev Gen := Nat

/-- 代际判定：t < swapAt 属旧代 0，t ≥ swapAt 属新代 1。
在途调用过代后由新代投递（hotswap.md §3b：调用帧随闭包整体过代）。 -/
def genAt (swapAt t : Nat) : Gen :=
  if t < swapAt then 0 else 1

/-- 调用（hotswap.md §3b 在途调用）：发出 → 投递 → 返回。
`parts` 为调用帧的部件数——帧是协议层待办，整体跨界，不拆分。 -/
structure Call where
  id : Nat
  parts : Nat
  invoke : Nat
  ret : Nat

/-- 调用良构：发出不晚于返回。 -/
def Call.WF (c : Call) : Prop :=
  c.invoke ≤ c.ret

/-- 换手模型：一次切换在每条调用上看作发生在某一点——
`flip` 给出**逐调用**的线性化点。刻意不设全局点字段：协议只承诺
逐调用成立，见 `per_call_not_global`。 -/
structure Handover where
  /-- 切换时刻。 -/
  swapAt : Nat
  /-- 逐调用换手点。 -/
  flip : Call → Nat

/-- 换手点合法（hotswap.md §3c「换手时刻即线性化点」）：
点落在调用区间 [invoke, ret] 内，且与调用返回同侧于切换
（调用整体归属一代——同代才不算撕裂）。 -/
def LegalFlip (h : Handover) (c : Call) (p : Nat) : Prop :=
  c.invoke ≤ p ∧ p ≤ c.ret ∧ genAt h.swapAt p = genAt h.swapAt c.ret

/-- `switch_linearizable`（每条调用的线性化）：一次切换在每条调用上
都可看成发生在某一点。 -/
def PerCallLinearizable (h : Handover) (cs : List Call) : Prop :=
  ∀ c ∈ cs, LegalFlip h c (h.flip c)

/-- `call_no_tear`（hotswap.md §3b 不跨代撕裂）：调用帧不拆分——
帧的所有部件同点跨界，不出现半帧跨代。 -/
def CallNoTear (cross : Nat → Nat) (n : Nat) : Prop :=
  ∀ i j, i < n → j < n → cross i = cross j

/-- 协议的逐调用换手点（hotswap.md §3b/§3c）：

* 返回不晚于切换：点 = 返回（调用只见旧代；约定落在区间端点）；
* 发出不早于切换：点 = 发出（调用只见新代；同上端点约定）；
* 跨越切换：点 = 切换时刻（在途调用随闭包过代，换手即发生于此）。 -/
def protocolFlip (swapAt : Nat) (c : Call) : Nat :=
  if c.ret ≤ swapAt then c.ret
  else if swapAt ≤ c.invoke then c.invoke
  else swapAt

theorem protocolFlip_pre (swapAt : Nat) (c : Call) (h : c.ret ≤ swapAt) :
    protocolFlip swapAt c = c.ret := by
  simp [protocolFlip, h]

theorem protocolFlip_post (swapAt : Nat) (c : Call)
    (h : ¬ c.ret ≤ swapAt) (h2 : swapAt ≤ c.invoke) :
    protocolFlip swapAt c = c.invoke := by
  simp [protocolFlip, h, h2]

theorem protocolFlip_span (swapAt : Nat) (c : Call)
    (h : ¬ c.ret ≤ swapAt) (h2 : ¬ swapAt ≤ c.invoke) :
    protocolFlip swapAt c = swapAt := by
  simp [protocolFlip, h, h2]

/-- 协议换手点合法：落在调用区间内，与调用同代。 -/
theorem protocolFlip_legal (swapAt : Nat) (c : Call) (hwf : c.WF) :
    LegalFlip ⟨swapAt, protocolFlip swapAt⟩ c (protocolFlip swapAt c) := by
  unfold LegalFlip
  by_cases h1 : c.ret ≤ swapAt
  · rw [protocolFlip_pre swapAt c h1]
    exact ⟨hwf, by omega, rfl⟩
  · by_cases h2 : swapAt ≤ c.invoke
    · rw [protocolFlip_post swapAt c h1 h2]
      have hn1 : ¬ c.invoke < swapAt := by omega
      have hn2 : ¬ c.ret < swapAt := by omega
      refine ⟨by omega, hwf, ?_⟩
      show genAt swapAt c.invoke = genAt swapAt c.ret
      simp [genAt, hn1, hn2]
    · rw [protocolFlip_span swapAt c h1 h2]
      have hn : ¬ swapAt < swapAt := by omega
      have hn2 : ¬ c.ret < swapAt := by omega
      refine ⟨by omega, by omega, ?_⟩
      show genAt swapAt swapAt = genAt swapAt c.ret
      simp [genAt, hn, hn2]

/-- `switch_linearizable`：协议给出每条调用的线性化点——
逐调用成立，不取全局点。 -/
theorem switch_linearizable (swapAt : Nat) (cs : List Call)
    (hwf : ∀ c ∈ cs, c.WF) :
    PerCallLinearizable ⟨swapAt, protocolFlip swapAt⟩ cs := by
  intro c hc
  exact protocolFlip_legal swapAt c (hwf c hc)

/-- 协议的帧跨界：帧的所有部件同点跨界 = 该调用的换手点
（hotswap.md §3b「调用帧不拆分，token 表原样移交」）。 -/
def frameCross (h : Handover) (c : Call) : Nat → Nat :=
  fun _ => h.flip c

/-- `call_no_tear`：交接协议下帧不拆分——所有部件同点跨界。 -/
theorem call_no_tear (h : Handover) (c : Call) :
    CallNoTear (frameCross h c) c.parts := by
  intro i j _ _
  rfl

/-- 非空洞性：撕裂的跨界表确实不满足 `call_no_tear`
（半帧跨代被排除不是同义反复）。 -/
theorem torn_not_no_tear :
    ¬ CallNoTear (fun i => if i = 0 then 0 else 1) 2 := by
  intro h
  have h01 := h 0 1 (by omega) (by omega)
  simp at h01

/-- 逐调用不是全局点：存在合法换手使各调用的线性化点互不相同，
因而全历史共用的单一换手时刻不存在。 -/
theorem per_call_not_global :
    ∃ (swapAt : Nat) (cs : List Call),
      (∀ c ∈ cs, c.WF) ∧
      PerCallLinearizable ⟨swapAt, protocolFlip swapAt⟩ cs ∧
        ¬ ∃ t, ∀ c ∈ cs, protocolFlip swapAt c = t := by
  refine ⟨5, [⟨1, 4, 1, 3⟩, ⟨2, 4, 2, 8⟩, ⟨3, 4, 9, 12⟩], ?_, ?_, ?_⟩
  · intro c hc
    simp only [List.mem_cons] at hc
    rcases hc with rfl | rfl | rfl | hmem
    · show (1 : Nat) ≤ 3; omega
    · show (2 : Nat) ≤ 8; omega
    · show (9 : Nat) ≤ 12; omega
    · cases hmem
  · intro c hc
    simp only [List.mem_cons] at hc
    rcases hc with rfl | rfl | rfl | hmem
    · exact protocolFlip_legal 5 _ (by show (1 : Nat) ≤ 3; omega)
    · exact protocolFlip_legal 5 _ (by show (2 : Nat) ≤ 8; omega)
    · exact protocolFlip_legal 5 _ (by show (9 : Nat) ≤ 12; omega)
    · cases hmem
  · intro hex
    obtain ⟨t, ht⟩ := hex
    have hA := ht ⟨1, 4, 1, 3⟩ (by simp)
    have hC := ht ⟨3, 4, 9, 12⟩ (by simp)
    rw [protocolFlip_pre 5 ⟨1, 4, 1, 3⟩ (by decide)] at hA
    rw [protocolFlip_post 5 ⟨3, 4, 9, 12⟩ (by decide) (by decide)] at hC
    have h3 : (3 : Nat) = t := hA
    have h9 : (9 : Nat) = t := hC
    omega

end Neora.HotSwap.Linearization
