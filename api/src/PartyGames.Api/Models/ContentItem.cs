namespace PartyGames.Api.Models;

/// <summary>
/// Fields shared by every piece of playable content. <see cref="Version"/> is the
/// content version in which the row last changed; clients sync everything newer
/// than the version they already hold.
/// </summary>
public abstract class VersionedContent
{
    public string Id { get; set; } = "";
    public string Tier { get; set; } = ContentTiers.Normal;
    /// <summary>Comma-separated region codes, or "*" for everywhere.</summary>
    public string Regions { get; set; } = "*";
    public string Locale { get; set; } = "en";
    public bool FamilySafe { get; set; } = true;
    public bool IsActive { get; set; } = true;
    public long Version { get; set; }
}

/// <summary>One secret in a Guess It deck, e.g. "Dumpling".</summary>
public class ContentItem : VersionedContent
{
    public string DeckKey { get; set; } = "";
    public string Text { get; set; } = "";
}

/// <summary>Odd One Out pair: most players get A, the odd player gets B.</summary>
public class WordPair : VersionedContent
{
    public string A { get; set; } = "";
    public string B { get; set; } = "";
}

/// <summary>A phrase for Reverse Audio Battle.</summary>
public class Phrase : VersionedContent
{
    public string Text { get; set; } = "";
}

/// <summary>A "Stuck?" question suggestion for one theme or game.</summary>
public class Prompt : VersionedContent
{
    public string Scope { get; set; } = "";
    public string Text { get; set; } = "";
}

public static class ContentTiers
{
    public const string Normal = "normal";
    public const string Wild = "wild";
    public const string Chaos = "chaos";
    public static readonly string[] All = [Normal, Wild, Chaos];
}
