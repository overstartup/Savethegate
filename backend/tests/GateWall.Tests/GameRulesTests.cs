using GateWall.Data;
using Xunit;

namespace GateWall.Tests;

public class GameRulesTests
{
    [Fact]
    public void InviteCode_RoundTrips_ForEveryPlayerId()
    {
        for (var id = 1; id <= 5000; id++)
            Assert.Equal(id, GameRules.DecodeInviteCode(GameRules.InviteCode(id)));
    }

    [Theory]
    [InlineData(null)]
    [InlineData("")]
    [InlineData("   ")]
    [InlineData("X1234")]
    [InlineData("G!!!")]
    public void DecodeInviteCode_RejectsBadCodes(string? code) =>
        Assert.Null(GameRules.DecodeInviteCode(code));

    [Fact]
    public void OwnsDevice_OnlyForTheRegisteredDevice()
    {
        var player = new Player { DeviceId = "phone-1" };
        Assert.True(GameRules.OwnsDevice(player, "phone-1"));
        Assert.False(GameRules.OwnsDevice(player, "phone-2"));
        Assert.False(GameRules.OwnsDevice(player, null));
        Assert.False(GameRules.OwnsDevice(player, ""));
    }

    [Theory]
    [InlineData(0, 1, true)]
    [InlineData(10_000_000, 12, true)]
    [InlineData(-1, 1, false)]
    [InlineData(10_000_001, 1, false)]
    [InlineData(5, 0, false)]
    [InlineData(5, 13, false)]
    public void ScoreOk_KeepsScoresInRange(int score, int stage, bool expected) =>
        Assert.Equal(expected, GameRules.ScoreOk(score, stage));

    [Theory]
    [InlineData("phone-1", 1, true)]   // right device, after the cutoff
    [InlineData("phone-2", -1, false)] // wrong device, before the cutoff
    [InlineData(null, -1, true)]       // old app, before the cutoff
    [InlineData(null, 1, false)]       // old app, after the cutoff
    public void MayWrite_LetsOldAppsInOnlyUntilTheCutoff(string? deviceId, int daysAfter, bool expected)
    {
        var cutoff = new DateTime(2027, 3, 31);
        var player = new Player { DeviceId = "phone-1" };
        Assert.Equal(expected, GameRules.MayWrite(player, deviceId, cutoff.AddDays(daysAfter), cutoff));
    }

    [Fact]
    public void MayWrite_WithNoCutoff_RefusesMissingDevice() =>
        Assert.False(GameRules.MayWrite(new Player { DeviceId = "phone-1" }, null, DateTime.UtcNow, null));
}
