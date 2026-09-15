using System.Text;

namespace BuildingManagement.Services;

/// <summary>
/// Spells a rupee amount the way Indian receipts do — lakh and crore groupings,
/// always in English, because that is what a printed receipt is expected to carry
/// regardless of the UI language.
/// </summary>
public static class AmountInWords
{
    private static readonly string[] Ones =
    {
        "Zero", "One", "Two", "Three", "Four", "Five", "Six", "Seven", "Eight", "Nine",
        "Ten", "Eleven", "Twelve", "Thirteen", "Fourteen", "Fifteen", "Sixteen",
        "Seventeen", "Eighteen", "Nineteen"
    };

    private static readonly string[] Tens =
    {
        "", "", "Twenty", "Thirty", "Forty", "Fifty", "Sixty", "Seventy", "Eighty", "Ninety"
    };

    /// <summary>e.g. 12500.50 → "Twelve Thousand Five Hundred Rupees and Fifty Paise Only".</summary>
    public static string Rupees(decimal amount)
    {
        if (amount < 0)
        {
            return "Minus " + Rupees(-amount);
        }

        var rupees = decimal.Truncate(amount);
        var paise = (int)Math.Round((amount - rupees) * 100, MidpointRounding.AwayFromZero);

        // Rounding the paise can tip into the next rupee (e.g. 99.999).
        if (paise == 100)
        {
            rupees += 1;
            paise = 0;
        }

        var words = new StringBuilder(Convert((long)rupees));
        words.Append(" Rupees");

        if (paise > 0)
        {
            words.Append(" and ").Append(Convert(paise)).Append(" Paise");
        }

        return words.Append(" Only").ToString();
    }

    private static string Convert(long number)
    {
        if (number == 0) return Ones[0];

        var parts = new List<string>();

        Append(parts, ref number, 10_000_000, "Crore");
        Append(parts, ref number, 100_000, "Lakh");
        Append(parts, ref number, 1_000, "Thousand");
        Append(parts, ref number, 100, "Hundred");

        if (number > 0)
        {
            parts.Add(BelowHundred(number));
        }

        return string.Join(" ", parts);
    }

    private static void Append(List<string> parts, ref long number, long unit, string name)
    {
        var count = number / unit;
        if (count == 0) return;

        // Crore is the top group, so it can itself run past 99 (e.g. 150 Crore).
        parts.Add(unit == 10_000_000 ? Convert(count) : BelowHundred(count));
        parts.Add(name);
        number %= unit;
    }

    private static string BelowHundred(long number)
    {
        if (number < 20) return Ones[number];

        var tens = Tens[number / 10];
        var ones = number % 10;
        return ones == 0 ? tens : $"{tens} {Ones[ones]}";
    }
}
