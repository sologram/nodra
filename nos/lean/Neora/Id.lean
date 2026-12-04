import Neora.Basic

/-!
# Neora.Id — 全局 ID / 本地句柄 / 生命周期

对应 id.md（Entity ID、分配与完整性绑定）的 L1 单实体状态机。
本模块的核心定理 `id_no_reuse`：注销后全局 ID 永不复用
（id.md §ID 生命周期；syscall.md §15「注销后全局 ID 永不复用——无回收探测」）。

签发构造式（PRF / Feistel）、批内不相关、派生单向等生成期性质挂
Neora.Crypto；句柄不出境（serialize 强制闭包）需要 serialize 模型，
归 M2（formalization.md §2.1）。
-/

namespace Neora

/-- 本地句柄：槽位 × 世代（id.md §本地句柄）。
不同范围中的同号句柄指向不同实体；句柄可回收再用，不受
「注销后永不复用」约束——那是全局 ID 专属规则。 -/
structure LocalHandle where
  slot : Nat
  generation : Nat
  deriving DecidableEq

/-- 对全局 ID 登记表的操作（生命周期动作）。 -/
inductive IdOp where
  /-- 签发：仅接受从未出现过的 ID（create 无 ID 参数——ID 只能领取，
  不可设置，syscall.md §15）。 -/
  | mint (id : GlobalId)
  /-- 注销：撤销签发。此后该 ID 永不复用。 -/
  | retire (id : GlobalId)

/-- 全局 ID 登记表。骨架用函数映射建模；真实实现是存储。
不变式：`retired` 是终态。 -/
structure Registry where
  lookup : GlobalId → Option IdStatus

/-- 空表：一切 ID 未签发。 -/
def Registry.empty : Registry :=
  ⟨fun _ => none⟩

/-- 签发。ID 已存在（含已注销）则拒绝——「ID 只能领取，不可指定」，
且已注销的 ID 不因任何操作复活。 -/
def Registry.mint (r : Registry) (id : GlobalId) : Registry :=
  match r.lookup id with
  | none => ⟨fun x => if x = id then some .allocated else r.lookup x⟩
  | some _ => r

/-- 注销。未签发的 ID 无从注销（无回收探测信号）。 -/
def Registry.retire (r : Registry) (id : GlobalId) : Registry :=
  match r.lookup id with
  | none => r
  | some _ => ⟨fun x => if x = id then some .retired else r.lookup x⟩

/-- 对登记表施加一个操作。 -/
def Registry.apply (r : Registry) : IdOp → Registry
  | .mint id => r.mint id
  | .retire id => r.retire id

/-- 顺序执行一串操作。 -/
def Registry.run (r : Registry) (ops : List IdOp) : Registry :=
  ops.foldl (·.apply ·) r

/-- 核心引理：已注销的 ID 在任何单步操作下保持已注销。
这就是 `id_no_reuse` 的状态机内核——mint 对已注销 ID 拒绝，
retire 只会再次落上 `retired`，不存在回到 `allocated` 或 `none` 的路径。 -/
theorem retired_stable (r : Registry) (op : IdOp) {id : GlobalId}
    (h : r.lookup id = some .retired) :
    (r.apply op).lookup id = some .retired := by
  cases op with
  | mint id' =>
    show (r.mint id').lookup id = _
    cases hc : r.lookup id' with
    | none =>
      simp only [Registry.mint, hc]
      by_cases he : id = id'
      · subst he
        rw [hc] at h
        cases h
      · simp [he, h]
    | some s =>
      simp only [Registry.mint, hc]
      exact h
  | retire id' =>
    show (r.retire id').lookup id = _
    cases hc : r.lookup id' with
    | none =>
      simp only [Registry.retire, hc]
      exact h
    | some s =>
      simp only [Registry.retire, hc]
      by_cases he : id = id'
      · simp [he]
      · simp [he, h]

/-- `id_no_reuse`：注销后全局 ID 永不复用。
对任意操作序列，一旦 ID 进入 `retired`，它就永远停留在 `retired`
（id.md §ID 生命周期；id.md §安全不变量「注销后全局 ID 永不复用——
无回收探测」）。 -/
theorem id_no_reuse (ops : List IdOp) (r : Registry) {id : GlobalId}
    (h : r.lookup id = some .retired) :
    (r.run ops).lookup id = some .retired := by
  induction ops generalizing r with
  | nil => simpa [Registry.run] using h
  | cons op ops ih =>
    show (Registry.run (r.apply op) ops).lookup id = some .retired
    exact ih (r.apply op) (retired_stable r op h)


-- 句柄不出境与晋升（id.md §本地句柄、§晋升） ------------------------

/-- 引用形态（id.md §本地句柄/§晋升）：共享内容中只允许出现全局 ID；
句柄在序列化 / 分发时一律解析替换。 -/
inductive Ref where
  | global (id : GlobalId)
  | handle (h : LocalHandle)

/-- 本地句柄表：句柄 → 全局 ID 绑定（晋升时建立，id.md §晋升）。 -/
structure HandleTable where
  bind : LocalHandle → Option GlobalId

/-- 序列化单条引用（id.md §本地句柄闭包规则）：句柄一律解析替换；
无绑定（未晋升）即拒绝出口。 -/
def serialize (t : HandleTable) : Ref → Option GlobalId
  | .global id => some id
  | .handle h => t.bind h

/-- 共享内容 = 引用列表（骨架）。 -/
abbrev Content := List Ref

/-- 序列化共享内容：全部解析成功才得全局 ID 列表。 -/
def serializeAll (t : HandleTable) : Content → Option (List GlobalId)
  | [] => some []
  | r :: c' =>
    match serialize t r, serializeAll t c' with
    | some id, some ids => some (id :: ids)
    | _, _ => none

/-- `handle_not_exported`（id.md §本地句柄闭包规则）：未绑定句柄
堵死出口——序列化产物只可能是全局 ID 列表或失败，句柄不出境。
「句柄出现在分发内容中是可静态检测的缺陷」的协议面形态。 -/
theorem unbound_handle_blocks_export (t : HandleTable) (c : Content)
    (h : LocalHandle) (hin : Ref.handle h ∈ c) (hnb : t.bind h = none) :
    serializeAll t c = none := by
  induction c with
  | nil => cases hin
  | cons r c' ih =>
    simp only [List.mem_cons] at hin
    rcases hin with rfl | hin
    · simp [serializeAll, serialize, hnb]
    · have ihc : serializeAll t c' = none := ih hin
      simp only [serializeAll]
      cases hs : serialize t r with
      | none => simp
      | some id =>
        simp [ihc]

/-- 实体（骨架）：本地句柄 + 引用集。 -/
structure Ent where
  self : LocalHandle
  refs : List Ref

/-- 晋升沿引用闭包传递（id.md §晋升）：被晋升实体所引用的实体须
同经晋升，或引用被改写 / 断开——待晋升集合对句柄引用封闭。 -/
def PromoteClosed (es : List Ent) : Prop :=
  ∀ e ∈ es, ∀ r ∈ e.refs, match r with
    | .global _ => True
    | .handle h => ∃ e' ∈ es, e'.self = h

/-- 晋升闭包集的序列化可解：每条引用要么是全局 ID，要么是已晋升
句柄的绑定——晋升后无未绑定句柄残留。 -/
theorem promotion_closure (es : List Ent) (t : HandleTable)
    (hclosed : PromoteClosed es)
    (hbound : ∀ e ∈ es, t.bind e.self ≠ none) :
    ∀ e ∈ es, ∀ r ∈ e.refs, serialize t r ≠ none := by
  intro e he r hr
  rcases r with id | h
  · simp [serialize]
  · have hin := hclosed e he _ hr
    obtain ⟨e', he', hself⟩ := hin
    have hnb := hbound e' he'
    simp [serialize]
    intro hnone
    rw [← hself] at hnone
    exact hnb hnone

/-- 可见性（id.md §晋升「未晋升，同步机器不可见」）：分发 API
仅作用于已具全局 ID 的实体。 -/
def visible (t : HandleTable) (e : Ent) : Prop :=
  t.bind e.self ≠ none

/-- 分发步（骨架）：只分发可见实体。 -/
inductive Dist : HandleTable → Ent → Prop where
  | distribute (t : HandleTable) (e : Ent) (h : visible t e) : Dist t e

/-- `unpromoted_invisible`：未晋升实体在结构上不可分发——
误分发不可能（id.md §晋升）。 -/
theorem unpromoted_invisible (t : HandleTable) (e : Ent)
    (hnb : t.bind e.self = none) : ¬ Dist t e := by
  intro h
  cases h with
  | distribute hv => exact hv hnb

end Neora
