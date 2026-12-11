namespace PartyGames.Api.Models;

/// <summary>A Guess the Number theme: Money, Salary, Age or Weight.</summary>
public class NumberTheme
{
    public string Key { get; set; } = "";
    public string Name { get; set; } = "";
    /// <summary>"currency", "years" or "weight".</summary>
    public string UnitKind { get; set; } = "";
    /// <summary>"log" spreads values evenly across magnitudes; "linear" spreads them evenly.</summary>
    public string Scale { get; set; } = "linear";
    public string Reveal { get; set; } = "";
    public string Intro { get; set; } = "";
    public string? Period { get; set; }
    public long Version { get; set; }
    public List<ThemeRange> Ranges { get; set; } = [];
    public List<ChaosValue> Chaos { get; set; } = [];
}

/// <summary>Normal and wild value ranges for one theme in one region.</summary>
public class ThemeRange
{
    public int Id { get; set; }
    public string ThemeKey { get; set; } = "";
    public string Region { get; set; } = "INTL";
    public double Min { get; set; }
    public double Max { get; set; }
    public double WildMin { get; set; }
    public double WildMax { get; set; }
}

/// <summary>A curated absurd value with its flavour line ("Age 250: you are a jinn").</summary>
public class ChaosValue
{
    public string Id { get; set; } = "";
    public string ThemeKey { get; set; } = "";
    public double Value { get; set; }
    /// <summary>null = absolute value; "min" or "max" = multiply the region's range bound.</summary>
    public string? RelativeTo { get; set; }
    public string Flavour { get; set; } = "";
    public bool FamilySafe { get; set; } = true;
}
