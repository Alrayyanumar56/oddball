using Microsoft.EntityFrameworkCore;
using PartyGames.Api.Models;

namespace PartyGames.Api.Data.Ef;

public class EfUsageRepository(AppDbContext db) : IUsageRepository
{
    public async Task<IReadOnlySet<Guid>> FindExistingEventIdsAsync(IReadOnlyCollection<Guid> ids, CancellationToken ct = default)
    {
        var list = ids.ToList();
        var found = await db.UsageEvents.Where(e => list.Contains(e.Id)).Select(e => e.Id).ToListAsync(ct);
        return found.ToHashSet();
    }

    public async Task RecordAsync(IReadOnlyList<UsageEvent> events, IReadOnlyList<ItemStatDelta> deltas, CancellationToken ct = default)
    {
        db.UsageEvents.AddRange(events);

        var itemIds = deltas.Select(d => d.ItemId).ToList();
        var stats = await db.ItemStats.Where(s => itemIds.Contains(s.ItemId)).ToDictionaryAsync(s => s.ItemId, ct);
        var now = DateTimeOffset.UtcNow;
        foreach (var delta in deltas)
        {
            if (!stats.TryGetValue(delta.ItemId, out var stat))
            {
                stat = new ItemStat { ItemId = delta.ItemId };
                db.ItemStats.Add(stat);
            }
            stat.Served += delta.Served;
            stat.Rerolled += delta.Rerolled;
            stat.Guessed += delta.Guessed;
            stat.UpdatedAt = now;
        }

        await db.SaveChangesAsync(ct);
    }

    public async Task<IReadOnlyList<ItemStat>> GetStatsAsync(IReadOnlyCollection<string> itemIds, CancellationToken ct = default)
    {
        var list = itemIds.ToList();
        return await db.ItemStats.AsNoTracking().Where(s => list.Contains(s.ItemId)).ToListAsync(ct);
    }
}
