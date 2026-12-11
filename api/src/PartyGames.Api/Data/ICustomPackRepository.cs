using PartyGames.Api.Models;

namespace PartyGames.Api.Data;

public interface ICustomPackRepository
{
    Task<IReadOnlyList<CustomPack>> ListByOwnerAsync(string installId, CancellationToken ct = default);
    Task<CustomPack?> GetAsync(Guid id, CancellationToken ct = default);
    Task<CustomPack?> GetByShareCodeAsync(string shareCode, CancellationToken ct = default);
    Task<bool> ShareCodeExistsAsync(string shareCode, CancellationToken ct = default);
    Task AddAsync(CustomPack pack, CancellationToken ct = default);
    Task UpdateAsync(CustomPack pack, CancellationToken ct = default);
    Task DeleteAsync(Guid id, CancellationToken ct = default);
}
