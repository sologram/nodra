import Neora.Basic

/-!
# Neora.Proc — 进程 / 影子进程 / 闭包载荷

对应 proc.md（进程模型）与 hotswap.md §3a（交接块与影子进程）的 L0/L1 载荷。
影子进程 = 活进程减去执行的死镜像；执行不进闭包、待办进闭包。
指针判据与热切换协议归 Neora.HotSwap。
-/

namespace Neora.Proc

/-- 调度上下文（影子进程携带：调度队列位置、优先级）。 -/
structure SchedCtx where
  queuePos : Nat
  deriving DecidableEq

/-- 在途调用记录：协议层待办，跨代活（proc.md §5）；
执行体内部栈帧随旧字节死，不在此列。 -/
structure InflightCall where
  callId : Nat
  deriving DecidableEq

/-- token 表：含死 token，原样移交，裁决权留新代（hotswap.md §3a）。 -/
structure TokenTable where
  tokens : List Nat

/-- 资源区：FD 表、映射描述符、配额（proc.md §5.2）。 -/
structure ResourceArea where
  fds : List Nat

/-- 影子进程 = 活进程减去执行的死镜像（hotswap.md §3a）。
身份、进程树位置、资源、关系、绑定、协议状态在；执行不在。 -/
structure ShadowProcess where
  identity : GlobalId
  parent : Option GlobalId
  tokens : TokenTable
  resources : ResourceArea
  schedCtx : SchedCtx
  inflight : List InflightCall

/-- 执行：指令指针、栈帧、寄存器——不进闭包，随旧字节同生共死。 -/
structure Execution where
  ip : Nat
  stackFrames : List Nat

/-- 活进程 = 影子进程 + 执行。 -/
structure LiveProcess where
  shadow : ShadowProcess
  exec : Execution

/-- 切换 = 执行换人，影子进程不换（hotswap.md §3a）。 -/
def shadowOf (p : LiveProcess) : ShadowProcess :=
  p.shadow

/-- 悬停执行随行的未变字节地址集——指针判据的唯一豁免区。 -/
abbrev Unchanged := List Nat

/-- 闭包条目（两级闭包判据，hotswap.md §3a）：

* 一级——影子进程：一切切换必走；不可重建状态才进，出现可重建状态
  （页缓存、路由表缓存）即膨胀，过代后懒重建。
* 二级——悬停执行：仅地板切换随行；字节不变者的执行现场悬起过桥、
  在原字节上恢复。它是货物的一部分，不是闭包膨胀。 -/
inductive ClosureItem where
  | core (s : ShadowProcess)
  | suspended (e : Execution) (unchanged : Unchanged)

/-- 交接块（proc.md §5）：闭包的内存镜像，裸字节、一次性、交接即废弃。
与 boot 记录同构：无身份、不进对象模型、不升格为 Entity。 -/
structure HandoffBlock where
  items : List ClosureItem

end Neora.Proc
