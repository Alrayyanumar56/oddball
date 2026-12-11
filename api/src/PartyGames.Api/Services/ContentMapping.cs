using PartyGames.Api.Contracts;
using PartyGames.Api.Models;

namespace PartyGames.Api.Services;

/// <summary>Turns stored content into the shapes the app downloads.</summary>
public static class ContentMapping
{
    public static IReadOnlyList<string> SplitRegions(string regions) =>
        regions.Split(',', StringSplitOptions.RemoveEmptyEntries | StringSplitOptions.TrimEntries);

    public static ContentItemDto ToDto(this ContentItem i) =>
        new(i.Id, i.Text, i.Tier, SplitRegions(i.Regions), i.Locale, i.FamilySafe);

    public static WordPairDto ToDto(this WordPair p) =>
        new(p.Id, p.A, p.B, p.Tier, SplitRegions(p.Regions), p.Locale, p.FamilySafe);

    public static PhraseDto ToDto(this Phrase p) =>
        new(p.Id, p.Text, p.Tier, SplitRegions(p.Regions), p.Locale, p.FamilySafe);

    public static PromptDto ToDto(this Prompt p) =>
        new(p.Id, p.Scope, p.Text, SplitRegions(p.Regions), p.Locale, p.FamilySafe);

    /// <summary>Splits rows changed since the client's version into items to keep and ids to drop.</summary>
    public static ListDeltaDto<TDto> ToDelta<TEntity, TDto>(
        IReadOnlyList<TEntity> changed, long version, Func<TEntity, TDto> map, Func<TEntity, bool>? include = null)
        where TEntity : VersionedContent
    {
        var keep = changed.Where(c => c.IsActive && (include is null || include(c))).Select(map).ToList();
        var removed = changed.Where(c => !c.IsActive).Select(c => c.Id).ToList();
        return new ListDeltaDto<TDto>(version, keep, removed);
    }

    /// <summary>Picks the range for a region, falling back to the international range.</summary>
    public static NumberThemeDto ToDto(this NumberTheme t, string region)
    {
        var range = t.Ranges.FirstOrDefault(r => string.Equals(r.Region, region, StringComparison.OrdinalIgnoreCase))
                    ?? t.Ranges.FirstOrDefault(r => r.Region == "INTL")
                    ?? t.Ranges.First();
        return new NumberThemeDto(
            t.Key, t.Name, t.UnitKind, t.Scale, t.Reveal, t.Intro, t.Period,
            new ThemeRangeDto(range.Region, range.Min, range.Max, range.WildMin, range.WildMax),
            t.Chaos.OrderBy(c => c.Id).Select(c => new ChaosValueDto(c.Id, c.Value, c.RelativeTo, c.Flavour, c.FamilySafe)).ToList());
    }
}
