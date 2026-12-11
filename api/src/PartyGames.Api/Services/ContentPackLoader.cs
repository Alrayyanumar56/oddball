using System.Text.Json;
using PartyGames.Api.Contracts;

namespace PartyGames.Api.Services;

/// <summary>Reads the JSON files in /content/packs into one <see cref="ContentPack"/>.</summary>
public static class ContentPackLoader
{
    private static readonly JsonSerializerOptions Json = new(JsonSerializerDefaults.Web);

    private record RegionsFile(IReadOnlyList<RegionPack> Regions);
    private record ThemesFile(IReadOnlyList<NumberThemePack> Themes);
    private record PairsFile(IReadOnlyList<WordPairPack> Pairs);
    private record PhrasesFile(IReadOnlyList<PhrasePack> Phrases);
    private record PromptsFile(IReadOnlyList<PromptPack> Prompts);

    public static ContentPack LoadFromDirectory(string directory)
    {
        if (!Directory.Exists(directory))
            throw new DirectoryNotFoundException($"Content folder not found: {directory}");

        T? Read<T>(string file) where T : class
        {
            var path = Path.Combine(directory, file);
            return File.Exists(path) ? JsonSerializer.Deserialize<T>(File.ReadAllText(path), Json) : null;
        }

        var decksDir = Path.Combine(directory, "decks");
        var decks = Directory.Exists(decksDir)
            ? Directory.GetFiles(decksDir, "*.json")
                .OrderBy(f => f, StringComparer.Ordinal)
                .Select(f => JsonSerializer.Deserialize<DeckPack>(File.ReadAllText(f), Json)!)
                .ToList()
            : [];

        return new ContentPack(
            Regions: Read<RegionsFile>("regions.json")?.Regions,
            NumberThemes: Read<ThemesFile>("number-themes.json")?.Themes,
            Decks: decks,
            WordPairs: Read<PairsFile>("word-pairs.json")?.Pairs,
            Phrases: Read<PhrasesFile>("phrases.json")?.Phrases,
            Prompts: Read<PromptsFile>("prompts.json")?.Prompts);
    }
}
