using BuildingManagement.Services;
using Xunit;

namespace BuildingManagement.Tests;

/// <summary>Receipts print the amount in words, so the Indian lakh/crore grouping matters.</summary>
public class AmountInWordsTests
{
    [Theory]
    [InlineData(0, "Zero Rupees Only")]
    [InlineData(1, "One Rupees Only")]
    [InlineData(15, "Fifteen Rupees Only")]
    [InlineData(90, "Ninety Rupees Only")]
    [InlineData(105, "One Hundred Five Rupees Only")]
    [InlineData(500, "Five Hundred Rupees Only")]
    [InlineData(12000, "Twelve Thousand Rupees Only")]
    [InlineData(13500, "Thirteen Thousand Five Hundred Rupees Only")]
    [InlineData(100000, "One Lakh Rupees Only")]
    [InlineData(1250000, "Twelve Lakh Fifty Thousand Rupees Only")]
    [InlineData(10000000, "One Crore Rupees Only")]
    [InlineData(1500000000, "One Hundred Fifty Crore Rupees Only")]
    public void Whole_rupees_use_lakh_and_crore_groups(decimal amount, string expected)
    {
        Assert.Equal(expected, AmountInWords.Rupees(amount));
    }

    [Fact]
    public void Paise_are_spelled_out_when_present()
    {
        Assert.Equal("Twelve Thousand Five Hundred Rupees and Fifty Paise Only",
            AmountInWords.Rupees(12500.50m));
    }

    [Fact]
    public void Paise_that_round_up_to_a_full_rupee_do_not_produce_hundred_paise()
    {
        Assert.Equal("One Hundred Rupees Only", AmountInWords.Rupees(99.999m));
    }

    [Fact]
    public void A_negative_amount_is_marked_as_such()
    {
        Assert.StartsWith("Minus ", AmountInWords.Rupees(-500m));
    }
}
