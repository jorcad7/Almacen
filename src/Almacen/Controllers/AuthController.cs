using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using Almacen.Application.Dtos;
using Almacen.Application.Interfaces;

namespace Almacen.Controllers;

[ApiController]
[Route("api/auth")]
public class AuthController : ControllerBase
{
    private readonly IAuthService _service;

    public AuthController(IAuthService service) => _service = service;

    [HttpPost("login")]
    [AllowAnonymous]
    [ProducesResponseType(StatusCodes.Status401Unauthorized)]
    public async Task<ActionResult<LoginResponse>> Login(LoginRequest request, CancellationToken ct = default)
    {
        var response = await _service.LoginAsync(request, ct);
        if (response is null) return Unauthorized(new { message = "Usuario o clave incorrectos." });
        return response;
    }

    [HttpGet("me")]
    [Authorize]
    public IActionResult Me() => Ok(new { Username = User.Identity?.Name });
}