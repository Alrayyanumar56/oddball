namespace PartyGames.Api.Models;

/// <summary>A word pack written by a player. Friends can import it with its share code.</summary>
public class CustomPack
{
    public Guid Id { get; set; }
    public string OwnerInstallId { get; set; } = "";
    public string Name { get; set; } = "";
    public string ShareCode { get; set; } = "";
    public DateTimeOffset CreatedAt { get; set; }
    public DateTimeOffset UpdatedAt { get; set; }
    public List<CustomPackItem> Items { get; set; } = [];
}

public class CustomPackItem
{
    public int Id { get; set; }
    public Guid PackId { get; set; }
    public int Position { get; set; }
    public string Text { get; set; } = "";
}
