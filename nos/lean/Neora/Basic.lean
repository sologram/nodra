/-!
# Neora.Basic — 基础类型

对应 id.md「身份字节」与 syscall.md §10（完整性绑定）的载荷层（L0）。
不透明纪律：上层不依赖 `GlobalId.val` 的数值大小或位模式推断语义
（id.md §全局 ID 布局：无类型位、无版本位、无节点前缀、无序语义）。
-/

namespace Neora

/-- 全局 Entity ID：128 bit 不透明身份（id.md §全局 ID 布局）。
`val` 仅供构造与相等判定；禁止任何依赖其位模式或数值序的引理。 -/
structure GlobalId where
  val : Fin (2 ^ 128)
  deriving DecidableEq

/-- ID 生命周期状态（id.md §ID 生命周期）。
`allocated` = 已签发可用；`retired` = 已注销，永不复用。 -/
inductive IdStatus where
  | allocated
  | retired
  deriving DecidableEq

/-- 实体 kind 的可变性契约（sync.md §4.1：可变性是 kind 定义的属性）。 -/
inductive Kind where
  | immutable
  | mutable
  deriving DecidableEq

/-- 版本号：沿版本链单调递增（syscall.md §10.3）。 -/
abbrev VersionNo := Nat

end Neora
