namespace PartyGames.Api.Models;

/// <summary>A Guess It deck such as Food or Famous People.</summary>
public class Deck
{
    public string Key { get; set; } = "";
    public string Name { get; set; } = "";
    /// <summary>Shown to players at the start of a round, e.g. "Guess the Food".</summary>
    public string Label { get; set; } = "";
    public string Game { get; set; } = "guess-it";
    public long Version { get; set; }
}
