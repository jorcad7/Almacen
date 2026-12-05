using Almacen.Application.Dtos;
using Almacen.Application.Interfaces;

namespace Almacen.Application.Services;

public class AuthService : IAuthService
{
    private readonly ICredentialValidator _credentials;
    private readonly ITokenService _tokens;

    public AuthService(ICredentialValidator credentials, ITokenService tokens)
    {
        _credentials = credentials;
        _tokens = tokens;
    }

    public async Task<LoginResponse?> LoginAsync(LoginRequest request, CancellationToken ct = default)
    {
        if (!await _credentials.ValidateAsync(request.Username, request.Password, ct)) return null;
        var (token, expires) = _tokens.Create(request.Username);
        return new LoginResponse(token, expires, request.Username);
    }
}