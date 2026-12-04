import Neora.Crypto

/-!
# Neora.Boot — boot 记录、pin 纪律、信任链

对应 boot.md §1（位置与不变量）、§4（boot 记录）、§5（缓存槽位与
pin 纪律）、§6/§10（信任锚的自举与信任传递）。物理信任根
（固件如何验证第一块 Live USB）是模型边界——公理化（boot.md §6
残余待定）。
-/

namespace Neora.Boot

/-- 缓存槽位。 -/
abbrev Slot := Nat

/-- boot 记录（boot.md §4 最小落盘约定）：裸字节、无身份、不进对象模型、
一次性（记录整体重写，非代内字段替换）。`recSum` 是自校验和、
**非签名**——记录真实性依赖物理写入历史假设（唯一执笔者 + 写入时机），
不依赖密码学（boot.md §6 记录真实性边界）。 -/
structure BootRecord where
  /-- 受信锚（创建者签名密钥，syscall.md §10.6）——寄居于记录的
  anchor 字段，是「出生之前」的居民（boot.md §1/§6）。 -/
  anchor : Crypto.PublicKey
  /-- 自校验和。 -/
  recSum : Nat
  /-- 引用的缓存槽位——pin 保护集的来源（boot.md §5）。 -/
  slots : List Slot

/-- 记录引用即 pin（boot.md §5：被记录引用的缓存槽位不回收；
解除 pin 随记录槽覆写）。 -/
def BootRecord.pinned (r : BootRecord) (s : Slot) : Prop :=
  s ∈ r.slots

/-- 缓存（boot.md §5）：槽位集 + pin 集。 -/
structure Cache where
  slots : List Slot
  pinned : List Slot

/-- 回收一个未 pin 的槽位（boot.md §5 pin 纪律的模型面：
`hnp` 就是纪律本身）。 -/
def Cache.recycle (c : Cache) (s : Slot) : Cache :=
  { c with slots := c.slots.filter (· ≠ s) }

/-- pin / 解 pin（解除随记录槽覆写，boot.md §5）。 -/
def Cache.pin (c : Cache) (s : Slot) : Cache :=
  { c with pinned := s :: c.pinned }

def Cache.unpin (c : Cache) (s : Slot) : Cache :=
  { c with pinned := c.pinned.filter (· ≠ s) }

/-- 缓存操作：回收仅对未 pin 槽位开放（纪律的强制点）。 -/
inductive CacheOp : Cache → Cache → Prop where
  | recycle (c : Cache) (s : Slot) (hnp : s ∉ c.pinned) :
      CacheOp c (c.recycle s)
  | pin (c : Cache) (s : Slot) :
      CacheOp c (c.pin s)
  | unpin (c : Cache) (s : Slot) :
      CacheOp c (c.unpin s)

/-- pin 纪律（boot.md §5）：被记录引用的槽位不进回收集——
回收步的前置（`CacheOp.recycle` 的 `hnp`）直接排除 pin 槽。 -/
theorem recycle_sound (c : Cache) (s : Slot) :
    s ∉ (c.recycle s).slots := by
  simp [Cache.recycle]

/-- 回收不触碰 pin 集（解 pin 是唯一出口——随记录槽覆写）。 -/
theorem recycle_preserves_pinned (c : Cache) (s u : Slot)
    (hu : u ∈ c.pinned) :
    u ∈ (c.recycle s).pinned := by
  simpa [Cache.recycle] using hu

-- 信任链（boot.md §6/§10） ------------------------------------------

/-- 信任链层（boot.md §6 默认路径：Live USB 传递）。 -/
inductive Layer where
  | physicalRoot
  | liveUSB
  | liveKernel
  | record
  | targetKernel
  deriving DecidableEq, Repr

/-- 物理信任根（boot.md §6 残余待定）：固件如何验证第一块 Live USB——
信任链的最上游，是模型边界而非缺陷。此公理就是该边界。 -/
axiom physicalRoot_grounded : True

/-- 信任传递（boot.md §6/§10）：每层锚的传递都发生在「已验证系统
向预出生介质写入」的时刻；锚的引入不依赖被锚定的系统自证。 -/
inductive Trusts : Layer → Layer → Prop where
  | firmware_live : Trusts .physicalRoot .liveUSB
  | live_installer : Trusts .liveUSB .liveKernel
  | installer_record : Trusts .liveKernel .record
  | record_target : Trusts .record .targetKernel
  | trans {a b c : Layer} : Trusts a b → Trusts b c → Trusts a c

/-- 信任链贯通：物理根 → 目标内核（boot.md §6 默认路径的全链）。 -/
theorem trust_transfers : Trusts .physicalRoot .targetKernel :=
  .trans .firmware_live
    (.trans .live_installer (.trans .installer_record .record_target))

/- 锚的引入在对象模型之外（boot.md §6）：记录是「出生之前」的居民，
交接点后运行期不回看 boot 记录作寻址或身份依据（boot.md §2）。
骨架以分层构造承载该纪律——`Layer` 不含对象模型态。 -/

end Neora.Boot
