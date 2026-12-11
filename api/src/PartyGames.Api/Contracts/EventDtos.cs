namespace PartyGames.Api.Contracts;

public record UsageEventDto(Guid Id, string Type, string? GameKey, string? ItemId, DateTimeOffset CreatedAt);

public record EventBatchRequest(string? InstallId, IReadOnlyList<UsageEventDto>? Events);

public record EventBatchResult(int Accepted, int Duplicates);
