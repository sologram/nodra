import Neora.Id

/-!
# Neora.Domain — 三层域与隔离

对应 station.md §3（三层域模型）、§4（域边界）。
三层域各归其位、互不越权——管辖权按 Concern 唯一归属。
「隔离不传递」（station.md §4.2、sync.md §7.3）：隔离一台
Station 不隔离另一台——被攻破的设备不污染整个 Cluster。
-/

namespace Neora.Domain

/-- 域（station.md §3）：Account 用户域 / Station 设备域 / Cluster 网络域。 -/
inductive Layer where
  | account
  | station
  | cluster
  deriving DecidableEq, Repr

/-- 管辖事项（station.md §3.1–§3.3 管辖清单）。 -/
inductive Concern where
  /-- Account 域：实体可见性、签发权限、签名密钥、会话。 -/
  | visibility
  | signing
  | session
  /-- Station 域：缓存、boot 记录、pin、本地句柄、ID 签发批次。 -/
  | cache
  | bootRecord
  | pin
  | handle
  | batch
  /-- Cluster 域：传播、去重、离线合流、发现。 -/
  | propagation
  | dedup
  | offlineMerge
  | discovery
  deriving DecidableEq, Repr

/-- 管辖归属（station.md §3「各归其位，互不越权」）：
每事项恰好一个家，无共享管辖。 -/
def jurisdiction : Concern → Layer
  | .visibility => .account
  | .signing => .account
  | .session => .account
  | .cache => .station
  | .bootRecord => .station
  | .pin => .station
  | .handle => .station
  | .batch => .station
  | .propagation => .cluster
  | .dedup => .cluster
  | .offlineMerge => .cluster
  | .discovery => .cluster

/-- 管辖唯一：同一家、不越权。 -/
theorem jurisdiction_unique (c : Concern) (d1 d2 : Layer)
    (h1 : jurisdiction c = d1) (h2 : jurisdiction c = d2) : d1 = d2 := by
  rw [← h1, ← h2]

/-- Account 不持有缓存（station.md §3.1 边界规则）——缓存归 Station。 -/
theorem cache_home : jurisdiction .cache = .station := rfl

/-- Station 不决定实体可见性（station.md §3.2 边界规则）——归 Account。 -/
theorem visibility_home : jurisdiction .visibility = .account := rfl

/-- Station 不决定传播范围（station.md §3.2 边界规则）——归 Cluster。 -/
theorem propagation_home : jurisdiction .propagation = .cluster := rfl

-- 隔离不传递（station.md §4.2） --------------------------------------

/-- Station 标识。 -/
abbrev StationId := Nat

/-- 信任世界：各 Station 的隔离状态（被驱逐 / 不收提示，sync.md §7.3）。 -/
structure World where
  quarantined : StationId → Prop

/-- 隔离步：隔离一台 Station；不影响其他 Station 的状态。 -/
inductive QStep : World → World → Prop where
  | quarantine (w : World) (s : StationId) :
      QStep w { w with quarantined := fun s' => s' = s ∨ w.quarantined s' }

/-- `quarantine_not_transitive`（station.md §4.2）：隔离一台不隔离另一台——
一台被攻破的设备不污染整个 Cluster。 -/
theorem quarantine_not_transitive (w : World) (s1 s2 : StationId)
    (hne : s1 ≠ s2) (hq : ¬ w.quarantined s2) :
    ¬ ({ w with quarantined := fun s' => s' = s1 ∨ w.quarantined s' }
        : World).quarantined s2 := by
  intro h
  rcases h with h | h
  · exact hne h.symm
  · exact hq h

/-- 隔离步保持其他 Station 的既有状态（双向）：未隔离的仍未隔离，
已隔离的仍被隔离。 -/
theorem quarantine_local (w : World) (s s' : StationId) (hne : s ≠ s') :
    ({ w with quarantined := fun s'' => s'' = s ∨ w.quarantined s'' }
      : World).quarantined s' ↔ w.quarantined s' := by
  constructor
  · intro h
    rcases h with h | h
    · exact absurd h (Ne.symm hne)
    · exact h
  · intro h
    exact Or.inr h

end Neora.Domain
