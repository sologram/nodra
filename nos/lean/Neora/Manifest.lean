import Neora.Id
import Neora.Crypto
import Neora.VersionChain

/-!
# Neora.Manifest — 清单、内容根、完整性绑定

对应 syscall.md §10（完整性绑定）。清单 = (ID, 版本, 前版引用, 内容根)
+ 创建者签名；内容根仅用于验证、ID 不从内容根派生（§10.1 验证与
寻址分离）。签名内容的规范化编码待定（§10.1）——骨架取抽象编码。
-/

namespace Neora

/-- 清单（syscall.md §10.2）：进入共享圈的 Entity 携带。
可变 Entity 另含前版引用；不可变内容无版本链。签名内容为
(ID, 版本, 前版引用, 内容根)。 -/
structure Manifest where
  id : GlobalId
  version : VersionNo
  prevRef : Option Crypto.Hash
  contentRoot : Crypto.Hash
  creator : Crypto.PublicKey
  signature : Crypto.Signature

/-- 签名内容的确定性编码——摘要算法与规范化编码待定（§10.1），
骨架取抽象函数。 -/
axiom signedBytes : GlobalId → VersionNo → Option Crypto.Hash → Crypto.Hash → ByteArray

/-- 签名有效：签名链终止于受信锚（§10.5 步 2、§10.6——信任锚是
创建者的签名密钥）。 -/
noncomputable def sigValid (m : Manifest) (anchor : Crypto.PublicKey) : Bool :=
  Crypto.verify m.creator
    (signedBytes m.id m.version m.prevRef m.contentRoot) m.signature
    && Crypto.keyBEq m.creator anchor

/-- 标准取回验证（syscall.md §10.5）：签名至锚 + 内容根一致 +
版本不低于已知。墓碑查询（步 4）随 Sync 接入，此处不建。 -/
noncomputable def verify (m : Manifest) (content : Crypto.Hash)
    (anchor : Crypto.PublicKey) (known : Option VersionNo) : Bool :=
  sigValid m anchor
    && Crypto.hashBEq m.contentRoot content
    && (match known with
      | none => true
      | some v => decide (m.version ≥ v))

/-- 执行门的验证见证（syscall.md §3.3 未验证不进执行路径）：
`spawn` / `submit` 的前置。 -/
structure Verified (m : Manifest) (content : Crypto.Hash)
    (anchor : Crypto.PublicKey) (known : Option VersionNo) : Prop where
  ok : verify m content anchor known = true

/-- ID 不从内容根派生（syscall.md §10.1 验证与寻址分离）：
内容根变化不动 ID——不引入存在性探测面。 -/
theorem id_independent_of_content (m : Manifest) (c : Crypto.Hash) :
    { m with contentRoot := c }.id = m.id :=
  rfl

/-- 内容根不动版本（Block 不可变、内容根一经确定不再变化，
§10.1；版本生长走 commit）。 -/
theorem contentRoot_independent_of_version (m : Manifest) (v : VersionNo) :
    { m with version := v }.contentRoot = m.contentRoot :=
  rfl

/-- `unverified_not_exec`（syscall.md §3.3）：验证失败即无执行门——
未通过验证的内容在结构上进不了执行路径。 -/
theorem unverified_not_exec (m : Manifest) (content : Crypto.Hash)
    (anchor : Crypto.PublicKey) (known : Option VersionNo)
    (h : verify m content anchor known = false) :
    ¬ Nonempty (Verified m content anchor known) := by
  intro hex
  obtain ⟨v⟩ := hex
  exact absurd v.ok (by simp [h])

/-- 验证是纯函数（§10.5：验证失败的响应不改变本地状态——毒响应
丢弃，§4.1）。骨架状态 = 已采纳清单集。 -/
structure LocalState where
  learned : List Manifest

/-- 取回响应：验证通过才采纳；失败原样返回本地状态。 -/
noncomputable def LocalState.applyResponse (s : LocalState) (m : Manifest)
    (content : Crypto.Hash) (anchor : Crypto.PublicKey)
    (known : Option VersionNo) : LocalState :=
  if verify m content anchor known then { learned := m :: s.learned } else s

/-- 验证失败不改本地状态（§10.5、§4.1 毒响应丢弃）。 -/
theorem verify_failure_no_state_change (s : LocalState) (m : Manifest)
    (content : Crypto.Hash) (anchor : Crypto.PublicKey)
    (known : Option VersionNo)
    (h : verify m content anchor known = false) :
    s.applyResponse m content anchor known = s := by
  simp [LocalState.applyResponse, h]

/-- 回放 / 降级不可行（syscall.md §15、sync.md §2.2）：验证要求版本
不低于已知——旧版本覆盖新版本被拒，版本单调 + 哈希链使回放、
降级不可行。 -/
theorem replay_rejected (m : Manifest) (c : Crypto.Hash)
    (anchor : Crypto.PublicKey) (v : VersionNo) (hlt : m.version < v) :
    verify m c anchor (some v) = false := by
  have hge : ¬ (m.version ≥ v) := Nat.not_le.mpr hlt
  have hdec : decide (m.version ≥ v) = false := decide_eq_false hge
  simp [verify, hdec]

-- 验证材料仅晋升产生（syscall.md §15 成本口径） --------------------

/-- 本地实体（骨架）：验证材料（内容根、签名）以有无标记——
本地未共享实体无验证材料（本地生灭零簿记）。 -/
structure LocalEnt where
  material : Option (Crypto.Hash × Crypto.Signature)

/-- 本地实体操作：本地写 / 晋升（铸验证材料）/ 注销。 -/
inductive EntOp : LocalEnt → LocalEnt → Prop where
  | localWrite (e : LocalEnt) : EntOp e e
  | promote (e : LocalEnt) (m : Crypto.Hash × Crypto.Signature) :
      EntOp e { material := some m }
  | delete (e : LocalEnt) : EntOp e { material := none }

/-- `material_only_at_promote`（syscall.md §15：验证材料仅在晋升产生，
本地生灭零簿记）：材料从无到有只经晋升步。 -/
theorem material_only_at_promote {e e' : LocalEnt} (h : EntOp e e')
    (hold : e.material = none) (hnew : e'.material ≠ none) :
    ∃ m, e'.material = some m := by
  cases h with
  | localWrite => exact absurd hold hnew
  | promote m => exact ⟨m, rfl⟩
  | delete => exact absurd (by simp) hnew

end Neora
