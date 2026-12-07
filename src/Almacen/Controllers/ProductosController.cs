using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using Almacen.Application.Dtos;
using Almacen.Application.Interfaces;
namespace Almacen.Controllers;

[ApiController]
//[Authorize]
[Route("api/productos")]
public class ProductosController : ControllerBase
{
    private readonly IProductosService _service;
    public ProductosController(IProductosService service) => _service = service;

    [HttpGet]
    public async Task<ActionResult<List<ProductosDto>>> GetAll([FromQuery] int? CategoriaId = null, CancellationToken ct = default)
        => await _service.GetAllAsync(ct);

    [HttpGet("{id:int}")]
    public async Task<ActionResult<ProductosDto>> GetById(int id, CancellationToken ct = default)
    {
        var item = await _service.GetByIdAsync(id, ct);
        if (item is null) return NotFound();
        return item;
    }

    [HttpPost]
    public async Task<ActionResult<ProductosDto>> Create(ProductosDto dto, CancellationToken ct = default)
    {
        var created = await _service.CreateAsync(dto, ct);
        return CreatedAtAction(nameof(GetById), new { id = created.Id }, created);
    }

    [HttpPut("{id:int}")]
    public async Task<ActionResult<ProductosDto>> Update(int id, ProductosDto dto, CancellationToken ct = default)
    {
        var updated = await _service.UpdateAsync(id, dto, ct);
        if (updated is null) return NotFound();
        return updated;
    }

    [HttpDelete("{id:int}")]
    public async Task<IActionResult> Delete(int id, CancellationToken ct = default)
        => await _service.DeleteAsync(id, ct) ? NoContent() : NotFound();
}

