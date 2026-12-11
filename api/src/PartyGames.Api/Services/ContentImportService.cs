using PartyGames.Api.Contracts;
using PartyGames.Api.Data;
using PartyGames.Api.Models;

namespace PartyGames.Api.Services;

public record ImportResult(long ContentVersion, int Added, int Updated, int Deactivated);

/// <summary>
/// Merges a content pack into the store. Only rows that are new or actually changed get the
/// new version number, so phones downloading a delta receive exactly what changed. Items that
/// disappear from an imported deck are deactivated, not deleted, so phones learn to drop them.
/// </summary>
public class ContentImportService(IContentRepository repository)
{
    public async Task<ImportResult> ImportAsync(ContentPack pack, CancellationToken ct = default)
    {
        var version = await repository.GetContentVersionAsync(ct) + 1;
        var changes = new ContentChanges { NewVersion = version };
        int added = 0, updated = 0, deactivated = 0;

        foreach (var r in pack.Regions ?? [])
        {
            changes.Regions.Add(new Region
            {
                Code = r.Code, Name = r.Name, CurrencySymbol = r.CurrencySymbol, CurrencyCode = r.CurrencyCode,
                NumberStyle = r.NumberStyle, UnitSystem = r.UnitSystem, DefaultLocale = r.DefaultLocale,
            });
        }

        foreach (var t in pack.NumberThemes ?? [])
        {
            changes.Themes.Add(new NumberTheme
            {
                Key = t.Key, Name = t.Name, UnitKind = t.UnitKind, Scale = t.Scale, Reveal = t.Reveal,
                Intro = t.Intro, Period = t.Period, Version = version,
                Ranges = t.Ranges.Select(r => new ThemeRange
                {
                    ThemeKey = t.Key, Region = r.Region, Min = r.Min, Max = r.Max, WildMin = r.WildMin, WildMax = r.WildMax,
                }).ToList(),
                Chaos = (t.Chaos ?? []).Select(c => new ChaosValue
                {
                    Id = c.Id, ThemeKey = t.Key, Value = c.Value, RelativeTo = c.RelativeTo,
                    Flavour = c.Flavour, FamilySafe = c.FamilySafe,
                }).ToList(),
            });
        }

        foreach (var deckPack in pack.Decks ?? [])
        {
            var existingDeck = await repository.GetDeckAsync(deckPack.Key, ct);
            var existingItems = (await repository.GetDeckItemsAsync(deckPack.Key, 0, ct)).ToDictionary(i => i.Id);
            var deckChanged = existingDeck is null
                || existingDeck.Name != deckPack.Name
                || existingDeck.Label != deckPack.Label;

            var incomingIds = new HashSet<string>();
            foreach (var itemPack in deckPack.Items)
            {
                incomingIds.Add(itemPack.Id);
                var candidate = new ContentItem
                {
                    Id = itemPack.Id, DeckKey = deckPack.Key, Text = itemPack.Text,
                    Tier = itemPack.Tier ?? ContentTiers.Normal, Regions = JoinRegions(itemPack.Regions),
                    Locale = itemPack.Locale ?? "en", FamilySafe = itemPack.FamilySafe, IsActive = true, Version = version,
                };
                if (!existingItems.TryGetValue(itemPack.Id, out var current))
                {
                    changes.Items.Add(candidate);
                    added++;
                    deckChanged = true;
                }
                else if (!SameContent(current, candidate))
                {
                    changes.Items.Add(candidate);
                    updated++;
                    deckChanged = true;
                }
            }

            foreach (var gone in existingItems.Values.Where(i => i.IsActive && !incomingIds.Contains(i.Id)))
            {
                changes.Items.Add(Deactivate(gone, version));
                deactivated++;
                deckChanged = true;
            }

            if (deckChanged)
            {
                changes.Decks.Add(new Deck
                {
                    Key = deckPack.Key, Name = deckPack.Name, Label = deckPack.Label,
                    Game = deckPack.Game ?? "guess-it", Version = version,
                });
            }
        }

        if (pack.WordPairs is not null)
        {
            var existing = (await repository.GetWordPairsAsync(0, ct)).ToDictionary(p => p.Id);
            var incoming = pack.WordPairs.Select(p => new WordPair
            {
                Id = p.Id, A = p.A, B = p.B, Tier = p.Tier ?? ContentTiers.Normal, Regions = JoinRegions(p.Regions),
                Locale = p.Locale ?? "en", FamilySafe = p.FamilySafe, IsActive = true, Version = version,
            });
            (var a, var u, var d) = Merge(existing, incoming, changes.WordPairs, version,
                (x, y) => x.A == y.A && x.B == y.B && SameMeta(x, y));
            added += a; updated += u; deactivated += d;
        }

        if (pack.Phrases is not null)
        {
            var existing = (await repository.GetPhrasesAsync(0, ct)).ToDictionary(p => p.Id);
            var incoming = pack.Phrases.Select(p => new Phrase
            {
                Id = p.Id, Text = p.Text, Tier = p.Tier ?? ContentTiers.Normal, Regions = JoinRegions(p.Regions),
                Locale = p.Locale ?? "en", FamilySafe = p.FamilySafe, IsActive = true, Version = version,
            });
            (var a, var u, var d) = Merge(existing, incoming, changes.Phrases, version,
                (x, y) => x.Text == y.Text && SameMeta(x, y));
            added += a; updated += u; deactivated += d;
        }

        if (pack.Prompts is not null)
        {
            var existing = (await repository.GetPromptsAsync(0, ct)).ToDictionary(p => p.Id);
            var incoming = pack.Prompts.Select(p => new Prompt
            {
                Id = p.Id, Scope = p.Scope, Text = p.Text, Tier = p.Tier ?? ContentTiers.Normal,
                Regions = JoinRegions(p.Regions), Locale = p.Locale ?? "en", FamilySafe = p.FamilySafe,
                IsActive = true, Version = version,
            });
            (var a, var u, var d) = Merge(existing, incoming, changes.Prompts, version,
                (x, y) => x.Text == y.Text && x.Scope == y.Scope && SameMeta(x, y));
            added += a; updated += u; deactivated += d;
        }

        await repository.ApplyImportAsync(changes, ct);
        return new ImportResult(version, added, updated, deactivated);
    }

    private static (int Added, int Updated, int Deactivated) Merge<T>(
        Dictionary<string, T> existing, IEnumerable<T> incoming, List<T> output, long version,
        Func<T, T, bool> same) where T : VersionedContent
    {
        int added = 0, updated = 0, deactivated = 0;
        var seen = new HashSet<string>();
        foreach (var item in incoming)
        {
            seen.Add(item.Id);
            if (!existing.TryGetValue(item.Id, out var current)) { output.Add(item); added++; }
            else if (!current.IsActive || !same(current, item)) { output.Add(item); updated++; }
        }
        foreach (var gone in existing.Values.Where(i => i.IsActive && !seen.Contains(i.Id)))
        {
            gone.IsActive = false;
            gone.Version = version;
            output.Add(gone);
            deactivated++;
        }
        return (added, updated, deactivated);
    }

    private static ContentItem Deactivate(ContentItem item, long version)
    {
        item.IsActive = false;
        item.Version = version;
        return item;
    }

    private static bool SameMeta(VersionedContent a, VersionedContent b) =>
        a.Tier == b.Tier && a.Regions == b.Regions && a.Locale == b.Locale && a.FamilySafe == b.FamilySafe;

    private static bool SameContent(ContentItem a, ContentItem b) =>
        a.IsActive && a.Text == b.Text && SameMeta(a, b);

    public static string JoinRegions(IReadOnlyList<string>? regions) =>
        regions is null || regions.Count == 0 ? "*" : string.Join(',', regions);
}
