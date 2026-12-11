using PartyGames.Api.Contracts;
using PartyGames.Api.Data;

namespace PartyGames.Api.Services;

/// <summary>
/// Turns skip statistics into selection weights (SDLC section 5.5):
/// weight = (1 - skipRate)^2, and an item skipped by more than half of 30+ players is flagged.
/// </summary>
public class ItemWeightService(IContentRepository content, IUsageRepository usage)
{
    public const int MinServesBeforeFlagging = 30;
    public const double FlagSkipRate = 0.5;

    public static double SkipRate(int served, int rerolled) =>
        served <= 0 ? 0 : Math.Min(1.0, (double)rerolled / served);

    public static double Weight(double skipRate) => Math.Pow(1 - skipRate, 2);

    public static bool Flagged(int served, double skipRate) =>
        served >= MinServesBeforeFlagging && skipRate > FlagSkipRate;

    public async Task<IReadOnlyList<ItemWeightDto>?> GetDeckWeightsAsync(string deckKey, CancellationToken ct = default)
    {
        if (await content.GetDeckAsync(deckKey, ct) is null) return null;
        var itemIds = (await content.GetDeckItemsAsync(deckKey, 0, ct)).Where(i => i.IsActive).Select(i => i.Id).ToList();
        var stats = await usage.GetStatsAsync(itemIds, ct);
        return stats
            .Where(s => s.Served > 0)
            .OrderBy(s => s.ItemId)
            .Select(s =>
            {
                var rate = SkipRate(s.Served, s.Rerolled);
                return new ItemWeightDto(s.ItemId, s.Served, s.Rerolled, Math.Round(rate, 4), Math.Round(Weight(rate), 4), Flagged(s.Served, rate));
            })
            .ToList();
    }
}
