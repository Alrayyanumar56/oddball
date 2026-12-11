using Microsoft.EntityFrameworkCore;
using PartyGames.Api.Models;

namespace PartyGames.Api.Data.Ef;

/// <summary>EF Core database for the API. Works with SQLite locally and PostgreSQL in production.</summary>
public class AppDbContext(DbContextOptions<AppDbContext> options) : DbContext(options)
{
    public DbSet<Region> Regions => Set<Region>();
    public DbSet<Deck> Decks => Set<Deck>();
    public DbSet<ContentItem> ContentItems => Set<ContentItem>();
    public DbSet<WordPair> WordPairs => Set<WordPair>();
    public DbSet<Phrase> Phrases => Set<Phrase>();
    public DbSet<Prompt> Prompts => Set<Prompt>();
    public DbSet<NumberTheme> NumberThemes => Set<NumberTheme>();
    public DbSet<ThemeRange> ThemeRanges => Set<ThemeRange>();
    public DbSet<ChaosValue> ChaosValues => Set<ChaosValue>();
    public DbSet<UsageEvent> UsageEvents => Set<UsageEvent>();
    public DbSet<ItemStat> ItemStats => Set<ItemStat>();
    public DbSet<CustomPack> CustomPacks => Set<CustomPack>();
    public DbSet<CustomPackItem> CustomPackItems => Set<CustomPackItem>();
    public DbSet<ContentState> ContentStates => Set<ContentState>();

    protected override void OnModelCreating(ModelBuilder model)
    {
        model.Entity<Region>(e =>
        {
            e.HasKey(r => r.Code);
            e.Property(r => r.Code).HasMaxLength(8);
        });

        model.Entity<Deck>(e =>
        {
            e.HasKey(d => d.Key);
            e.Property(d => d.Key).HasMaxLength(64);
        });

        model.Entity<ContentItem>(e =>
        {
            e.HasKey(i => i.Id);
            e.Property(i => i.Id).HasMaxLength(100);
            e.Property(i => i.Text).HasMaxLength(200);
            e.HasIndex(i => new { i.DeckKey, i.Version });
        });

        model.Entity<WordPair>(e =>
        {
            e.HasKey(p => p.Id);
            e.HasIndex(p => p.Version);
        });

        model.Entity<Phrase>(e =>
        {
            e.HasKey(p => p.Id);
            e.HasIndex(p => p.Version);
        });

        model.Entity<Prompt>(e =>
        {
            e.HasKey(p => p.Id);
            e.HasIndex(p => p.Version);
        });

        model.Entity<NumberTheme>(e =>
        {
            e.HasKey(t => t.Key);
            e.HasMany(t => t.Ranges).WithOne().HasForeignKey(r => r.ThemeKey).OnDelete(DeleteBehavior.Cascade);
            e.HasMany(t => t.Chaos).WithOne().HasForeignKey(c => c.ThemeKey).OnDelete(DeleteBehavior.Cascade);
        });
        model.Entity<ThemeRange>().HasKey(r => r.Id);
        model.Entity<ChaosValue>().HasKey(c => c.Id);

        model.Entity<UsageEvent>(e =>
        {
            e.HasKey(x => x.Id);
            e.HasIndex(x => x.InstallId);
            e.HasIndex(x => x.ItemId);
        });
        model.Entity<ItemStat>().HasKey(s => s.ItemId);

        model.Entity<CustomPack>(e =>
        {
            e.HasKey(p => p.Id);
            e.Property(p => p.Name).HasMaxLength(40);
            e.HasIndex(p => p.ShareCode).IsUnique();
            e.HasIndex(p => p.OwnerInstallId);
            e.HasMany(p => p.Items).WithOne().HasForeignKey(i => i.PackId).OnDelete(DeleteBehavior.Cascade);
        });
        model.Entity<CustomPackItem>(e =>
        {
            e.HasKey(i => i.Id);
            e.Property(i => i.Text).HasMaxLength(30);
        });

        model.Entity<ContentState>().HasKey(s => s.Id);
    }
}

public class EfStorageSchema(AppDbContext db) : IStorageSchema
{
    // EnsureCreated builds the schema straight from the model above. Fine for this project's
    // size; a project with changing production data would switch to EF migrations.
    public Task EnsureCreatedAsync() => db.Database.EnsureCreatedAsync();
}
