namespace PartyGames.Api.Contracts;

public record CustomPackRequest(string? Name, IReadOnlyList<string>? Items);

public record CustomPackDto(
    Guid Id, string Name, string ShareCode, IReadOnlyList<string> Items,
    DateTimeOffset CreatedAt, DateTimeOffset UpdatedAt, bool IsOwner);
