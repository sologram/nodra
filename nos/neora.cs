using System;
using System.Collections.Generic;

namespace Neora.Core;

// ============================================================
// 1. Fundamental Entity
// ============================================================

/// <summary>
/// Entity is the fundamental identifiable unit in Neora.
/// </summary>
public class Entity
{
    public required EntityId Id { get; init; }

    public HashSet<Tag>? Tags { get; set; }

    public Type? EntityType { get; set; }

    public Class? Class { get; set; }

    public Text? Name { get; set; }

    public EntityId? Owner { get; set; }
}

public readonly record struct EntityId(string Value);


// ============================================================
// 2. Tag
// ============================================================

/// <summary>
/// Tag is itself an Entity.
/// Its internal representation is not yet defined.
/// </summary>
public class Tag : Entity
{
}


// ============================================================
// 3. Type
// ============================================================

public class Type : Entity
{
    public required Mutability Mutability { get; init; }

    public required Structure Structure { get; init; }
}

public enum Mutability
{
    Mutable,
    Immutable
}

public enum Structure
{
    Block,
    Stream
}


// ============================================================
// 4. Class
// ============================================================

/// <summary>
/// Class describes the classification of an Entity.
/// Inheritance and constraints are TODO.
/// </summary>
public class Class : Entity
{
}


// ============================================================
// 5. Action
// ============================================================

/// <summary>
/// Provisional common base class of behavioral Entities.
/// This inheritance decision remains subject to revision.
/// </summary>
public abstract class Action : Entity
{
}


// ============================================================
// 6. Text
// ============================================================

/// <summary>
/// Text is an Entity.
/// Its internal representation is TODO.
/// </summary>
public class Text : Entity
{
}


// ============================================================
// 7. Account
// ============================================================

public class Account : Entity
{
    public HashSet<EntityId>? Accounts { get; set; }

    public HashSet<EntityId>? Sites { get; set; }
}

/// <summary>
/// User is an Account usage, not an independent Class.
/// </summary>
public class User : Account
{
}


// ============================================================
// 8. Station
// ============================================================

/// <summary>
/// A device or computing node.
/// </summary>
public class Station : Entity
{
    public HashSet<EntityId>? Sites { get; set; }
}


// ============================================================
// 9. Site
// ============================================================

public class Site : Entity
{
    public required EntityId Account { get; init; }

    public required EntityId Station { get; init; }

    public HashSet<EntityId>? Actions { get; set; }
}


// ============================================================
// 10. ChatBox
// ============================================================

/// <summary>
/// ChatBox is an independent Entity and an Action.
/// Its Structure is Stream.
/// Mutability remains undecided.
/// </summary>
public class ChatBox : Action
{
    public Type ChatBoxType => new()
    {
        Id = new EntityId("chatbox-type"),
        Mutability = Mutability.Mutable, // Placeholder
        Structure = Structure.Stream
    };
}


// ============================================================
// 11. Discovery and execution
// ============================================================

/// <summary>
/// Discover an Entity's tags and attributes.
/// </summary>
public interface ITagDiscovery
{
    IEnumerable<Tag> DiscoverTags();
}

/// <summary>
/// Discover Actions provided by an Entity.
/// </summary>
public interface IActionDiscovery
{
    IEnumerable<EntityId> DiscoverActions();
}

/// <summary>
/// General execution entry point.
/// Its formal status and exact semantics are TODO.
/// </summary>
public interface IExec<T>
{
    object? Exec(T target);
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
