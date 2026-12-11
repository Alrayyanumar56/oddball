using System.Security.Cryptography;
using System.Text;
using Microsoft.AspNetCore.Mvc;
using PartyGames.Api.Contracts;
using PartyGames.Api.Services;

namespace PartyGames.Api.Controllers;

/// <summary>Content import for the developer. Requires the X-Admin-Key header to match Admin:Key.</summary>
[ApiController]
[Route("api/v1/admin")]
public class AdminController(ContentImportService importer, IConfiguration config) : ControllerBase
{
    [HttpPost("packs/import")]
    public async Task<ActionResult<ImportResult>> Import(ContentPack pack, CancellationToken ct)
    {
        if (!IsAdmin()) return Problem(statusCode: 401, title: "A valid X-Admin-Key header is required.");
        return await importer.ImportAsync(pack, ct);
    }

    private bool IsAdmin()
    {
        var configured = config["Admin:Key"];
        if (string.IsNullOrEmpty(configured)) return false;
        if (!Request.Headers.TryGetValue("X-Admin-Key", out var sent)) return false;
        // Constant-time comparison so the key cannot be guessed from response timing.
        return CryptographicOperations.FixedTimeEquals(Encoding.UTF8.GetBytes(sent.ToString()), Encoding.UTF8.GetBytes(configured));
    }
}
