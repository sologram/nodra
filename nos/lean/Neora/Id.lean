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

end Neora
