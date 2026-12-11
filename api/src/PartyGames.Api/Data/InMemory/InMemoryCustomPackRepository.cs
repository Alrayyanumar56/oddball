using PartyGames.Api.Models;

namespace PartyGames.Api.Data.InMemory;

public class InMemoryCustomPackRepository : ICustomPackRepository
{
    private readonly object _gate = new();
    private readonly Dictionary<Guid, CustomPack> _packs = new();

    public Task<IReadOnlyList<CustomPack>> ListByOwnerAsync(string installId, CancellationToken ct = default)
    {
        lock (_gate)
        {
            IReadOnlyList<CustomPack> packs = _packs.Values
                .Where(p => p.OwnerInstallId == installId)
                .OrderByDescending(p => p.UpdatedAt)
                .ToList();
            return Task.FromResult(packs);
        }
    }

    public Task<CustomPack?> GetAsync(Guid id, CancellationToken ct = default)
    {
        lock (_gate) return Task.FromResult(_packs.GetValueOrDefault(id));
    }

    public Task<CustomPack?> GetByShareCodeAsync(string shareCode, CancellationToken ct = default)
    {
        lock (_gate)
        {
            return Task.FromResult(_packs.Values.FirstOrDefault(
                p => string.Equals(p.ShareCode, shareCode, StringComparison.OrdinalIgnoreCase)));
        }
    }

    public Task<bool> ShareCodeExistsAsync(string shareCode, CancellationToken ct = default)
    {
        lock (_gate) return Task.FromResult(_packs.Values.Any(p => p.ShareCode == shareCode));
    }

    public Task AddAsync(CustomPack pack, CancellationToken ct = default)
    {
        lock (_gate) _packs[pack.Id] = pack;
        return Task.CompletedTask;
    }

    public Task UpdateAsync(CustomPack pack, CancellationToken ct = default)
    {
        lock (_gate) _packs[pack.Id] = pack;
        return Task.CompletedTask;
    }

    public Task DeleteAsync(Guid id, CancellationToken ct = default)
    {
        lock (_gate) _packs.Remove(id);
        return Task.CompletedTask;
    }
}
