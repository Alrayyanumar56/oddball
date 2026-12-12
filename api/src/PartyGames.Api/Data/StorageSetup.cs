using PartyGames.Api.Data.InMemory;
using PartyGames.Api.Services;
#if !OFFLINE_BUILD
using Microsoft.EntityFrameworkCore;
using PartyGames.Api.Data.Ef;
#endif

namespace PartyGames.Api.Data;

/// <summary>
/// Chooses the storage behind the repositories from configuration:
/// "Sqlite" (local file), "Postgres" (Aiven in production) or "InMemory" (demo, lost on restart).
/// </summary>
public static class StorageSetup
{
    public static IServiceCollection AddPartyGamesStorage(this IServiceCollection services, IConfiguration config)
    {
        var provider = config["Storage:Provider"] ?? "Sqlite";
        var connection = config["Storage:ConnectionString"] ?? "";

        if (provider.Equals("InMemory", StringComparison.OrdinalIgnoreCase))
        {
            services.AddSingleton<IContentRepository, InMemoryContentRepository>();
            services.AddSingleton<IUsageRepository, InMemoryUsageRepository>();
            services.AddSingleton<ICustomPackRepository, InMemoryCustomPackRepository>();
            services.AddSingleton<IStorageSchema, NoSchema>();
            return services;
        }

#if OFFLINE_BUILD
        throw new InvalidOperationException(
            $"Storage provider '{provider}' needs EF Core, which this offline build leaves out. Use Storage__Provider=InMemory.");
#else
        services.AddDbContext<AppDbContext>(options =>
        {
            if (provider.Equals("Postgres", StringComparison.OrdinalIgnoreCase))
                options.UseNpgsql(ToNpgsql(connection));
            else if (provider.Equals("Sqlite", StringComparison.OrdinalIgnoreCase))
                options.UseSqlite(connection);
            else
                throw new InvalidOperationException($"Unknown Storage:Provider '{provider}'. Use Sqlite, Postgres or InMemory.");
        });
        services.AddScoped<IContentRepository, EfContentRepository>();
        services.AddScoped<IUsageRepository, EfUsageRepository>();
        services.AddScoped<ICustomPackRepository, EfCustomPackRepository>();
        services.AddScoped<IStorageSchema, EfStorageSchema>();
        return services;
#endif
    }

    /// <summary>
    /// Hosts such as Aiven and Neon hand out a URI (postgres://user:pass@host:port/db?sslmode=require),
    /// but Npgsql only reads "Host=...;Username=..." strings. Converts the URI form; anything else passes through.
    /// </summary>
    public static string ToNpgsql(string connection)
    {
        if (!connection.StartsWith("postgres://", StringComparison.OrdinalIgnoreCase) &&
            !connection.StartsWith("postgresql://", StringComparison.OrdinalIgnoreCase))
            return connection;

        var uri = new Uri(connection);
        var userInfo = uri.UserInfo.Split(':', 2);
        var user = Uri.UnescapeDataString(userInfo[0]);
        var password = userInfo.Length > 1 ? Uri.UnescapeDataString(userInfo[1]) : "";
        var database = uri.AbsolutePath.Trim('/');
        var port = uri.Port > 0 ? uri.Port : 5432;
        return $"Host={uri.Host};Port={port};Database={database};Username={user};Password={password};SSL Mode=Require;Trust Server Certificate=true";
    }

    /// <summary>Creates the schema if needed, then seeds the launch content when the store is empty.</summary>
    public static async Task InitializeStorageAsync(this WebApplication app)
    {
        using var scope = app.Services.CreateScope();
        var services = scope.ServiceProvider;
        var logger = services.GetRequiredService<ILoggerFactory>().CreateLogger("Storage");
        await services.GetRequiredService<IStorageSchema>().EnsureCreatedAsync();

        var content = services.GetRequiredService<IContentRepository>();
        var config = services.GetRequiredService<IConfiguration>();
        if (await content.GetContentVersionAsync() > 0 || !config.GetValue("Content:SeedOnStartup", true))
            return;

        var path = config["Content:Path"] ?? "content";
        if (!Path.IsPathRooted(path)) path = Path.GetFullPath(Path.Combine(app.Environment.ContentRootPath, path));
        if (!Directory.Exists(path))
        {
            logger.LogWarning("No content folder at {Path}; starting with an empty store.", path);
            return;
        }

        var pack = ContentPackLoader.LoadFromDirectory(path);
        var result = await services.GetRequiredService<ContentImportService>().ImportAsync(pack);
        logger.LogInformation("Seeded content version {Version}: {Added} items from {Path}.", result.ContentVersion, result.Added, path);
    }
}

/// <summary>Creates the database schema for the chosen provider.</summary>
public interface IStorageSchema
{
    Task EnsureCreatedAsync();
}

public class NoSchema : IStorageSchema
{
    public Task EnsureCreatedAsync() => Task.CompletedTask;
}
