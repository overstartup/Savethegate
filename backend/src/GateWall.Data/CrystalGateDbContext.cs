using Microsoft.EntityFrameworkCore;

namespace GateWall.Data;

public class GateWallDbContext(DbContextOptions<GateWallDbContext> options) : DbContext(options)
{
    public DbSet<Player> Players => Set<Player>();
    public DbSet<ScoreEntry> Scores => Set<ScoreEntry>();
    public DbSet<ProcessedReceipt> ProcessedReceipts => Set<ProcessedReceipt>();
    public DbSet<InviteClaim> InviteClaims => Set<InviteClaim>();
    public DbSet<ChallengeScore> ChallengeScores => Set<ChallengeScore>();

    protected override void OnModelCreating(ModelBuilder modelBuilder)
    {
        // MySQL can't put a unique/plain index on an unbounded TEXT column
        // without an explicit key-length prefix, so every indexed string
        // column needs a MaxLength (this was a no-op under the old SQLite
        // provider, which has no such restriction).
        modelBuilder.Entity<Player>()
            .Property(p => p.DeviceId)
            .HasMaxLength(255);

        modelBuilder.Entity<Player>()
            .Property(p => p.RecoveryCode)
            .HasMaxLength(64);

        modelBuilder.Entity<ProcessedReceipt>()
            .Property(r => r.TransactionId)
            .HasMaxLength(255);

        modelBuilder.Entity<Player>()
            .HasIndex(p => p.DeviceId)
            .IsUnique();

        modelBuilder.Entity<Player>()
            .HasIndex(p => p.RecoveryCode)
            .IsUnique();

        modelBuilder.Entity<ScoreEntry>()
            .HasOne(s => s.Player)
            .WithMany(p => p.Scores)
            .HasForeignKey(s => s.PlayerId)
            .OnDelete(DeleteBehavior.Cascade);

        modelBuilder.Entity<ScoreEntry>()
            .HasIndex(s => s.Score);

        modelBuilder.Entity<ProcessedReceipt>()
            .HasIndex(r => r.TransactionId)
            .IsUnique();

        modelBuilder.Entity<InviteClaim>()
            .HasIndex(c => c.InviteeId)
            .IsUnique();

        modelBuilder.Entity<InviteClaim>()
            .HasIndex(c => c.InviterId);

        modelBuilder.Entity<ChallengeScore>()
            .Property(c => c.Day)
            .HasMaxLength(10);

        modelBuilder.Entity<ChallengeScore>()
            .HasOne(c => c.Player)
            .WithMany()
            .HasForeignKey(c => c.PlayerId)
            .OnDelete(DeleteBehavior.Cascade);

        modelBuilder.Entity<ChallengeScore>()
            .HasIndex(c => new { c.Day, c.Score });
    }
}
