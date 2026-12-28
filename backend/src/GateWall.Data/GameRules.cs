namespace GateWall.Data;

// Pure rules the API uses: no HTTP and no database, so tests can run them directly.
public static class GameRules
{
    const string Digits = "0123456789ABCDEFGHIJKLMNOPQRSTUVWXYZ";

    // A player's own writes must carry the device id the account was made with.
    // The id is not public (the public profile never shows it), so a stranger who
    // only knows a player id is refused instead of changing that player's data.
    public static bool OwnsDevice(Player p, string? deviceId) => !string.IsNullOrEmpty(deviceId) && p.DeviceId == deviceId;

    // Android build 6 and older never send a device id. They are let in until legacyUntil,
    // then refused. A wrong device id is always refused. No date means no exception.
    public static bool MayWrite(Player p, string? deviceId, DateTime now, DateTime? legacyUntil) =>
        string.IsNullOrEmpty(deviceId) ? now < legacyUntil : OwnsDevice(p, deviceId);

    // Invite codes are derived from the player id (no extra column): "G" +
    // base-36 of an offset multiple, so codes look random but decode exactly.
    // Must match inviteCode() in the game (systems/rewards.js).
    public static string InviteCode(int id)
    {
        long n = (long)id * 7919 + 12345;
        var s = "";
        do { s = Digits[(int)(n % 36)] + s; n /= 36; } while (n > 0);
        return "G" + s;
    }

    public static int? DecodeInviteCode(string? code)
    {
        if (string.IsNullOrWhiteSpace(code)) return null;
        code = code.Trim().ToUpperInvariant();
        if (!code.StartsWith('G') || code.Length < 2 || code.Length > 12) return null;
        long n = 0;
        foreach (var ch in code[1..])
        {
            var d = Digits.IndexOf(ch);
            if (d < 0) return null;
            n = n * 36 + d;
        }
        n -= 12345;
        if (n <= 0 || n % 7919 != 0) return null;
        return (int)(n / 7919);
    }

    // Limits are loose on purpose: they stop nonsense values, not every cheat.
    public static bool ScoreOk(int score, int stage) => score >= 0 && score <= 10_000_000 && stage >= 1 && stage <= 12;
}
