namespace PartyGames.Api.Data;

/// <summary>Single row holding the current content version (bumped by every import).</summary>
public class ContentState
{
    public int Id { get; set; } = 1;
    public long Version { get; set; }
    public DateTimeOffset UpdatedAt { get; set; }
}
