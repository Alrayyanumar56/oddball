using Microsoft.AspNetCore.Mvc;
using PartyGames.Api.Contracts;
using PartyGames.Api.Data;
using PartyGames.Api.Models;

namespace PartyGames.Api.Controllers;

[ApiController]
[Route("api/v1")]
public class CatalogController(IContentRepository content) : ControllerBase
{
    /// <summary>Games, decks with their versions, and the overall content version.</summary>
    [HttpGet("catalog")]
    public async Task<CatalogDto> GetCatalog(CancellationToken ct)
    {
        var decks = await content.GetDecksAsync(ct);
        var counts = await content.CountActiveItemsByDeckAsync(ct);
        var themes = await content.GetNumberThemesAsync(ct);
        return new CatalogDto(
            await content.GetContentVersionAsync(ct),
            GameCatalog.All,
            decks.Select(d => new DeckSummaryDto(d.Key, d.Name, d.Label, d.Game, d.Version, counts.GetValueOrDefault(d.Key))).ToList(),
            themes.Select(t => t.Key).ToList());
    }

    [HttpGet("regions")]
    public async Task<IReadOnlyList<Region>> GetRegions(CancellationToken ct) => await content.GetRegionsAsync(ct);
}
