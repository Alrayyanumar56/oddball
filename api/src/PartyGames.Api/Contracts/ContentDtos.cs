using PartyGames.Api.Models;

namespace PartyGames.Api.Contracts;

public record DeckSummaryDto(string Key, string Name, string Label, string Game, long Version, int ItemCount);

public record CatalogDto(
    long ContentVersion,
    IReadOnlyList<GameInfo> Games,
    IReadOnlyList<DeckSummaryDto> Decks,
    IReadOnlyList<string> NumberThemes);

public record ContentItemDto(string Id, string Text, string Tier, IReadOnlyList<string> Regions, string Locale, bool FamilySafe);

public record DeckDeltaDto(
    string Key, string Name, string Label, long Version,
    IReadOnlyList<ContentItemDto> Items, IReadOnlyList<string> RemovedIds);

public record WordPairDto(string Id, string A, string B, string Tier, IReadOnlyList<string> Regions, string Locale, bool FamilySafe);

public record PhraseDto(string Id, string Text, string Tier, IReadOnlyList<string> Regions, string Locale, bool FamilySafe);

public record PromptDto(string Id, string Scope, string Text, IReadOnlyList<string> Regions, string Locale, bool FamilySafe);

/// <summary>Items changed after the client's version, plus ids the client should drop.</summary>
public record ListDeltaDto<T>(long Version, IReadOnlyList<T> Items, IReadOnlyList<string> RemovedIds);

public record ThemeRangeDto(string Region, double Min, double Max, double WildMin, double WildMax);

public record ChaosValueDto(string Id, double Value, string? RelativeTo, string Flavour, bool FamilySafe);

public record NumberThemeDto(
    string Key, string Name, string UnitKind, string Scale, string Reveal, string Intro, string? Period,
    ThemeRangeDto Range, IReadOnlyList<ChaosValueDto> Chaos);

public record ItemWeightDto(string ItemId, int Served, int Rerolled, double SkipRate, double Weight, bool Flagged);
