package neora.core;

import java.util.HashSet;
import java.util.Set;

// ============================================================
// 1. Fundamental Entity
// ============================================================

/**
 * Entity is the fundamental identifiable unit in Neora.
 */
public class Entity {

    public final EntityId id;

    public Set<Tag> tags;

    public Type type;

    public Class entityClass;

    public Text name;

    public EntityId owner;

    public Entity(EntityId id) {
        this.id = id;
    }
}

record EntityId(String value) {}


// ============================================================
// 2. Tag
// ============================================================

/**
 * Tag is itself an Entity.
 * Its internal representation is TODO.
 */
class Tag extends Entity {

    Tag(EntityId id) {
        super(id);
    }
}


// ============================================================
// 3. Type
// ============================================================

class Type extends Entity {

    public final Mutability mutability;

    public final Structure structure;

    Type(
        EntityId id,
        Mutability mutability,
        Structure structure
    ) {
        super(id);
        this.mutability = mutability;
        this.structure = structure;
    }
}

enum Mutability {
    MUTABLE,
    IMMUTABLE
}

enum Structure {
    BLOCK,
    STREAM
}


// ============================================================
// 4. Class
// ============================================================

/**
 * Class describes the classification of an Entity.
 * Inheritance and constraints are TODO.
 */
class Class extends Entity {

    Class(EntityId id) {
        super(id);
    }
}


// ============================================================
// 5. Action
// ============================================================

/**
 * Provisional common base class of behavioral Entities.
 * This inheritance decision remains subject to revision.
 */
abstract class Action extends Entity {

    protected Action(EntityId id) {
        super(id);
    }
}


// ============================================================
// 6. Text
// ============================================================

/**
 * Text is an Entity.
 * Its internal representation is TODO.
 */
class Text extends Entity {

    Text(EntityId id) {
        super(id);
    }
}


// ============================================================
// 7. Account
// ============================================================

class Account extends Entity {

    public Set<EntityId> accounts;

    public Set<EntityId> sites;

    Account(EntityId id) {
        super(id);
    }
}

// User is an Account usage, not an independent Class.
// Java has no direct type-alias mechanism.


// ============================================================
// 8. Station
// ============================================================

/**
 * A device or computing node.
 */
class Station extends Entity {

    public Set<EntityId> sites;

    Station(EntityId id) {
        super(id);
    }
}


// ============================================================
// 9. Site
// ============================================================

class Site extends Entity {

    public final EntityId account;

    public final EntityId station;

    public Set<EntityId> actions;

    Site(
        EntityId id,
        EntityId account,
        EntityId station
    ) {
        super(id);
        this.account = account;
        this.station = station;
    }
}


// ============================================================
// 10. ChatBox
// ============================================================

/**
 * ChatBox is an independent Entity and an Action.
 * Its Structure is Stream.
 * Mutability remains undecided.
 */
class ChatBox extends Action {

    ChatBox(EntityId id) {
        super(id);

        this.type = new Type(
            new EntityId("chatbox-type"),
            Mutability.MUTABLE, // Placeholder
            Structure.STREAM
        );
    }
}


// ============================================================
// 11. Discovery
// ============================================================

interface TagDiscovery {

    Set<Tag> discoverTags();
}

interface ActionDiscovery {

    Set<EntityId> discoverActions();
}


// ============================================================
// 12. Execution
// ============================================================

/**
 * General execution entry point.
 * Its formal status and exact semantics are TODO.
 */
interface Exec<T, R> {

    R exec(T target);
}


// ============================================================
// 13. Unresolved definitions
// ============================================================

// TODO:
// - Entity and Tag internal representation.
// - Tag value semantics.
// - Default Type semantics.
// - Class inheritance and constraints.
// - Action inheritance (provisional).
// - exec semantics and formal status.
// - Account ownership constraints.
// - Site / Account / Station relationship representation.
// - ChatBox mutability.
// - Collection semantics.
