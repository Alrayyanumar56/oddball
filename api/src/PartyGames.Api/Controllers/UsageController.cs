using Microsoft.AspNetCore.Mvc;
using Microsoft.AspNetCore.RateLimiting;
using PartyGames.Api.Contracts;
using PartyGames.Api.Services;

namespace PartyGames.Api.Controllers;

[ApiController]
[Route("api/v1")]
public class UsageController(UsageService usage, ItemWeightService weights) : ControllerBase
{
    /// <summary>Upload a batch of anonymous usage events (up to 100). Retries are safe.</summary>
    [HttpPost("events")]
    [EnableRateLimiting(RateLimits.Writes)]
    public async Task<ActionResult<EventBatchResult>> PostEvents(EventBatchRequest request, CancellationToken ct)
    {
        if (UsageService.Validate(request) is { } errors) return ValidationProblem(new ValidationProblemDetails(errors));
        return await usage.RecordAsync(request, ct);
    }

    /// <summary>Selection weights for items in a deck, from how often players skip them.</summary>
    [HttpGet("item-weights")]
    public async Task<ActionResult<IReadOnlyList<ItemWeightDto>>> GetItemWeights([FromQuery] string deck, CancellationToken ct)
    {
        var result = await weights.GetDeckWeightsAsync(deck, ct);
        return result is null ? Problem(statusCode: 404, title: $"No deck called '{deck}'.") : Ok(result);
    }
}
