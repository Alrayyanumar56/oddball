namespace PartyGames.Api.Models;

/// <summary>
/// One anonymous usage event sent by the app. The id is created on the phone, so a
/// batch that is uploaded twice after a network failure is only counted once.
/// </summary>
public class UsageEvent
{
    public Guid Id { get; set; }
    public string InstallId { get; set; } = "";
    public string Type { get; set; } = "";
    public string? GameKey { get; set; }
    public string? ItemId { get; set; }
    public DateTimeOffset CreatedAt { get; set; }
    public DateTimeOffset ReceivedAt { get; set; }
}

public static class UsageEventTypes
{
    /// <summary>A secret was shown to a player.</summary>
    public const string Serve = "serve";
    /// <summary>The player swapped the secret because they did not know it.</summary>
    public const string Reroll = "reroll";
    /// <summary>The secret was guessed correctly.</summary>
    public const string Guessed = "guessed";
    public const string RoundEnd = "round_end";
    public const string GameRating = "game_rating";
    public static readonly string[] All = [Serve, Reroll, Guessed, RoundEnd, GameRating];
}

/// <summary>Running totals per item, used to down-weight items players do not know.</summary>
public class ItemStat
{
    public string ItemId { get; set; } = "";
    public int Served { get; set; }
    public int Rerolled { get; set; }
    public int Guessed { get; set; }
    public DateTimeOffset UpdatedAt { get; set; }
}
