using PartyGames.Api.Models;

namespace PartyGames.Api.Data;

public interface IUsageRepository
{
    Task<IReadOnlySet<Guid>> FindExistingEventIdsAsync(IReadOnlyCollection<Guid> ids, CancellationToken ct = default);

    /// <summary>Stores new events and adds their counts to the per-item statistics.</summary>
    Task RecordAsync(IReadOnlyList<UsageEvent> events, IReadOnlyList<ItemStatDelta> deltas, CancellationToken ct = default);

    Task<IReadOnlyList<ItemStat>> GetStatsAsync(IReadOnlyCollection<string> itemIds, CancellationToken ct = default);
}

public record ItemStatDelta(string ItemId, int Served, int Rerolled, int Guessed);
