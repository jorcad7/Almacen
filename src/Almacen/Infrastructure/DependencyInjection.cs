using Microsoft.EntityFrameworkCore;
using Npgsql;
using Almacen.Application.Interfaces;
using Almacen.Infrastructure.Data;
using Almacen.Infrastructure.Repositories;
using Almacen.Infrastructure.Security;

namespace Almacen.Infrastructure;

public static class DependencyInjection
{
    public static IServiceCollection AddInfrastructure(this IServiceCollection services, IConfiguration config)
    {
        var connectionString = new NpgsqlConnectionStringBuilder
        {
            Host = config["DB_HOST"] ?? "localhost",
            Port = int.TryParse(config["DB_PORT"], out var port) ? port : 5432,
            Database = config["DB_NAME"] ?? throw new InvalidOperationException("Falta la variable DB_NAME"),
            Username = config["DB_USER"] ?? throw new InvalidOperationException("Falta la variable DB_USER"),
            Password = config["DB_PASSWORD"] ?? throw new InvalidOperationException("Falta la variable DB_PASSWORD")
        }.ConnectionString;

        services.AddDbContext<AppDbContext>(options => options.UseNpgsql(connectionString));
        services.AddScoped(typeof(IRepository<>), typeof(Repository<>));

        services.AddSingleton(JwtOptions.FromConfiguration(config));
        services.AddScoped<ITokenService, JwtTokenService>();
        services.AddScoped<ICredentialValidator, EnvCredentialValidator>();
        return services;
    }

    public static async Task ApplyMigrationsAsync(this WebApplication app)
    {
        using var scope = app.Services.CreateScope();
        var db = scope.ServiceProvider.GetRequiredService<AppDbContext>();
        for (var attempt = 1; ; attempt++)
        {
            try { await db.Database.MigrateAsync(); return; }
            catch (NpgsqlException) when (attempt < 10) { await Task.Delay(TimeSpan.FromSeconds(2)); }
        }
    }
}