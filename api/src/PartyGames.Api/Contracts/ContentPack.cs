namespace PartyGames.Api.Contracts;

// The same shapes as the JSON files in /content/packs. Every section is optional,
// so an import can carry one deck or the whole launch set.

public record ContentPack(
    IReadOnlyList<RegionPack>? Regions = null,
    IReadOnlyList<NumberThemePack>? NumberThemes = null,
    IReadOnlyList<DeckPack>? Decks = null,
    IReadOnlyList<WordPairPack>? WordPairs = null,
    IReadOnlyList<PhrasePack>? Phrases = null,
    IReadOnlyList<PromptPack>? Prompts = null);

public record RegionPack(
    string Code, string Name, string CurrencySymbol, string CurrencyCode,
    string NumberStyle, string UnitSystem, string DefaultLocale);

public record NumberThemePack(
    string Key, string Name, string UnitKind, string Scale, string Reveal, string Intro, string? Period,
    IReadOnlyList<ThemeRangePack> Ranges, IReadOnlyList<ChaosValuePack>? Chaos);

public record ThemeRangePack(string Region, double Min, double Max, double WildMin, double WildMax);

public record ChaosValuePack(string Id, double Value, string? RelativeTo, string Flavour, bool FamilySafe = true);

public record DeckPack(string Key, string Name, string Label, string? Game, IReadOnlyList<ItemPack> Items);

public record ItemPack(
    string Id, string Text, string? Tier = null, IReadOnlyList<string>? Regions = null,
    string? Locale = null, bool FamilySafe = true);

public record WordPairPack(
    string Id, string A, string B, string? Tier = null, IReadOnlyList<string>? Regions = null,
    string? Locale = null, bool FamilySafe = true);

public record PhrasePack(
    string Id, string Text, string? Tier = null, IReadOnlyList<string>? Regions = null,
    string? Locale = null, bool FamilySafe = true);

public record PromptPack(
    string Id, string Scope, string Text, string? Tier = null, IReadOnlyList<string>? Regions = null,
    string? Locale = null, bool FamilySafe = true);
