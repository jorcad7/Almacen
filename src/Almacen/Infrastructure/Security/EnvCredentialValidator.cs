using System.Security.Cryptography;
using System.Text;
using Almacen.Application.Interfaces;

namespace Almacen.Infrastructure.Security;

public class EnvCredentialValidator : ICredentialValidator
{
    private readonly string _user;
    private readonly string _password;

    public EnvCredentialValidator(IConfiguration config)
    {
        _user = config["AUTH_USER"] ?? throw new InvalidOperationException("Falta la variable AUTH_USER");
        _password = config["AUTH_PASSWORD"] ?? throw new InvalidOperationException("Falta la variable AUTH_PASSWORD");
    }

    public Task<bool> ValidateAsync(string username, string password, CancellationToken ct = default)
        => Task.FromResult(Same(username, _user) & Same(password, _password));

    private static bool Same(string a, string b)
        => CryptographicOperations.FixedTimeEquals(Encoding.UTF8.GetBytes(a), Encoding.UTF8.GetBytes(b));
}