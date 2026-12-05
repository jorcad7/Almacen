namespace Almacen.Application.Dtos;

public record LoginResponse(string Token, DateTime ExpiresAtUtc, string Username);