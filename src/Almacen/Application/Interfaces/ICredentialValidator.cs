namespace Almacen.Application.Interfaces;

public interface ICredentialValidator
{
    Task<bool> ValidateAsync(string username, string password, CancellationToken ct = default);
}