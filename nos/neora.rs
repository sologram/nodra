use std::collections::HashSet;

// ============================================================
// 1. Fundamental types
// ============================================================

pub type EntityId = String;

/// An Entity is the fundamental identifiable unit in Neora.
pub struct Entity {
    pub id: EntityId,
    pub tags: Option<HashSet<Tag>>,
    pub entity_type: Option<Type>,
    pub class: Option<Class>,
    pub name: Option<Text>,
    pub owner: Option<EntityId>,
}

// ============================================================
// 2. Tag
// ============================================================

/// A Tag is itself an Entity.
///
/// Its internal representation and value semantics are TODO.
pub struct Tag {
    pub entity: Entity,
}

// ============================================================
// 3. Type
// ============================================================

pub struct Type {
    pub mutability: Mutability,
    pub structure: Structure,
}

#[derive(Clone, Copy, Debug, PartialEq, Eq)]
pub enum Mutability {
    Mutable,
    Immutable,
}

#[derive(Clone, Copy, Debug, PartialEq, Eq)]
pub enum Structure {
    Block,
    Stream,
}

// ============================================================
// 4. Class
// ============================================================

/// Class describes the classification of an Entity.
///
/// Inheritance and class constraints are TODO.
pub struct Class {
    pub entity: Entity,
}

// ============================================================
// 5. Action
// ============================================================

/// Provisional common parent of behavioral Entities.
///
/// This inheritance decision remains subject to revision.
pub trait Action {
    fn entity(&self) -> &Entity;
}

// ============================================================
// 6. Text
// ============================================================

/// Text is an Entity.
///
/// Its internal representation is TODO.
pub struct Text {
    pub entity: Entity,
}

// ============================================================
// 7. Account
// ============================================================

pub struct Account {
    pub entity: Entity,

    /// Accounts owned or managed by this Account.
    pub accounts: Option<Vec<EntityId>>,

    /// Sites associated with this Account.
    pub sites: Option<Vec<EntityId>>,
}

/// User is an Account usage, not an independent Class.
pub type User = Account;

// ============================================================
// 8. Station
// ============================================================

/// A device or computing node.
pub struct Station {
    pub entity: Entity,
    pub sites: Option<Vec<EntityId>>,
}

// ============================================================
// 9. Site
// ============================================================

pub struct Site {
    pub entity: Entity,
    pub account: EntityId,
    pub station: EntityId,

    /// Actions discoverable through this Site.
    pub actions: Option<Vec<EntityId>>,
}

// ============================================================
// 10. ChatBox
// ============================================================

/// ChatBox is an Action and an independent Entity.
/// Its Structure is Stream.
/// Mutability remains undecided.
pub struct ChatBox {
    pub entity: Entity,
}

impl Action for ChatBox {
    fn entity(&self) -> &Entity {
        &self.entity
    }
}

// ============================================================
// 11. Discovery and execution
// ============================================================

/// Conceptual discovery operations.
///
/// These are descriptions of the model, not finalized APIs.
pub trait Discovery {
    /// Discover an Entity's tags and attributes.
    fn tags(&self) -> Vec<Tag>;

    /// Discover Actions provided by an Entity.
    fn actions(&self) -> Vec<EntityId>;
}

/// exec is a general execution entry point.
/// Its formal status and exact semantics are TODO.
pub trait Exec<T> {
    type Output;
    type Error;

    fn exec(&self, target: T)
        -> Result<Self::Output, Self::Error>;
}

// ============================================================
// 12. Unresolved definitions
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
