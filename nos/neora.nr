/// Neora OS Core Model
///
/// Global Entity-Centric Operating System
/// Based on Neora OS Architecture Specification v0.3
///
/// NOTE:
/// This is a conceptual Nodra source draft.
/// Exact Nodra declaration syntax remains subject to
/// the language specification.

namespace Neora.Core;

// ============================================================
// 1. Entity
// ============================================================

/// The fundamental logical unit in Neora.
///
/// Everything is represented as an Entity at the API
/// contract level, including data, metadata, resources,
/// and runtime instances.

class Entity {
    id: EntityId;
    kind: Kind;

    // Core metadata, logically represented through Tags.
    // Physical representation may be inline.
}


// ============================================================
// 2. Entity Identity
// ============================================================

/// Globally unique, stable logical identity.
///
/// Opaque fixed-length byte array.
/// ID does not encode location, ownership, or permissions.

type EntityId = OpaqueBytes;


// ============================================================
// 3. Kind = Form × Mutability
// ============================================================

/// Kind is immutable after Entity creation.
/// It combines two orthogonal dimensions.

class Kind {
    form: Form;
    mutability: Mutability;
}

enum Form {
    Block,
    Stream
}

enum Mutability {
    Mutable,
    Immutable
}


// ============================================================
// 4. Entity State Transition
// ============================================================

/// Mutable Entity may be irreversibly locked.
/// Immutable -> Mutable is forbidden.

transition Entity.lock {
    Mutable -> Immutable;
}


// ============================================================
// 5. Tag
// ============================================================

/// Tag describes an Entity attribute or relationship.
///
/// Tag itself and Tag values are Entities.

class Tag : Entity {
}


// ============================================================
// 6. Core Tags
// ============================================================

/// Global identity.
/// Immutable and system-defined.
tag id: EntityId;

/// Entity Kind.
/// Encodes Form and Mutability.
tag kind: Kind;

/// Semantic classification.
/// References a Class Entity.
tag class: Entity;

/// Ownership relationship.
/// References an Account Entity.
tag owner: Account;

/// Custom Tag collection.
tag tags: Set<Tag>;

/// Human-readable name.
tag name: Text;


// ============================================================
// 7. Class
// ============================================================

/// Class describes the semantic category of an Entity.
///
/// A Class declares supported Actions through its
/// Actions Tag.
///
/// Class is an independent Entity.

class Class : Entity {
    actions: Set<ActionId>;
}


// ============================================================
// 8. Action
// ============================================================

/// Action is an independent Entity.
///
/// Defines an action interface signature and semantics.
/// An Action may be reused by multiple Classes.
///
/// This specification defines only static declarations.
/// Execution scheduling is a runtime-layer concern.

class Action : Entity {
}

type ActionId = EntityId;


// ============================================================
// 9. Text
// ============================================================

/// Human-readable text content.
/// Internal representation remains to be defined.

class Text : Entity {
}


// ============================================================
// 10. Account
// ============================================================

/// Account represents ownership and resource authority.
///
/// An Account with an owner Tag belongs to another Account.
/// An Account without an owner Tag is a top-level User.

class Account : Entity {
}


/// User is a semantic usage of Account,
/// not an independent Class.
///
/// User = Account where owner is absent.

alias User = Account;


// ============================================================
// 11. Environment
// ============================================================

/// Persistent configuration and workspace state.
///
/// Belongs to a User and persists across Stations.

class Environment : Entity {
}


// ============================================================
// 12. Station
// ============================================================

/// Physical device or computing node.
///
/// A Station may host multiple Workspace instances.

class Station : Entity {
}


// ============================================================
// 13. Workspace
// ============================================================

/// Transient runtime instance.
///
/// Created when a User signs in to a Station
/// and loads the User's Environment.
///
/// Bound to one User and one Station.
/// Does not own persistent environment state.

class Workspace : Entity {
    user: User;
    station: Station;
}


// ============================================================
// 14. Session Lifecycle
// ============================================================

/// Conceptual lifecycle contract.
/// Exact operation signatures remain TODO.

operation Station.Signin(
    account: Account
) -> Workspace;

operation Recall(
    id: EntityId
) -> Entity;

operation Read(
    id: EntityId
) -> Data;

operation Write(
    id: EntityId,
    data: Data
);

operation Append(
    id: EntityId,
    data: Data
);

operation Station.Signout(
    workspace: Workspace
);

operation Delete(
    id: EntityId
);


// ============================================================
// 15. Delete Semantics
// ============================================================

/// Delete creates a central tombstone.
/// It blocks subsequent global Recall.
///
/// Physical reclamation is best-effort and asynchronous.

semantic Delete {
    logical_effect = Tombstone;
    physical_reclamation = BestEffort;
}


// ============================================================
// 16. Distribution
// ============================================================

/// Distribution mechanisms are system-level contracts.

mechanism Synchronization {
    mode = Active;
    purpose = LifecycleEventPropagation;
}

mechanism Recall {
    mode = OnDemand;
    purpose = ResourceDiscoveryAndCacheRetrieval;
}

mechanism Cache {
    mode = Transparent;
    purpose = HierarchicalCaching;
}


// ============================================================
// 17. Implementation Boundaries
// ============================================================

/// Logical API model:
/// Everything is an Entity.
///
/// Physical implementation:
/// Core Tags may be stored inline.
/// Well-known IDs may identify reserved system concepts.
/// Lazy materialization projects inline metadata into Entities.
///
/// The OS provides:
/// - Entity storage
/// - State transitions
/// - Distribution and synchronization
/// - Recall and caching
///
/// Higher-level engines provide:
/// - Relationship queries
/// - Transactions
/// - Graph operations
/// - Complex authorization policies


// ============================================================
// 18. TODO
// ============================================================

// P0:
// - Block system call contract.
// - Stream system call contract.
// - Entity ID binary layout.
//
// P1:
// - Minimal single-machine kernel prototype.
//
// Further specification:
// - Exact Tag representation.
// - Class / Actions Tag encoding.
// - Action signature format.
// - Entity creation and locking contracts.
// - Authorization and credential mechanisms.
// - Environment persistence contract.
// - Workspace creation and destruction contract.
// - Synchronization and Recall protocols.
