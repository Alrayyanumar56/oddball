using Microsoft.EntityFrameworkCore;
using PartyGames.Api.Models;

namespace PartyGames.Api.Data.Ef;

public class EfContentRepository(AppDbContext db) : IContentRepository
{
    public async Task<long> GetContentVersionAsync(CancellationToken ct = default) =>
        (await db.ContentStates.AsNoTracking().FirstOrDefaultAsync(s => s.Id == 1, ct))?.Version ?? 0;

    public async Task<IReadOnlyList<Region>> GetRegionsAsync(CancellationToken ct = default) =>
        await db.Regions.AsNoTracking().OrderBy(r => r.Code).ToListAsync(ct);

    public async Task<IReadOnlyList<Deck>> GetDecksAsync(CancellationToken ct = default) =>
        await db.Decks.AsNoTracking().OrderBy(d => d.Key).ToListAsync(ct);

    public async Task<Deck?> GetDeckAsync(string key, CancellationToken ct = default)
    {
        var normalized = key.ToLowerInvariant();
        return await db.Decks.AsNoTracking().FirstOrDefaultAsync(d => d.Key == normalized, ct);
    }

    public async Task<IReadOnlyDictionary<string, int>> CountActiveItemsByDeckAsync(CancellationToken ct = default) =>
        await db.ContentItems
            .Where(i => i.IsActive)
            .GroupBy(i => i.DeckKey)
            .Select(g => new { Deck = g.Key, Count = g.Count() })
            .ToDictionaryAsync(x => x.Deck, x => x.Count, ct);

    public async Task<IReadOnlyList<ContentItem>> GetDeckItemsAsync(string deckKey, long sinceVersion, CancellationToken ct = default) =>
        await db.ContentItems.AsNoTracking()
            .Where(i => i.DeckKey == deckKey && i.Version > sinceVersion)
            .OrderBy(i => i.Id)
            .ToListAsync(ct);

    public async Task<IReadOnlyList<WordPair>> GetWordPairsAsync(long sinceVersion, CancellationToken ct = default) =>
        await db.WordPairs.AsNoTracking().Where(p => p.Version > sinceVersion).OrderBy(p => p.Id).ToListAsync(ct);

    public async Task<IReadOnlyList<Phrase>> GetPhrasesAsync(long sinceVersion, CancellationToken ct = default) =>
        await db.Phrases.AsNoTracking().Where(p => p.Version > sinceVersion).OrderBy(p => p.Id).ToListAsync(ct);

    public async Task<IReadOnlyList<Prompt>> GetPromptsAsync(long sinceVersion, CancellationToken ct = default) =>
        await db.Prompts.AsNoTracking().Where(p => p.Version > sinceVersion).OrderBy(p => p.Id).ToListAsync(ct);

    public async Task<IReadOnlyList<NumberTheme>> GetNumberThemesAsync(CancellationToken ct = default) =>
        await db.NumberThemes.AsNoTracking()
            .Include(t => t.Ranges)
            .Include(t => t.Chaos)
            .OrderBy(t => t.Key)
            .ToListAsync(ct);

    public async Task ApplyImportAsync(ContentChanges changes, CancellationToken ct = default)
    {
        await using var transaction = await db.Database.BeginTransactionAsync(ct);

        // Themes are small and replaced whole: delete first, save, then insert the new rows.
        var themeKeys = changes.Themes.Select(t => t.Key).ToList();
        var oldThemes = await db.NumberThemes.Where(t => themeKeys.Contains(t.Key)).ToListAsync(ct);
        db.NumberThemes.RemoveRange(oldThemes);
        await db.SaveChangesAsync(ct);
        db.NumberThemes.AddRange(changes.Themes);

        foreach (var region in changes.Regions)
        {
            var existing = await db.Regions.FindAsync([region.Code], ct);
            if (existing is null) db.Regions.Add(region);
            else db.Entry(existing).CurrentValues.SetValues(region);
        }

        foreach (var deck in changes.Decks)
        {
            var existing = await db.Decks.FindAsync([deck.Key], ct);
            if (existing is null) db.Decks.Add(deck);
            else db.Entry(existing).CurrentValues.SetValues(deck);
        }

        await UpsertAsync(db.ContentItems, changes.Items, ct);
        await UpsertAsync(db.WordPairs, changes.WordPairs, ct);
        await UpsertAsync(db.Phrases, changes.Phrases, ct);
        await UpsertAsync(db.Prompts, changes.Prompts, ct);

        var state = await db.ContentStates.FindAsync([1], ct);
        if (state is null)
        {
            state = new ContentState { Id = 1 };
            db.ContentStates.Add(state);
        }
        state.Version = Math.Max(state.Version, changes.NewVersion);
        state.UpdatedAt = DateTimeOffset.UtcNow;

        await db.SaveChangesAsync(ct);
        await transaction.CommitAsync(ct);
    }

    private async Task UpsertAsync<T>(DbSet<T> set, IReadOnlyList<T> rows, CancellationToken ct) where T : VersionedContent
    {
        if (rows.Count == 0) return;
        var ids = rows.Select(r => r.Id).ToList();
        var existing = await set.Where(r => ids.Contains(r.Id)).ToDictionaryAsync(r => r.Id, ct);
        foreach (var row in rows)
        {
            if (existing.TryGetValue(row.Id, out var current)) db.Entry(current).CurrentValues.SetValues(row);
            else set.Add(row);
        }
    }
}
