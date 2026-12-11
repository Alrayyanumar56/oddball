using Microsoft.AspNetCore.Mvc;
using Microsoft.AspNetCore.RateLimiting;
using PartyGames.Api.Contracts;
using PartyGames.Api.Services;

namespace PartyGames.Api.Controllers;

/// <summary>
/// Player-made word packs. The phone identifies itself with the X-Install-Id header;
/// only that install can change or delete its packs. Anyone can import a pack by share code.
/// </summary>
[ApiController]
[Route("api/v1/custom-packs")]
public class CustomPacksController(CustomPackService packs) : ControllerBase
{
    private const string InstallHeader = "X-Install-Id";

    private string? InstallId =>
        Request.Headers.TryGetValue(InstallHeader, out var value) && !string.IsNullOrWhiteSpace(value) && value.ToString().Length <= 64
            ? value.ToString()
            : null;

    [HttpGet]
    public async Task<ActionResult<IReadOnlyList<CustomPackDto>>> ListMine(CancellationToken ct)
    {
        if (InstallId is not { } installId) return MissingInstallId();
        return Ok(await packs.ListMineAsync(installId, ct));
    }

    [HttpGet("{id:guid}")]
    public async Task<ActionResult<CustomPackDto>> Get(Guid id, CancellationToken ct) =>
        await packs.GetAsync(id, InstallId, ct) is { } pack ? pack : NotFoundProblem();

    [HttpGet("code/{shareCode}")]
    public async Task<ActionResult<CustomPackDto>> GetByCode(string shareCode, CancellationToken ct) =>
        await packs.GetByShareCodeAsync(shareCode, InstallId, ct) is { } pack ? pack : NotFoundProblem();

    [HttpPost]
    [EnableRateLimiting(RateLimits.Writes)]
    public async Task<ActionResult<CustomPackDto>> Create(CustomPackRequest request, CancellationToken ct)
    {
        if (InstallId is not { } installId) return MissingInstallId();
        if (CustomPackService.Validate(request) is { } errors) return ValidationProblem(new ValidationProblemDetails(errors));
        var created = await packs.CreateAsync(installId, request, ct);
        return CreatedAtAction(nameof(Get), new { id = created.Id }, created);
    }

    [HttpPut("{id:guid}")]
    [EnableRateLimiting(RateLimits.Writes)]
    public async Task<ActionResult<CustomPackDto>> Update(Guid id, CustomPackRequest request, CancellationToken ct)
    {
        if (InstallId is not { } installId) return MissingInstallId();
        if (CustomPackService.Validate(request) is { } errors) return ValidationProblem(new ValidationProblemDetails(errors));
        var (outcome, pack) = await packs.UpdateAsync(id, installId, request, ct);
        return outcome switch
        {
            PackOutcome.NotFound => NotFoundProblem(),
            PackOutcome.Forbidden => ForbiddenProblem(),
            _ => pack!,
        };
    }

    [HttpDelete("{id:guid}")]
    [EnableRateLimiting(RateLimits.Writes)]
    public async Task<IActionResult> Delete(Guid id, CancellationToken ct)
    {
        if (InstallId is not { } installId) return MissingInstallId();
        return await packs.DeleteAsync(id, installId, ct) switch
        {
            PackOutcome.NotFound => NotFoundProblem(),
            PackOutcome.Forbidden => ForbiddenProblem(),
            _ => NoContent(),
        };
    }

    private ObjectResult NotFoundProblem() => Problem(statusCode: 404, title: "Pack not found.");

    private ObjectResult ForbiddenProblem() => Problem(statusCode: 403, title: "Only the phone that made this pack can change it.");

    private ActionResult MissingInstallId() =>
        ValidationProblem(new ValidationProblemDetails(new Dictionary<string, string[]>
        {
            [InstallHeader] = ["Send the X-Install-Id header (1 to 64 characters)."],
        }));
}
