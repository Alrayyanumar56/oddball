namespace PartyGames.Api.Models;

/// <summary>One game in the catalogue. Engines are shared; games are configurations of them.</summary>
public record GameInfo(string Key, string Name, string Engine, int MinPlayers, int MaxPlayers, string Energy, bool IsDuo);

public static class GameCatalog
{
    public static readonly IReadOnlyList<GameInfo> All =
    [
        new("guess-number", "Guess the Number", "hidden-value", 3, 12, "talk", false),
        new("guess-it", "Guess It", "secret-word", 3, 12, "talk", false),
        new("odd-one-out", "Odd One Out", "secret-word", 4, 12, "bluff", false),
        new("reverse-audio", "Reverse Audio Battle", "audio", 2, 12, "audio", false),
        new("stop-timer", "Stop the Timer", "reflex", 2, 12, "reflex", false),
        new("word-chain", "Word Chain", "turn-timer", 2, 12, "reflex", false),
        new("poison-pass", "Poison Pass", "hidden-pick", 3, 8, "bluff", false),
        new("math-rush", "Math Rush", "reflex", 3, 12, "reflex", false),
        new("number-duel", "Number Duel", "hidden-value", 2, 2, "talk", true),
        new("dont-eat-poison", "Don't Eat the Poison", "hidden-pick", 2, 2, "bluff", true),
        new("math-duel", "Math Duel", "reflex", 2, 2, "reflex", true),
        new("word-chain-duel", "Word Chain Duel", "turn-timer", 2, 2, "reflex", true),
    ];
}
