namespace PartyGames.Api.Models;

/// <summary>Formatting rules for one country: currency, number style and units.</summary>
public class Region
{
    public string Code { get; set; } = "";
    public string Name { get; set; } = "";
    public string CurrencySymbol { get; set; } = "";
    public string CurrencyCode { get; set; } = "";
    /// <summary>"lakh" (1,00,000 and crore) or "western" (100,000 and K/M/B).</summary>
    public string NumberStyle { get; set; } = "western";
    /// <summary>"metric" (kg) or "imperial" (lb).</summary>
    public string UnitSystem { get; set; } = "metric";
    public string DefaultLocale { get; set; } = "en";
}
