namespace Almacen.Infrastructure.Security;

public class JwtOptions
{
    public string Key { get; set; } = string.Empty;
    public string Issuer { get; set; } = string.Empty;
    public string Audience { get; set; } = string.Empty;
    public int Minutes { get; set; } = 60;

    public static JwtOptions FromConfiguration(IConfiguration config)
    {
        var options = new JwtOptions
        {
            Key = config["JWT_KEY"] ?? throw new InvalidOperationException("Falta la variable JWT_KEY"),
            Issuer = config["JWT_ISSUER"] ?? "Almacen",
            Audience = config["JWT_AUDIENCE"] ?? "Almacen-clients",
            Minutes = int.TryParse(config["JWT_MINUTES"], out var minutes) ? minutes : 60
        };
        if (options.Key.Length < 32) throw new InvalidOperationException("JWT_KEY debe tener al menos 32 caracteres");
        return options;
    }
}