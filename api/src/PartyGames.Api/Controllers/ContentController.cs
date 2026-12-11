using Microsoft.AspNetCore.Mvc;
using PartyGames.Api.Contracts;
using PartyGames.Api.Data;
using PartyGames.Api.Services;

namespace PartyGames.Api.Controllers;

/// <summary>
/// Content downloads. Every list takes <c>since</c>: the content version the phone already
/// has. The answer holds only what changed after it, plus ids the phone should drop.
/// </summary>
[ApiController]
[Route("api/v1")]
public class ContentController(IContentRepository content) : ControllerBase
{
    [HttpGet("decks/{key}")]
    public async Task<ActionResult<DeckDeltaDto>> GetDeck(string key, [FromQuery] long since = 0, [FromQuery] string? locale = null, CancellationToken ct = default)
    {
        var deck = await content.GetDeckAsync(key, ct);
        if (deck is null) return Problem(statusCode: 404, title: $"No deck called '{key}'.");
        var changed = await content.GetDeckItemsAsync(deck.Key, since, ct);
        var delta = ContentMapping.ToDelta(changed, deck.Version, i => i.ToDto(), i => MatchesLocale(i.Locale, locale));
        return new DeckDeltaDto(deck.Key, deck.Name, deck.Label, deck.Version, delta.Items, delta.RemovedIds);
    }

    [HttpGet("word-pairs")]
    public async Task<ListDeltaDto<WordPairDto>> GetWordPairs([FromQuery] long since = 0, [FromQuery] string? locale = null, CancellationToken ct = default) =>
        ContentMapping.ToDelta(await content.GetWordPairsAsync(since, ct), await content.GetContentVersionAsync(ct),
            p => p.ToDto(), p => MatchesLocale(p.Locale, locale));

    [HttpGet("phrases")]
    public async Task<ListDeltaDto<PhraseDto>> GetPhrases([FromQuery] long since = 0, [FromQuery] string? locale = null, CancellationToken ct = default) =>
        ContentMapping.ToDelta(await content.GetPhrasesAsync(since, ct), await content.GetContentVersionAsync(ct),
            p => p.ToDto(), p => MatchesLocale(p.Locale, locale));

    [HttpGet("prompts")]
    public async Task<ListDeltaDto<PromptDto>> GetPrompts([FromQuery] long since = 0, [FromQuery] string? locale = null, CancellationToken ct = default) =>
        ContentMapping.ToDelta(await content.GetPromptsAsync(since, ct), await content.GetContentVersionAsync(ct),
            p => p.ToDto(), p => MatchesLocale(p.Locale, locale));

    /// <summary>Number themes with the range for the group's region (falls back to INTL).</summary>
    [HttpGet("number-themes")]
    public async Task<IReadOnlyList<NumberThemeDto>> GetNumberThemes([FromQuery] string region = "INTL", CancellationToken ct = default) =>
        (await content.GetNumberThemesAsync(ct)).Select(t => t.ToDto(region)).ToList();

    private static bool MatchesLocale(string itemLocale, string? requested) =>
        string.IsNullOrWhiteSpace(requested) || string.Equals(itemLocale, requested, StringComparison.OrdinalIgnoreCase);
}
