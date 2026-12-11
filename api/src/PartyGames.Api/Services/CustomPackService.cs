using System.Security.Cryptography;
using PartyGames.Api.Contracts;
using PartyGames.Api.Data;
using PartyGames.Api.Models;

namespace PartyGames.Api.Services;

public enum PackOutcome { Ok, NotFound, Forbidden }

/// <summary>Create, read, update and delete for player-made word packs, with ownership checks.</summary>
public class CustomPackService(ICustomPackRepository repository)
{
    public const int MinItems = 5;
    public const int MaxItems = 200;
    public const int MaxNameLength = 40;
    public const int MaxItemLength = 30;
    private const string ShareAlphabet = "ABCDEFGHJKLMNPQRSTUVWXYZ23456789";

    public static Dictionary<string, string[]>? Validate(CustomPackRequest request)
    {
        var errors = new Dictionary<string, string[]>();
        var name = request.Name?.Trim() ?? "";
        if (name.Length == 0 || name.Length > MaxNameLength)
            errors["name"] = [$"Give the pack a name of 1 to {MaxNameLength} characters."];

        var items = (request.Items ?? []).Select(i => i?.Trim() ?? "").ToList();
        var itemErrors = new List<string>();
        if (items.Count < MinItems || items.Count > MaxItems)
            itemErrors.Add($"A pack needs {MinItems} to {MaxItems} words.");
        if (items.Any(i => i.Length == 0))
            itemErrors.Add("Words cannot be empty.");
        if (items.Any(i => i.Length > MaxItemLength))
            itemErrors.Add($"Each word is at most {MaxItemLength} characters.");
        var duplicates = items.Where(i => i.Length > 0)
            .GroupBy(i => i, StringComparer.OrdinalIgnoreCase)
            .Where(g => g.Count() > 1).Select(g => g.Key).ToList();
        if (duplicates.Count > 0)
            itemErrors.Add($"Remove duplicate words: {string.Join(", ", duplicates)}.");
        if (itemErrors.Count > 0) errors["items"] = itemErrors.ToArray();

        return errors.Count == 0 ? null : errors;
    }

    public async Task<IReadOnlyList<CustomPackDto>> ListMineAsync(string installId, CancellationToken ct = default) =>
        (await repository.ListByOwnerAsync(installId, ct)).Select(p => ToDto(p, installId)).ToList();

    public async Task<CustomPackDto?> GetAsync(Guid id, string? installId, CancellationToken ct = default) =>
        await repository.GetAsync(id, ct) is { } pack ? ToDto(pack, installId) : null;

    public async Task<CustomPackDto?> GetByShareCodeAsync(string code, string? installId, CancellationToken ct = default) =>
        await repository.GetByShareCodeAsync(code.Trim().ToUpperInvariant(), ct) is { } pack ? ToDto(pack, installId) : null;

    public async Task<CustomPackDto> CreateAsync(string installId, CustomPackRequest request, CancellationToken ct = default)
    {
        var now = DateTimeOffset.UtcNow;
        var pack = new CustomPack
        {
            Id = Guid.NewGuid(),
            OwnerInstallId = installId,
            Name = request.Name!.Trim(),
            ShareCode = await NewShareCodeAsync(ct),
            CreatedAt = now,
            UpdatedAt = now,
        };
        pack.Items = BuildItems(pack.Id, request.Items!);
        await repository.AddAsync(pack, ct);
        return ToDto(pack, installId);
    }

    public async Task<(PackOutcome Outcome, CustomPackDto? Pack)> UpdateAsync(
        Guid id, string installId, CustomPackRequest request, CancellationToken ct = default)
    {
        var pack = await repository.GetAsync(id, ct);
        if (pack is null) return (PackOutcome.NotFound, null);
        if (pack.OwnerInstallId != installId) return (PackOutcome.Forbidden, null);
        pack.Name = request.Name!.Trim();
        pack.Items = BuildItems(pack.Id, request.Items!);
        pack.UpdatedAt = DateTimeOffset.UtcNow;
        await repository.UpdateAsync(pack, ct);
        return (PackOutcome.Ok, ToDto(pack, installId));
    }

    public async Task<PackOutcome> DeleteAsync(Guid id, string installId, CancellationToken ct = default)
    {
        var pack = await repository.GetAsync(id, ct);
        if (pack is null) return PackOutcome.NotFound;
        if (pack.OwnerInstallId != installId) return PackOutcome.Forbidden;
        await repository.DeleteAsync(id, ct);
        return PackOutcome.Ok;
    }

    private static List<CustomPackItem> BuildItems(Guid packId, IReadOnlyList<string> items) =>
        items.Select((text, index) => new CustomPackItem { PackId = packId, Position = index, Text = text.Trim() }).ToList();

    private async Task<string> NewShareCodeAsync(CancellationToken ct)
    {
        while (true)
        {
            var code = string.Create(6, 0, (span, _) =>
            {
                for (var i = 0; i < span.Length; i++)
                    span[i] = ShareAlphabet[RandomNumberGenerator.GetInt32(ShareAlphabet.Length)];
            });
            if (!await repository.ShareCodeExistsAsync(code, ct)) return code;
        }
    }

    private static CustomPackDto ToDto(CustomPack p, string? installId) => new(
        p.Id, p.Name, p.ShareCode,
        p.Items.OrderBy(i => i.Position).Select(i => i.Text).ToList(),
        p.CreatedAt, p.UpdatedAt,
        IsOwner: installId is not null && p.OwnerInstallId == installId);
}
