using GateWall.Data;
using Microsoft.AspNetCore.Authentication.Cookies;
using Microsoft.EntityFrameworkCore;
using Pomelo.EntityFrameworkCore.MySql.Infrastructure;
using Google.Apis.AndroidPublisher.v3;
using Google.Apis.Auth.OAuth2;
using Google.Apis.Services;
using System.Security.Cryptography;
using static GateWall.Data.GameRules;
using System.Text;
using System.Text.Json.Nodes;
var builder = WebApplication.CreateBuilder(args);

// Add services to the container.
builder.Services.AddRazorPages();
builder.Services.AddEndpointsApiExplorer();
builder.Services.AddSwaggerGen();
builder.Services.AddHttpClient();

// No fallback password: the app refuses to start without a configured connection string.
var connectionString = builder.Configuration.GetConnectionString("Default")
    ?? throw new InvalidOperationException("ConnectionStrings:Default is not set (use the ConnectionStrings__Default env var).");
builder.Services.AddDbContext<GateWallDbContext>(opt =>
    opt.UseMySql(connectionString, new MySqlServerVersion(new Version(8, 0, 36))));

// Permissive CORS for the game client
builder.Services.AddCors(opt =>
{
    opt.AddDefaultPolicy(policy => policy.AllowAnyOrigin().AllowAnyMethod().AllowAnyHeader());
});

// Minimal cookie-auth login gate for the Admin panel
builder.Services.AddAuthentication(CookieAuthenticationDefaults.AuthenticationScheme)
    .AddCookie(options =>
    {
        options.LoginPath = "/Login";
        options.AccessDeniedPath = "/Login";
        options.ExpireTimeSpan = TimeSpan.FromHours(8);
    });
builder.Services.AddAuthorization(options =>
{
    options.FallbackPolicy = options.DefaultPolicy; // require auth everywhere except pages marked [AllowAnonymous]
});

var app = builder.Build();

using (var scope = app.Services.CreateScope())
{
    var db = scope.ServiceProvider.GetRequiredService<GateWallDbContext>();
    // No EF migration history for the MySQL provider yet (backend moved off
    // SQLite for the Coolify/shared-MySQL deploy) — EnsureCreated builds the
    // schema straight from the current model.
    db.Database.EnsureCreated();
    // EnsureCreated doesn't add tables to an existing database, so tables
    // added after the first deploy are created here (no-op once they exist).
    db.Database.ExecuteSqlRaw(@"CREATE TABLE IF NOT EXISTS InviteClaims (
        Id int NOT NULL AUTO_INCREMENT PRIMARY KEY,
        InviterId int NOT NULL,
        InviteeId int NOT NULL,
        InviterPaid tinyint(1) NOT NULL DEFAULT 0,
        CreatedAt datetime(6) NOT NULL,
        UNIQUE KEY IX_InviteClaims_InviteeId (InviteeId),
        KEY IX_InviteClaims_InviterId (InviterId))");
    db.Database.ExecuteSqlRaw(@"CREATE TABLE IF NOT EXISTS ChallengeScores (
        Id int NOT NULL AUTO_INCREMENT PRIMARY KEY,
        PlayerId int NOT NULL,
        Day varchar(10) NOT NULL,
        Score int NOT NULL,
        CreatedAt datetime(6) NOT NULL,
        KEY IX_ChallengeScores_Day_Score (Day, Score),
        KEY IX_ChallengeScores_PlayerId (PlayerId),
        CONSTRAINT FK_ChallengeScores_Players_PlayerId FOREIGN KEY (PlayerId) REFERENCES Players (Id) ON DELETE CASCADE)");
}

// Configure the HTTP request pipeline.
if (app.Environment.IsDevelopment())
{
    app.UseSwagger();
    app.UseSwaggerUI();
}
else
{
    app.UseExceptionHandler("/Error");
    app.UseHsts();
}

app.UseCors();
app.UseStaticFiles(new StaticFileOptions
{
    ServeUnknownFileTypes = true
});

app.UseRouting();

app.UseAuthentication();
app.UseAuthorization();

app.MapRazorPages();

// ---- API Helpers --------------------------------------------------------
static PlayerDto ToDto(Player p) => new(p.Id, p.Name, p.Email, p.RecoveryCode, p.Coins, p.PowerLevel, p.SpeedLevel, p.FireRateLevel, p.CurrentStage, p.Stickers, p.AdsRemoved);

// For callers that did not prove they own the account: no recovery code, no email.
static PlayerDto ToSafeDto(Player p) => ToDto(p) with { RecoveryCode = "", Email = null };

var legacyUntil = app.Configuration.GetValue<DateTime?>("LegacyClients:AllowUntil");
bool CanWrite(Player p, string? deviceId) => MayWrite(p, deviceId, DateTime.UtcNow, legacyUntil);

static string GenerateRecoveryCode()
{
    const string chars = "ABCDEFGHJKMNPQRSTUVWXYZ23456789";
    var buf = new char[8];
    for (var i = 0; i < buf.Length; i++) buf[i] = chars[Random.Shared.Next(chars.Length)];
    return $"{new string(buf, 0, 4)}-{new string(buf, 4, 4)}";
}

static async Task<string> GenerateUniqueRecoveryCode(GateWallDbContext db)
{
    string code;
    do { code = GenerateRecoveryCode(); }
    while (await db.Players.AnyAsync(p => p.RecoveryCode == code));
    return code;
}

// ---- Player registration / sync (API Endpoints) -------------------------
app.MapPost("/api/players/register", async (RegisterRequest req, GateWallDbContext db) =>
{
    if (string.IsNullOrWhiteSpace(req.DeviceId)) return Results.BadRequest("DeviceId is required.");

    var player = await db.Players.FirstOrDefaultAsync(p => p.DeviceId == req.DeviceId);
    if (player is null)
    {
        player = new Player
        {
            DeviceId = req.DeviceId,
            Name = string.IsNullOrWhiteSpace(req.Name) ? "Guardian" : req.Name!.Trim().Substring(0, Math.Min(14, req.Name!.Trim().Length)),
            Email = string.IsNullOrWhiteSpace(req.Email) ? null : req.Email!.Trim(),
            RecoveryCode = await GenerateUniqueRecoveryCode(db),
        };
        db.Players.Add(player);
    }
    else
    {
        player.LastSeenAt = DateTime.UtcNow;
        if (!string.IsNullOrWhiteSpace(req.Name)) player.Name = req.Name!.Trim().Substring(0, Math.Min(14, req.Name!.Trim().Length));
        if (!string.IsNullOrWhiteSpace(req.Email)) player.Email = req.Email!.Trim();
    }
    await db.SaveChangesAsync();
    return Results.Ok(ToDto(player));
})
.WithName("RegisterPlayer")
.AllowAnonymous()
.WithOpenApi();

app.MapPut("/api/players/{id:int}/sync", async (int id, SyncRequest req, GateWallDbContext db) =>
{
    var player = await db.Players.FindAsync(id);
    if (player is null) return Results.NotFound();
    if (player.IsBanned) return Results.Forbid();
    if (!CanWrite(player, req.DeviceId)) return Results.StatusCode(StatusCodes.Status403Forbidden);

    if (!string.IsNullOrWhiteSpace(req.Name)) player.Name = req.Name!.Trim().Substring(0, Math.Min(14, req.Name!.Trim().Length));
    if (req.Email is not null) player.Email = string.IsNullOrWhiteSpace(req.Email) ? null : req.Email.Trim();
    if (req.Coins is int c) player.Coins = c;
    if (req.PowerLevel is int pl) player.PowerLevel = pl;
    if (req.SpeedLevel is int sl) player.SpeedLevel = sl;
    if (req.FireRateLevel is int fl) player.FireRateLevel = fl;
    if (req.CurrentStage is int st) player.CurrentStage = Math.Max(1, st);
    if (req.Stickers is not null) player.Stickers = req.Stickers;
    player.LastSeenAt = DateTime.UtcNow;

    await db.SaveChangesAsync();
    return Results.Ok(OwnsDevice(player, req.DeviceId) ? ToDto(player) : ToSafeDto(player));
})
.WithName("SyncPlayer")
.AllowAnonymous()
.WithOpenApi();

app.MapGet("/api/players/{id:int}", async (int id, GateWallDbContext db) =>
{
    // Public view: never the recovery code, email or device id.
    var player = await db.Players.FindAsync(id);
    if (player is null) return Results.NotFound();

    var bestScore = await db.Scores.Where(s => s.PlayerId == id)
        .OrderByDescending(s => s.Score)
        .Select(s => (int?)s.Score)
        .FirstOrDefaultAsync() ?? 0;

    return Results.Ok(new PublicProfileDto(player.Id, player.Name, bestScore, player.IsBanned));
})
.WithName("GetPlayer")
.AllowAnonymous()
.WithOpenApi();

app.MapPost("/api/players/recover", async (RecoverRequest req, GateWallDbContext db) =>
{
    if (string.IsNullOrWhiteSpace(req.RecoveryCode)) return Results.BadRequest("RecoveryCode is required.");
    if (string.IsNullOrWhiteSpace(req.DeviceId)) return Results.BadRequest("DeviceId is required.");

    var code = req.RecoveryCode!.Trim().ToUpperInvariant();
    var player = await db.Players.FirstOrDefaultAsync(p => p.RecoveryCode == code);
    if (player is null) return Results.NotFound("No account found for that recovery code.");
    if (player.IsBanned) return Results.Forbid();

    var existingOnDevice = await db.Players.FirstOrDefaultAsync(p => p.DeviceId == req.DeviceId && p.Id != player.Id);
    if (existingOnDevice is not null)
    {
        // Keep the coins this phone earned on its old account; the rest of that account goes.
        player.Coins += existingOnDevice.Coins;
        db.Players.Remove(existingOnDevice);
    }

    player.DeviceId = req.DeviceId;
    player.LastSeenAt = DateTime.UtcNow;
    await db.SaveChangesAsync();
    return Results.Ok(ToDto(player));
})
.WithName("RecoverPlayer")
.AllowAnonymous()
.WithOpenApi();

// ---- Store / In-App Purchases ----------------------------------------
app.MapPost("/api/store/verify", async (StoreVerificationRequest req, GateWallDbContext db, ILogger<Program> logger, IConfiguration config, IHttpClientFactory httpClientFactory) =>
{
    var player = await db.Players.FindAsync(req.PlayerId);
    if (player is null) return Results.NotFound("Unknown PlayerId");
    if (player.IsBanned) return Results.Forbid();

    // The store's own purchase id is the replay key. The client's TransactionId
    // is never used for this: a new value on an old receipt must not pay again.
    string? storeId = null;
    bool isValid = false;
    var requireRealVerification = config.GetValue<bool>("Store:RequireRealVerification", true);

    if (requireRealVerification)
    {
        if (req.Platform == "apple")
        {
            var secret = config["Store:AppleSharedSecret"];
            if (string.IsNullOrEmpty(secret)) return Results.StatusCode(500);

            var client = httpClientFactory.CreateClient();
            // Apple's field name is hyphenated, so it can't be an anonymous-type property.
            var payload = new Dictionary<string, string> { ["receipt-data"] = req.ReceiptToken, ["password"] = secret };
            // Production only. A sandbox receipt answers 21007 here and is refused.
            var response = await client.PostAsJsonAsync("https://buy.itunes.apple.com/verifyReceipt", payload);
            var json = await response.Content.ReadFromJsonAsync<JsonNode>();

            if (json?["status"]?.GetValue<int>() != 0)
            {
                logger.LogWarning("Apple verify failed. Status: {Status}", json?["status"]?.ToJsonString());
                return Results.BadRequest("Verification failed.");
            }

            // The receipt must be for this app and must contain this product.
            var receipt = json?["receipt"];
            if (receipt?["bundle_id"]?.GetValue<string>() != StorePacks.BundleId) return Results.BadRequest("Verification failed.");
            var ids = (receipt?["in_app"]?.AsArray() ?? new JsonArray())
                .Where(i => i?["product_id"]?.GetValue<string>() == req.ProductId)
                .Select(i => i?["transaction_id"]?.GetValue<string>())
                .OfType<string>()
                .ToList();
            // Prefer a purchase that is not paid yet. A restored one is matched below.
            var paid = await db.ProcessedReceipts.Where(r => ids.Contains(r.TransactionId)).Select(r => r.TransactionId).ToListAsync();
            storeId = ids.FirstOrDefault(id => !paid.Contains(id)) ?? ids.FirstOrDefault();
            if (storeId is null) return Results.BadRequest("Verification failed.");
            isValid = true;
        }
        else if (req.Platform == "google")
        {
            var packageName = config["Store:GooglePlay:PackageName"];
            // Whole service-account key JSON (same env var as Solvino:
            // GooglePlay__ServiceAccountJson), or the older email + PrivateKey pair.
            var keyJson = config["GooglePlay:ServiceAccountJson"] ?? config["Store:GooglePlay:ServiceAccountJson"];
            var email = config["Store:GooglePlay:ServiceAccountEmail"];
            var privateKey = config["Store:GooglePlay:PrivateKey"];
            if (string.IsNullOrEmpty(packageName)) return Results.StatusCode(500);

            Google.Apis.Http.IConfigurableHttpClientInitializer credential;
            if (!string.IsNullOrWhiteSpace(keyJson))
            {
                credential = CredentialFactory.FromJson<ServiceAccountCredential>(keyJson).ToGoogleCredential().CreateScoped(AndroidPublisherService.Scope.Androidpublisher);
            }
            else
            {
                if (string.IsNullOrEmpty(email) || string.IsNullOrEmpty(privateKey) || privateKey.Contains("..."))
                    return Results.StatusCode(500);
                credential = new ServiceAccountCredential(
                    new ServiceAccountCredential.Initializer(email)
                    {
                        Scopes = new[] { AndroidPublisherService.Scope.Androidpublisher }
                    }.FromPrivateKey(privateKey.Replace("\\n", "\n")));
            }

            var service = new AndroidPublisherService(new BaseClientService.Initializer
            {
                HttpClientInitializer = credential,
                ApplicationName = "SaveTheGate"
            });

            try
            {
                var request = service.Purchases.Products.Get(packageName, req.ProductId, req.ReceiptToken);
                var purchase = await request.ExecuteAsync();

                if (purchase.PurchaseState != 0) // 0 = Purchased
                {
                    logger.LogWarning("Google verify failed. State: {State}", purchase.PurchaseState);
                    return Results.BadRequest("Purchase not complete.");
                }
                // Google's purchase token is unique per purchase. Hashed to fit the key column.
                storeId = Convert.ToHexString(SHA256.HashData(Encoding.UTF8.GetBytes(req.ReceiptToken)));
                isValid = true;
            }
            catch (Exception ex)
            {
                logger.LogError(ex, "Google verify exception.");
                return Results.BadRequest("Verification failed.");
            }
        }
        else
        {
            return Results.BadRequest("Unknown platform");
        }
    }
    else
    {
        // Development only (Store:RequireRealVerification=false): nothing is checked.
        logger.LogInformation("Mocking successful verification for product {ProductId} on {Platform}.", req.ProductId, req.Platform);
        storeId = req.TransactionId;
        isValid = true;
    }

    if (!isValid || storeId is null) return Results.BadRequest("Invalid receipt.");

    // Replay protection: a store purchase pays once. A restored remove_ads
    // receipt re-confirms the entitlement for the player who bought it.
    var processed = await db.ProcessedReceipts.FirstOrDefaultAsync(r => r.TransactionId == storeId);
    if (processed is not null)
    {
        if (req.ProductId == "remove_ads" && processed.PlayerId == req.PlayerId)
        {
            player.AdsRemoved = true;
            await db.SaveChangesAsync();
            return Results.Ok(ToSafeDto(player));
        }
        return Results.Conflict("Transaction already processed.");
    }

    // Apply the purchase. Coins per pack are fixed here (must match game/src/data/shop.js),
    // not read from config, so a stale server setting can't pay the wrong amount.
    if (req.ProductId == "remove_ads")
    {
        player.AdsRemoved = true;
    }
    else if (req.ProductId.StartsWith("coins_"))
    {
        var amount = StorePacks.Coins.GetValueOrDefault(req.ProductId);
        if (amount <= 0) return Results.BadRequest("Unknown product.");
        player.Coins += amount;
    }
    else
    {
        return Results.BadRequest("Unknown product.");
    }

    db.ProcessedReceipts.Add(new ProcessedReceipt
    {
        TransactionId = storeId,
        Platform = req.Platform,
        PlayerId = req.PlayerId
    });

    try
    {
        await db.SaveChangesAsync();
    }
    catch (DbUpdateException)
    {
        // Two requests for the same purchase raced. The unique key let only one through.
        return Results.Conflict("Transaction already processed.");
    }
    return Results.Ok(ToSafeDto(player));
})
.WithName("VerifyStoreReceipt")
.AllowAnonymous()
.WithOpenApi();


// ---- Invite friends ---------------------------------------------------
// A new player enters a friend's code: they're paid at once, and the
// friend collects their reward the next time they open the Rewards page.
app.MapGet("/api/invite/{id:int}", async (int id, GateWallDbContext db) =>
{
    var player = await db.Players.FindAsync(id);
    if (player is null) return Results.NotFound();
    var friends = await db.InviteClaims.CountAsync(c => c.InviterId == id);
    var unpaid = await db.InviteClaims.CountAsync(c => c.InviterId == id && !c.InviterPaid);
    var invited = await db.InviteClaims.AnyAsync(c => c.InviteeId == id);
    return Results.Ok(new InviteInfo(InviteCode(id), friends, unpaid, invited));
})
.WithName("InviteInfo")
.AllowAnonymous()
.WithOpenApi();

app.MapPost("/api/invite/claim", async (InviteClaimRequest req, GateWallDbContext db, IConfiguration config) =>
{
    var player = await db.Players.FindAsync(req.PlayerId);
    if (player is null || player.IsBanned || !CanWrite(player, req.DeviceId)) return Results.NotFound("Unknown player.");
    var inviterId = DecodeInviteCode(req.Code);
    if (inviterId is null || inviterId == player.Id) return Results.BadRequest("That code doesn't work.");
    var inviter = await db.Players.FindAsync(inviterId.Value);
    if (inviter is null || inviter.IsBanned) return Results.BadRequest("That code doesn't work.");
    if (await db.InviteClaims.AnyAsync(c => c.InviteeId == player.Id)) return Results.Conflict("You already used an invite code.");
    if (player.CreatedAt < DateTime.UtcNow.AddDays(-14)) return Results.BadRequest("Invite codes are for new players.");
    var maxPerInviter = config.GetValue<int?>("Invite:MaxFriends") ?? 30;
    if (await db.InviteClaims.CountAsync(c => c.InviterId == inviter.Id) >= maxPerInviter) return Results.BadRequest("That code is used up.");

    var coins = config.GetValue<int?>("Invite:FriendGets") ?? 500;
    db.InviteClaims.Add(new InviteClaim { InviterId = inviter.Id, InviteeId = player.Id });
    player.Coins += coins;
    try
    {
        await db.SaveChangesAsync();
    }
    catch (DbUpdateException)
    {
        // Two claims for the same invitee raced. The unique InviteeId let only one through.
        return Results.Conflict("You already used an invite code.");
    }
    return Results.Ok(new InviteGrant(coins, inviter.Name));
})
.WithName("ClaimInvite")
.AllowAnonymous()
.WithOpenApi();

app.MapPost("/api/invite/collect", async (InviteCollectRequest req, GateWallDbContext db, IConfiguration config) =>
{
    var player = await db.Players.FindAsync(req.PlayerId);
    if (player is null || player.IsBanned || !CanWrite(player, req.DeviceId)) return Results.NotFound();
    var each = config.GetValue<int?>("Invite:YouGet") ?? 1000;
    // Flip the unpaid claims in one statement; only the rows this call flipped are paid.
    var flipped = await db.InviteClaims
        .Where(c => c.InviterId == player.Id && !c.InviterPaid)
        .ExecuteUpdateAsync(s => s.SetProperty(c => c.InviterPaid, true));
    var coins = flipped * each;
    if (coins > 0)
        await db.Players.Where(p => p.Id == player.Id)
            .ExecuteUpdateAsync(s => s.SetProperty(p => p.Coins, p => p.Coins + coins));
    return Results.Ok(new InviteGrant(coins, null));
})
.WithName("CollectInviteRewards")
.AllowAnonymous()
.WithOpenApi();

// ---- Scores / leaderboard --------------------------------------------
app.MapPost("/api/scores", async (ScoreSubmission req, GateWallDbContext db) =>
{
    var player = await db.Players.FindAsync(req.PlayerId);
    if (player is null) return Results.NotFound("Unknown PlayerId — call /api/players/register first.");
    if (player.IsBanned) return Results.Forbid();
    if (!CanWrite(player, req.DeviceId)) return Results.StatusCode(StatusCodes.Status403Forbidden);
    if (!ScoreOk(req.Score, req.StageReached)) return Results.BadRequest("Bad score.");
    if (TooSoon(await db.Scores.Where(s => s.PlayerId == req.PlayerId).MaxAsync(s => (DateTime?)s.CreatedAt))) return Results.StatusCode(StatusCodes.Status429TooManyRequests);

    var entry = new ScoreEntry { PlayerId = req.PlayerId, Score = req.Score, StageReached = req.StageReached };
    db.Scores.Add(entry);
    await db.SaveChangesAsync();
    return Results.Created($"/api/scores/{entry.Id}", new { entry.Id, entry.PlayerId, entry.Score, entry.StageReached, entry.CreatedAt });
})
.WithName("SubmitScore")
.AllowAnonymous()
.WithOpenApi();

app.MapGet("/api/leaderboard/top", async (int count, GateWallDbContext db) =>
{
    var n = count <= 0 ? 20 : Math.Min(count, 100);

    // Best score per player, then the top n of those.
    var best = db.Scores
        .Where(s => s.Player != null && !s.Player.IsBanned && s.Player.Name.ToLower() != "admin")
        .GroupBy(s => s.PlayerId)
        .Select(g => new { PlayerId = g.Key, Score = g.Max(x => x.Score) });

    var top = await best
        .OrderByDescending(b => b.Score)
        .Take(n)
        .Join(db.Scores, b => new { b.PlayerId, b.Score }, s => new { s.PlayerId, s.Score }, (b, s) => s)
        .Include(s => s.Player)
        .ToListAsync();

    var rows = top
        .GroupBy(s => s.PlayerId)
        .Select(g => g.OrderBy(s => s.CreatedAt).First())
        .OrderByDescending(s => s.Score)
        .Select((s, i) => new LeaderboardRow(i + 1, s.Player!.Name, s.Score, s.StageReached, s.CreatedAt))
        .ToList();
    return Results.Ok(rows);
})
.WithName("GetTopLeaderboard")
.AllowAnonymous()
.WithOpenApi();

// ---- Daily Challenge -------------------------------------------------
// The day is the player's own calendar date (the rule of the day is picked
// from it on the client), so accept yesterday/today/tomorrow in UTC terms
// to cover every time zone, and nothing else.
static bool ChallengeDayOk(string? day)
{
    if (!DateOnly.TryParseExact(day, "yyyy-MM-dd", System.Globalization.CultureInfo.InvariantCulture, System.Globalization.DateTimeStyles.None, out var d)) return false;
    var today = DateOnly.FromDateTime(DateTime.UtcNow);
    return d >= today.AddDays(-1) && d <= today.AddDays(1);
}

app.MapPost("/api/challenge/score", async (ChallengeScoreSubmission req, GateWallDbContext db) =>
{
    if (!ChallengeDayOk(req.Day)) return Results.BadRequest("Bad day.");
    if (!ScoreOk(req.Score, 1)) return Results.BadRequest("Bad score.");
    var player = await db.Players.FindAsync(req.PlayerId);
    if (player is null) return Results.NotFound("Unknown PlayerId — call /api/players/register first.");
    if (player.IsBanned) return Results.Forbid();
    if (!CanWrite(player, req.DeviceId)) return Results.StatusCode(StatusCodes.Status403Forbidden);
    if (TooSoon(await db.ChallengeScores.Where(c => c.PlayerId == req.PlayerId).MaxAsync(c => (DateTime?)c.CreatedAt))) return Results.StatusCode(StatusCodes.Status429TooManyRequests);

    var entry = new ChallengeScore { PlayerId = req.PlayerId, Day = req.Day, Score = req.Score };
    db.ChallengeScores.Add(entry);
    await db.SaveChangesAsync();
    return Results.Created($"/api/challenge/score/{entry.Id}", new { entry.Id, entry.PlayerId, entry.Day, entry.Score, entry.CreatedAt });
})
.WithName("SubmitChallengeScore")
.AllowAnonymous()
.WithOpenApi();

app.MapGet("/api/challenge/top", async (string day, int? count, GateWallDbContext db) =>
{
    if (!ChallengeDayOk(day)) return Results.BadRequest("Bad day.");
    var n = count is null or <= 0 ? 10 : Math.Min(count.Value, 50);

    // Best score per player for the day, then the top n of those.
    var best = db.ChallengeScores
        .Where(c => c.Day == day && c.Player != null && !c.Player.IsBanned && c.Player.Name.ToLower() != "admin")
        .GroupBy(c => c.PlayerId)
        .Select(g => new { PlayerId = g.Key, Score = g.Max(x => x.Score) });

    var top = await best
        .OrderByDescending(b => b.Score)
        .Take(n)
        .Join(db.ChallengeScores.Where(c => c.Day == day), b => new { b.PlayerId, b.Score }, c => new { c.PlayerId, c.Score }, (b, c) => c)
        .Include(c => c.Player)
        .ToListAsync();

    var rows = top
        .GroupBy(c => c.PlayerId)
        .Select(g => g.OrderBy(c => c.CreatedAt).First())
        .OrderByDescending(c => c.Score)
        .Select((c, i) => new ChallengeRow(i + 1, c.PlayerId, c.Player!.Name, c.Score))
        .ToList();
    return Results.Ok(rows);
})
.WithName("GetChallengeTop")
.AllowAnonymous()
.WithOpenApi();

app.MapGet("/api/health", () => Results.Ok(new { status = "ok", time = DateTime.UtcNow }))
.WithName("HealthCheck")
.AllowAnonymous()
.WithOpenApi();

app.Run();

// One score per player and board every 10 seconds, so a script can't flood the table.
static bool TooSoon(DateTime? last) => DateTime.UtcNow - last < TimeSpan.FromSeconds(10);

// ---- DTOs -----------------------------------------------------------
record RegisterRequest(string DeviceId, string? Name, string? Email);
record PlayerDto(int Id, string Name, string? Email, string RecoveryCode, int Coins, int PowerLevel, int SpeedLevel, int FireRateLevel, int CurrentStage, string Stickers, bool AdsRemoved);
record PlayerProfileDto(PlayerDto Player, int BestScore, bool IsBanned);
record PublicProfileDto(int Id, string Name, int BestScore, bool IsBanned);
record SyncRequest(string? DeviceId, string? Name, string? Email, int? Coins, int? PowerLevel, int? SpeedLevel, int? FireRateLevel, int? CurrentStage, string? Stickers);
record RecoverRequest(string RecoveryCode, string DeviceId);
record ScoreSubmission(int PlayerId, string? DeviceId, int Score, int StageReached);
record LeaderboardRow(int Rank, string Name, int Score, int StageReached, DateTime CreatedAt);
record ChallengeScoreSubmission(int PlayerId, string? DeviceId, string Day, int Score);
record ChallengeRow(int Rank, int PlayerId, string Name, int Score);
record StoreVerificationRequest(int PlayerId, string Platform, string ProductId, string ReceiptToken, string TransactionId);
record InviteInfo(string Code, int Friends, int Unpaid, bool Invited);
record InviteClaimRequest(int PlayerId, string? DeviceId, string Code);
record InviteCollectRequest(int PlayerId, string? DeviceId);
record InviteGrant(int Coins, string? InviterName);

// Coins granted per store product (game/src/data/shop.js has the same table).
static class StorePacks
{
    public const string BundleId = "com.turtoo.gatewall";

    public static readonly Dictionary<string, int> Coins = new()
    {
        ["coins_small"] = 4000,   // $3.99
        ["coins_medium"] = 9000,  // $7.99
        ["coins_large"] = 20000,  // $15.99
    };
}
