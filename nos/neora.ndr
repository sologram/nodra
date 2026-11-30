/// Neora Core Model
/// Nodra source draft
///
/// Defines the fundamental concepts discussed for Neora OS.

namespace Neora.Core;

// ============================================================
// 1. Entity
// ============================================================

class Entity {
    id: Tag;

    tags?: Tag;
    type?: Type;
    class?: Class;
    name?: Text;
    owner?: Account;
}


// ============================================================
// 2. Tag
// ============================================================

class Tag : Entity {
    // Tag is itself an Entity.
    // Its internal structure is not yet defined.
}


// ============================================================
// 3. Type
// ============================================================

class Type : Entity {
    mutability: Mutability;
    structure: Structure;
}

enum Mutability {
    Mutable,
    Immutable
}

enum Structure {
    Block,
    Stream
}


// ============================================================
// 4. Class
// ============================================================

class Class : Entity {
    // Defines the classification of an Entity.
    // Class inheritance and constraints are TODO.
}


// ============================================================
// 5. Action
// ============================================================

class Action : Entity {
    // Provisional common parent of behavioral Entities.
    // This inheritance decision remains subject to revision.
}


// ============================================================
// 6. Text
// ============================================================

class Text : Entity {
    // Internal representation is TODO.
}


// ============================================================
// 7. Account
// ============================================================

class Account : Entity {
    owner?: Account;

    // Accounts owned or managed by this Account.
    accounts?: Collection<Account>;

    // Sites associated with this Account.
    sites?: Collection<Site>;
}

// User is an alias / usage of Account,
// not an independent Class.
alias User = Account;


// ============================================================
// 8. Station
// ============================================================

class Station : Entity {
    // A device or computing node.
    sites?: Collection<Site>;
}


// ============================================================
// 9. Site
// ============================================================

class Site : Entity {
    account: Account;
    station: Station;

    // Actions discoverable through this Site.
    actions?: Collection<Action>;
}


// ============================================================
// 10. ChatBox
// ============================================================

class ChatBox : Action {
    type: Type {
        structure = Stream;
        // mutability is not yet determined.
    }
}


// ============================================================
// 11. Discovery
// ============================================================

// tags:
//   Discover an Entity's attributes and classifications.
//
// actions:
//   Discover Actions provided by an Entity.
//
// exec:
//   A general execution entry point.
//   It does not necessarily need to be discovered through actions.
//
// Exact semantics and syntax are TODO.


// ============================================================
// 12. Execution examples
// ============================================================

// Explicit execution:
S1.action.exec(ChatBox.action.exec);

// Direct execution:
S1.exec(ChatBox);

// Discover and execute:
S1.actions.chatbox();

// Explicit default execution:
S1.actions.chatbox.exec();


// ============================================================
// 13. Unresolved definitions
// ============================================================

// TODO:
// - Formal Nodra declaration grammar.
// - Entity and Tag internal representation.
// - Default Type semantics.
// - Class inheritance and constraints.
// - Action inheritance (provisional).
// - exec semantics and its formal status.
// - Site / Account / Station relationship representation.
// - ChatBox mutability.
// - Collection semantics.
