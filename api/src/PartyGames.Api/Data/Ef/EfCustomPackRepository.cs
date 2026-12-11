using Microsoft.EntityFrameworkCore;
using PartyGames.Api.Models;

namespace PartyGames.Api.Data.Ef;

public class EfCustomPackRepository(AppDbContext db) : ICustomPackRepository
{
    public async Task<IReadOnlyList<CustomPack>> ListByOwnerAsync(string installId, CancellationToken ct = default)
    {
        var packs = await db.CustomPacks.AsNoTracking()
            .Include(p => p.Items)
            .Where(p => p.OwnerInstallId == installId)
            .ToListAsync(ct);
        // Sorted in memory: SQLite cannot order by DateTimeOffset columns.
        return packs.OrderByDescending(p => p.UpdatedAt).ToList();
    }

    public async Task<CustomPack?> GetAsync(Guid id, CancellationToken ct = default) =>
        await db.CustomPacks.AsNoTracking().Include(p => p.Items).FirstOrDefaultAsync(p => p.Id == id, ct);

    public async Task<CustomPack?> GetByShareCodeAsync(string shareCode, CancellationToken ct = default) =>
        await db.CustomPacks.AsNoTracking().Include(p => p.Items).FirstOrDefaultAsync(p => p.ShareCode == shareCode, ct);

    public async Task<bool> ShareCodeExistsAsync(string shareCode, CancellationToken ct = default) =>
        await db.CustomPacks.AnyAsync(p => p.ShareCode == shareCode, ct);

    public async Task AddAsync(CustomPack pack, CancellationToken ct = default)
    {
        db.CustomPacks.Add(pack);
        await db.SaveChangesAsync(ct);
    }

    public async Task UpdateAsync(CustomPack pack, CancellationToken ct = default)
    {
        var existing = await db.CustomPacks.Include(p => p.Items).FirstAsync(p => p.Id == pack.Id, ct);
        existing.Name = pack.Name;
        existing.UpdatedAt = pack.UpdatedAt;
        // Clearing the collection deletes the old rows (required relationship), then the new list is added.
        existing.Items.Clear();
        foreach (var item in pack.Items)
            existing.Items.Add(new CustomPackItem { PackId = existing.Id, Position = item.Position, Text = item.Text });
        await db.SaveChangesAsync(ct);
    }

    public async Task DeleteAsync(Guid id, CancellationToken ct = default)
    {
        var pack = await db.CustomPacks.FindAsync([id], ct);
        if (pack is null) return;
        db.CustomPacks.Remove(pack);
        await db.SaveChangesAsync(ct);
    }
}
