using PartyGames.Api.Models;

namespace PartyGames.Api.Data;

/// <summary>Reads and writes playable content. Implemented with EF Core and in memory.</summary>
public interface IContentRepository
{
    Task<long> GetContentVersionAsync(CancellationToken ct = default);
    Task<IReadOnlyList<Region>> GetRegionsAsync(CancellationToken ct = default);
    Task<IReadOnlyList<Deck>> GetDecksAsync(CancellationToken ct = default);
    Task<Deck?> GetDeckAsync(string key, CancellationToken ct = default);
    Task<IReadOnlyDictionary<string, int>> CountActiveItemsByDeckAsync(CancellationToken ct = default);

    /// <summary>Items of a deck whose version is newer than <paramref name="sinceVersion"/>, active or not.</summary>
    Task<IReadOnlyList<ContentItem>> GetDeckItemsAsync(string deckKey, long sinceVersion, CancellationToken ct = default);

    Task<IReadOnlyList<WordPair>> GetWordPairsAsync(long sinceVersion, CancellationToken ct = default);
    Task<IReadOnlyList<Phrase>> GetPhrasesAsync(long sinceVersion, CancellationToken ct = default);
    Task<IReadOnlyList<Prompt>> GetPromptsAsync(long sinceVersion, CancellationToken ct = default);
    Task<IReadOnlyList<NumberTheme>> GetNumberThemesAsync(CancellationToken ct = default);

    /// <summary>Applies one import in a single unit of work and records the new content version.</summary>
    Task ApplyImportAsync(ContentChanges changes, CancellationToken ct = default);
}

/// <summary>Everything one import adds or changes. Deactivated rows arrive with IsActive = false.</summary>
public class ContentChanges
{
    public long NewVersion { get; init; }
    public List<Region> Regions { get; } = [];
    public List<NumberTheme> Themes { get; } = [];
    public List<Deck> Decks { get; } = [];
    public List<ContentItem> Items { get; } = [];
    public List<WordPair> WordPairs { get; } = [];
    public List<Phrase> Phrases { get; } = [];
    public List<Prompt> Prompts { get; } = [];
}
