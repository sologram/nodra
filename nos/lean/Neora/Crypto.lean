/-!
# Neora.Crypto — 公理层

对应 nos/formalization.md §2.1「公理」：密码学假设是全部安全定理的挂点。
PRF 不可预测 / 派生单向、签名不可伪造、哈希抗碰撞三条均以公理给出；
计算不可行性无法在 Lean 内证明，只能假设（见 formalization.md §6）。

实现约定：密码学对象与操作一律用 `axiom`（无代码生成需求），
而非 `opaque`（后者要求类型可居留且可编译）。
-/

namespace Neora.Crypto

/-- 哈希输出。不透明。 -/
opaque Hash : Type

/-- 哈希函数。 -/
axiom hash : ByteArray → Hash

/-- 碰撞抗性，理想化为单射（formalization.md §2.2 `replay_impossible` 的挂点）。 -/
axiom hash_injective {m₁ m₂ : ByteArray} : hash m₁ = hash m₂ → m₁ = m₂

/-- 签名字节。 -/
opaque Signature : Type

/-- 验证公钥。 -/
opaque PublicKey : Type

/-- 签名私钥。 -/
opaque SecretKey : Type

/-- 私钥导出公钥。 -/
axiom toPublic : SecretKey → PublicKey

/-- 签名。 -/
axiom sign : SecretKey → ByteArray → Signature

/-- 验证。 -/
axiom verify : PublicKey → ByteArray → Signature → Bool

/-- 正确性：用自己的私钥签的名可被对应公钥验证。 -/
axiom verify_sign (sk : SecretKey) (m : ByteArray) :
    verify (toPublic sk) m (sign sk m) = true

/- 不可伪造性是计算假设，只能在预言机模型下表述（`sign` 是获得有效签名的
唯一途径）。本骨架先不建预言机模型，留待 M2 与 `unverified_not_exec`
一并定形。见 formalization.md §6。 -/

/-- ID 派生用种子（id.md §全局 ID 生成：种子派生）。 -/
opaque Seed : Type

/-- PRF：ID = prf seed counter（或 Feistel 加扰，二选一先留抽象）。 -/
axiom prf : Seed → Nat → ByteArray

/-- 批内不撞号：同一种子下不同计数器产出不同字节——「唯一性由构造保证，
生成采用双射或置换，不依赖运行时查重」（id.md §全局 ID 生成）。
派生单向（种子不可由 ID 反推）是计算假设，同不伪造性一并留待预言机模型。 -/
axiom prf_injective_in_counter (s : Seed) {n m : Nat} :
    prf s n = prf s m → n = m

/-- 不透明类型的可判定相等（骨架以公理给出——真实现为字节比较）。 -/
axiom hashBEq : Hash → Hash → Bool

axiom hashBEq_eq (a b : Hash) : hashBEq a b = true ↔ a = b

axiom keyBEq : PublicKey → PublicKey → Bool

axiom keyBEq_eq (a b : PublicKey) : keyBEq a b = true ↔ a = b

end Neora.Crypto
