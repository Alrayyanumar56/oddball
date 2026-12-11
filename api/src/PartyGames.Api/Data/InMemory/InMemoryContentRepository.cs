using PartyGames.Api.Models;

namespace PartyGames.Api.Data.InMemory;

/// <summary>
/// Content store kept in process memory. Used for quick demos ("Storage:Provider": "InMemory")
/// and for running the API where no database is available. Data is lost on restart.
/// </summary>
public class InMemoryContentRepository : IContentRepository
{
    private readonly object _gate = new();
    private long _version;
    private readonly Dictionary<string, Region> _regions = new(StringComparer.OrdinalIgnoreCase);
    private readonly Dictionary<string, Deck> _decks = new(StringComparer.OrdinalIgnoreCase);
    private readonly Dictionary<string, ContentItem> _items = new();
    private readonly Dictionary<string, WordPair> _pairs = new();
    private readonly Dictionary<string, Phrase> _phrases = new();
    private readonly Dictionary<string, Prompt> _prompts = new();
    private readonly Dictionary<string, NumberTheme> _themes = new(StringComparer.OrdinalIgnoreCase);

    public Task<long> GetContentVersionAsync(CancellationToken ct = default)
    {
        lock (_gate) return Task.FromResult(_version);
    }

    public Task<IReadOnlyList<Region>> GetRegionsAsync(CancellationToken ct = default)
    {
        lock (_gate) return Task.FromResult<IReadOnlyList<Region>>(_regions.Values.OrderBy(r => r.Code).ToList());
    }

    public Task<IReadOnlyList<Deck>> GetDecksAsync(CancellationToken ct = default)
    {
        lock (_gate) return Task.FromResult<IReadOnlyList<Deck>>(_decks.Values.OrderBy(d => d.Key).ToList());
    }

    public Task<Deck?> GetDeckAsync(string key, CancellationToken ct = default)
    {
        lock (_gate) return Task.FromResult(_decks.GetValueOrDefault(key));
    }

    public Task<IReadOnlyDictionary<string, int>> CountActiveItemsByDeckAsync(CancellationToken ct = default)
    {
        lock (_gate)
        {
            IReadOnlyDictionary<string, int> counts = _items.Values
                .Where(i => i.IsActive)
                .GroupBy(i => i.DeckKey)
                .ToDictionary(g => g.Key, g => g.Count());
            return Task.FromResult(counts);
        }
    }

    public Task<IReadOnlyList<ContentItem>> GetDeckItemsAsync(string deckKey, long sinceVersion, CancellationToken ct = default)
    {
        lock (_gate)
        {
            IReadOnlyList<ContentItem> items = _items.Values
                .Where(i => string.Equals(i.DeckKey, deckKey, StringComparison.OrdinalIgnoreCase) && i.Version > sinceVersion)
                .OrderBy(i => i.Id)
                .ToList();
            return Task.FromResult(items);
        }
    }

    public Task<IReadOnlyList<WordPair>> GetWordPairsAsync(long sinceVersion, CancellationToken ct = default)
    {
        lock (_gate) return Task.FromResult<IReadOnlyList<WordPair>>(_pairs.Values.Where(p => p.Version > sinceVersion).OrderBy(p => p.Id).ToList());
    }

    public Task<IReadOnlyList<Phrase>> GetPhrasesAsync(long sinceVersion, CancellationToken ct = default)
    {
        lock (_gate) return Task.FromResult<IReadOnlyList<Phrase>>(_phrases.Values.Where(p => p.Version > sinceVersion).OrderBy(p => p.Id).ToList());
    }

    public Task<IReadOnlyList<Prompt>> GetPromptsAsync(long sinceVersion, CancellationToken ct = default)
    {
        lock (_gate) return Task.FromResult<IReadOnlyList<Prompt>>(_prompts.Values.Where(p => p.Version > sinceVersion).OrderBy(p => p.Id).ToList());
    }

    public Task<IReadOnlyList<NumberTheme>> GetNumberThemesAsync(CancellationToken ct = default)
    {
        lock (_gate) return Task.FromResult<IReadOnlyList<NumberTheme>>(_themes.Values.OrderBy(t => t.Key).ToList());
    }

    public Task ApplyImportAsync(ContentChanges changes, CancellationToken ct = default)
    {
        lock (_gate)
        {
            foreach (var region in changes.Regions) _regions[region.Code] = region;
            foreach (var theme in changes.Themes) _themes[theme.Key] = theme;
            foreach (var deck in changes.Decks) _decks[deck.Key] = deck;
            foreach (var item in changes.Items) _items[item.Id] = item;
            foreach (var pair in changes.WordPairs) _pairs[pair.Id] = pair;
            foreach (var phrase in changes.Phrases) _phrases[phrase.Id] = phrase;
            foreach (var prompt in changes.Prompts) _prompts[prompt.Id] = prompt;
            _version = Math.Max(_version, changes.NewVersion);
        }
        return Task.CompletedTask;
    }
}
