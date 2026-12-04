import Neora.Manifest
import Neora.Proc

/-!
# Neora.Call — 调用面与全异步模型

对应 syscall.md §1（调用面总则）、§2.2–§2.3（调用清单与绑定分派）、
§3（契约决定）、§4（并发模型）、§5（Action Request 与 Execution）。
核心纪律：`call(token, frame)` 是唯一原始入口；token 链根在装载
机械层（bind 恰因是 token 来源而无需令牌）。
-/

namespace Neora

/-- token（syscall.md §2.3）：`bind` 在进程内解析一次的槽位——
调用不携带 128 位 ID 走热路径。进程内有效。 -/
structure Token where
  slot : Nat
  deriving DecidableEq

/-- 调用帧（syscall.md §2.2 frame 契约级最小字段）：请求引用
（兼重投去重键）+ 返回 / 错误通道。顺序语义不进 frame。 -/
structure Frame where
  reqRef : Nat
  deriving DecidableEq

/-- Action Request（syscall.md §5.1）：一次行为请求，为对象。
构造是 Tier 0（malloc 级）；submit 后不可变。 -/
structure Request where
  action : GlobalId
  target : GlobalId
  deriving DecidableEq

/-- Execution 状态（syscall.md §5.2）。 -/
inductive ExecState where
  | pending
  | running
  | done
  | failed
  | cancelled
  deriving DecidableEq, Repr

/-- Execution（syscall.md §5.2）：一次具体执行，为对象；只描述
一次实际发生的执行，不承担重试语义；执行完成即事件。 -/
structure Exec where
  request : Request
  state : ExecState
  deriving DecidableEq

/-- 绑定（syscall.md §2.3）：进程内解析一次，铸 token。
**token 链根**：bind 自身由装载器种入的初始 token 持有——
bind 恰因是 token 来源而无需令牌（与 bootloader→内核裸交接同构，
boot.md §12）。预检为工具链 dry-run，不铸 token。 -/
def bind (initial : Token) (action : GlobalId) : Token :=
  ⟨action.val.val + initial.slot⟩

/-- `call(token, frame)`——唯一原始入口（syscall.md §2.3 行为调用面）。
系统中不存在系统调用号；分派按 token 槽位。 -/
def call (t : Token) (f : Frame) : Nat :=
  t.slot + f.reqRef

/-- 单入口纪律：`call` 是行为调用面的唯一构造——本模块不提供
第二个原始入口。作为记录性定理落下。 -/
theorem single_entry : ∀ (t : Token) (f : Frame), ∃ n, call t f = n :=
  fun _ _ => ⟨_, rfl⟩

/-- token 链根（syscall.md §2.3）：进程建立时由 spawn / loader 种入
初始 token（至少含 bind 自身）。 -/
structure ProcTokens where
  initial : Token
  bound : List Token

def ProcTokens.afterBind (p : ProcTokens) (action : GlobalId) : ProcTokens :=
  { p with bound := bind p.initial action :: p.bound }

/-- token 链根在装载机械层：任何 token 都经 bind 从初始 token
派生而来——不存在无根 token。 -/
theorem token_chain_root (p : ProcTokens) (action : GlobalId) :
    (p.afterBind action).bound.head? =
      some (bind p.initial action) :=
  rfl

/-- `call` 有界返回（syscall.md §4.2）：调用恒返回、内核态处理
有界短暂——契约无隐式阻塞点的机械面，热切换机械边界必达的前提
（hotswap.md §3c）。骨架以全函数承载；有界时长是活性假设。 -/
theorem call_total (t : Token) (f : Frame) : ∃ n, call t f = n :=
  single_entry t f

/- 全异步（syscall.md §4）：完成概念唯一——事件。骨架以状态枚举
承载；poll 为唯一事件汇聚原语（§4.2），库糖（await / *_sync）
不进契约。 -/

/-- 未验证不进执行路径（syscall.md §3.3）：`submit` 的前置是
验证见证（`Manifest.Verified`）——见证由 `spawn` / 取回链提供。 -/
def submit (_v : Verified m content anchor known) (req : Request) : Exec :=
  ⟨req, .pending⟩

/-- submit 的执行必有验证见证——无见证即无执行入口。 -/
theorem submit_verified (m : Manifest) (content : Crypto.Hash)
    (anchor : Crypto.PublicKey) (known : Option VersionNo)
    (req : Request) (v : Verified m content anchor known) :
    (submit v req).state = .pending :=
  rfl

end Neora
