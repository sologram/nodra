package neora.core;

import java.util.List;
import java.util.Optional;

// ============================================================
// Entity ID
// ============================================================

/**
 * Opaque global logical identity.
 * The protocol-level byte layout is not defined here.
 */
public record EntityId(byte[] value) {
}


// ============================================================
// Entity
// ============================================================

/**
 * Logical base model.
 *
 * All data, metadata, resources, and runtime instances are
 * represented as Entities at the API contract level.
 *
 * Physical representation may use inline kernel primitives.
 */
public class Entity {

    private final EntityId id;

    private final Kind kind;

    public Entity(EntityId id, Kind kind) {
        this.id = id;
        this.kind = kind;
    }

    public EntityId id() {
        return id;
    }

    public Kind kind() {
        return kind;
    }

    // Core metadata is logically represented through Tags.
    // Physical inline representation is an implementation detail.
}


// ============================================================
// Kind = Form × Mutability
// ============================================================

public record Kind(
    Form form,
    Mutability mutability
) {
}

public enum Form {
    BLOCK,
    STREAM
}

public enum Mutability {
    MUTABLE,
    IMMUTABLE
}


// ============================================================
// Tag
// ============================================================

/**
 * A Tag describes an Entity's attribute or relationship.
 *
 * Tag and Tag values are themselves represented as Entities.
 * Their exact logical and physical representations are TODO.
 */
public class Tag extends Entity {

    public Tag(EntityId id, Kind kind) {
        super(id, kind);
    }
}


// ============================================================
// Class
// ============================================================

/**
 * Class describes the semantic category of an Entity.
 *
 * A Class declares supported Actions through an Actions Tag.
 */
public class EntityClass extends Entity {

    public EntityClass(EntityId id, Kind kind) {
        super(id, kind);
    }

    // Actions Tag and its value representation are TODO.
}


// ============================================================
// Action
// ============================================================

/**
 * An Action is an independent Entity.
 *
 * It defines an action interface signature and semantics.
 * Actions may be reused by multiple Classes.
 *
 * Execution scheduling is outside this static declaration model.
 */
public class Action extends Entity {

    public Action(EntityId id, Kind kind) {
        super(id, kind);
    }
}


// ============================================================
// Account and User
// ============================================================

/**
 * Account represents ownership and resource authority.
 */
public class Account extends Entity {

    public Account(EntityId id, Kind kind) {
        super(id, kind);
    }

    // An Account with an owner Tag belongs to another Account.
    // A top-level Account without owner is a User.
    // Ownership-tree constraints are TODO.
}


// User is not a separate Class.
// It is an Account without an owner Tag.


// ============================================================
// Environment
// ============================================================

/**
 * Persistent configuration and workspace state belonging to a User.
 * It persists across Stations.
 */
public class Environment extends Entity {

    public Environment(EntityId id, Kind kind) {
        super(id, kind);
    }
}


// ============================================================
// Station
// ============================================================

/**
 * A physical device or computing node.
 * A Station may host multiple Workspace instances.
 */
public class Station extends Entity {

    public Station(EntityId id, Kind kind) {
        super(id, kind);
    }
}


// ============================================================
// Workspace
// ============================================================

/**
 * A transient runtime instance created when a User signs in
 * to a Station and loads the User's Environment.
 *
 * A Workspace is bound to one User and one Station.
 * It does not own persistent environment state.
 */
public class Workspace extends Entity {

    private final EntityId userId;
    private final EntityId stationId;

    public Workspace(
        EntityId id,
        Kind kind,
        EntityId userId,
        EntityId stationId
    ) {
        super(id, kind);
        this.userId = userId;
        this.stationId = stationId;
    }

    public EntityId userId() {
        return userId;
    }

    public EntityId stationId() {
        return stationId;
    }
}


// ============================================================
// TODO: protocol and implementation contracts
// ============================================================

// - Opaque Entity ID byte layout and allocation.
// - Core Tag definitions and their logical projections.
// - Tag value representation.
// - Class / Actions Tag representation.
// - Action interface signature format.
// - Mutable -> Immutable locking contract.
// - Delete / tombstone semantics.
// - Recall, synchronization, and cache contracts.
// - Signin / Signout contracts.
// - Authorization and credential policy.
// - Physical inline representation and kernel APIs.
