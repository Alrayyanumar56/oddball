using PartyGames.Api.Contracts;
using PartyGames.Api.Data;
using PartyGames.Api.Models;

namespace PartyGames.Api.Services;

/// <summary>Validates and stores usage events, and keeps per-item statistics up to date.</summary>
public class UsageService(IUsageRepository repository)
{
    public const int MaxEventsPerBatch = 100;

    /// <summary>Returns validation errors, or null when the batch is valid.</summary>
    public static Dictionary<string, string[]>? Validate(EventBatchRequest request)
    {
        var errors = new Dictionary<string, string[]>();
        if (string.IsNullOrWhiteSpace(request.InstallId) || request.InstallId.Length > 64)
            errors["installId"] = ["An install id of 1 to 64 characters is required."];
        var events = request.Events ?? [];
        if (events.Count == 0 || events.Count > MaxEventsPerBatch)
            errors["events"] = [$"Send between 1 and {MaxEventsPerBatch} events per batch."];
        var badTypes = events.Select(e => e.Type).Where(t => !UsageEventTypes.All.Contains(t)).Distinct().ToList();
        if (badTypes.Count > 0)
            errors["events.type"] = [$"Unknown event type(s): {string.Join(", ", badTypes)}."];
        if (events.Any(e => e.Id == Guid.Empty))
            errors["events.id"] = ["Every event needs a non-empty id."];
        if (events.Any(e => e.ItemId is { Length: > 100 }))
            errors["events.itemId"] = ["Item ids are at most 100 characters."];
        return errors.Count == 0 ? null : errors;
    }

    public async Task<EventBatchResult> RecordAsync(EventBatchRequest request, CancellationToken ct = default)
    {
        var events = request.Events!;
        // A batch can repeat an id if the phone retried mid-batch; count each id once.
        var unique = events.GroupBy(e => e.Id).Select(g => g.First()).ToList();
        var existing = await repository.FindExistingEventIdsAsync(unique.Select(e => e.Id).ToList(), ct);
        var fresh = unique.Where(e => !existing.Contains(e.Id)).ToList();

        var now = DateTimeOffset.UtcNow;
        var stored = fresh.Select(e => new UsageEvent
        {
            Id = e.Id,
            InstallId = request.InstallId!,
            Type = e.Type,
            GameKey = e.GameKey,
            ItemId = e.ItemId,
            CreatedAt = e.CreatedAt.ToUniversalTime(),
            ReceivedAt = now,
        }).ToList();

        var deltas = stored
            .Where(e => e.ItemId is not null)
            .GroupBy(e => e.ItemId!)
            .Select(g => new ItemStatDelta(
                g.Key,
                Served: g.Count(e => e.Type == UsageEventTypes.Serve),
                Rerolled: g.Count(e => e.Type == UsageEventTypes.Reroll),
                Guessed: g.Count(e => e.Type == UsageEventTypes.Guessed)))
            .Where(d => d.Served + d.Rerolled + d.Guessed > 0)
            .ToList();

        if (stored.Count > 0)
            await repository.RecordAsync(stored, deltas, ct);

        return new EventBatchResult(Accepted: stored.Count, Duplicates: events.Count - stored.Count);
    }
}
