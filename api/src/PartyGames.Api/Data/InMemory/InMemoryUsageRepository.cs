using PartyGames.Api.Models;

namespace PartyGames.Api.Data.InMemory;

public class InMemoryUsageRepository : IUsageRepository
{
    private readonly object _gate = new();
    private readonly Dictionary<Guid, UsageEvent> _events = new();
    private readonly Dictionary<string, ItemStat> _stats = new();

    public Task<IReadOnlySet<Guid>> FindExistingEventIdsAsync(IReadOnlyCollection<Guid> ids, CancellationToken ct = default)
    {
        lock (_gate)
        {
            IReadOnlySet<Guid> existing = ids.Where(_events.ContainsKey).ToHashSet();
            return Task.FromResult(existing);
        }
    }

    public Task RecordAsync(IReadOnlyList<UsageEvent> events, IReadOnlyList<ItemStatDelta> deltas, CancellationToken ct = default)
    {
        lock (_gate)
        {
            foreach (var e in events) _events[e.Id] = e;
            foreach (var delta in deltas)
            {
                if (!_stats.TryGetValue(delta.ItemId, out var stat))
                {
                    stat = new ItemStat { ItemId = delta.ItemId };
                    _stats[delta.ItemId] = stat;
                }
                stat.Served += delta.Served;
                stat.Rerolled += delta.Rerolled;
                stat.Guessed += delta.Guessed;
                stat.UpdatedAt = DateTimeOffset.UtcNow;
            }
        }
        return Task.CompletedTask;
    }

    public Task<IReadOnlyList<ItemStat>> GetStatsAsync(IReadOnlyCollection<string> itemIds, CancellationToken ct = default)
    {
        lock (_gate)
        {
            IReadOnlyList<ItemStat> stats = itemIds
                .Where(_stats.ContainsKey)
                .Select(id => _stats[id])
                .ToList();
            return Task.FromResult(stats);
        }
    }
}
