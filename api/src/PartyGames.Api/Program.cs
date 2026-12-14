using Microsoft.AspNetCore.HttpOverrides;
using PartyGames.Api;
using PartyGames.Api.Data;
using PartyGames.Api.Services;
#if !OFFLINE_BUILD
using Scalar.AspNetCore;
#endif

var builder = WebApplication.CreateBuilder(args);

// Render (and most hosts) tell the app which port to listen on through PORT.
if (Environment.GetEnvironmentVariable("PORT") is { Length: > 0 } port)
    builder.WebHost.UseUrls($"http://0.0.0.0:{port}");

builder.Services.AddControllers();
builder.Services.AddProblemDetails();
builder.Services.AddPartyGamesRateLimits();
builder.Services.AddPartyGamesStorage(builder.Configuration);
builder.Services.AddScoped<ContentImportService>();
builder.Services.AddScoped<UsageService>();
builder.Services.AddScoped<ItemWeightService>();
builder.Services.AddScoped<CustomPackService>();
builder.Services.Configure<ForwardedHeadersOptions>(options =>
{
    // Behind Render's proxy the client IP arrives in X-Forwarded-For; rate limits need it.
    options.ForwardedHeaders = ForwardedHeaders.XForwardedFor | ForwardedHeaders.XForwardedProto;
    options.KnownIPNetworks.Clear();
    options.KnownProxies.Clear();
});
#if !OFFLINE_BUILD
builder.Services.AddOpenApi();
#endif

var app = builder.Build();

app.UseForwardedHeaders();
app.UseExceptionHandler();
app.UseStatusCodePages();
app.UseRateLimiter();

await app.InitializeStorageAsync();

app.MapGet("/health", () => Results.Ok(new { status = "ok" }));
app.MapControllers();
#if !OFFLINE_BUILD
// API description at /openapi/v1.json and a browsable reference at /docs.
app.MapOpenApi();
app.MapScalarApiReference("/docs");
// The same description in Swagger UI, at /swagger.
app.UseSwaggerUI(options =>
{
    options.SwaggerEndpoint("/openapi/v1.json", "Oddball API v1");
    options.RoutePrefix = "swagger";
    options.DocumentTitle = "Oddball API";
});
#endif

app.Run();
