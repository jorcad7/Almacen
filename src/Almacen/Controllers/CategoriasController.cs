using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using Almacen.Application.Dtos;
using Almacen.Application.Interfaces;
namespace Almacen.Controllers;

[ApiController]
//[Authorize]
[Route("api/categorias")]
public class CategoriasController : ControllerBase
{
    private readonly ICategoriasService _service;
    public CategoriasController(ICategoriasService service) => _service = service;

    [HttpGet]
    public async Task<ActionResult<List<CategoriasDto>>> GetAll(CancellationToken ct = default)
        => await _service.GetAllAsync(ct);

    [HttpGet("lookup")]
    public async Task<ActionResult<List<LookupDto>>> Lookup(CancellationToken ct = default)
        => await _service.LookupAsync(ct);

    [HttpGet("{id:int}")]
    public async Task<ActionResult<CategoriasDto>> GetById(int id, CancellationToken ct = default)
    {
        var item = await _service.GetByIdAsync(id, ct);
        if (item is null) return NotFound();
        return item;
    }

    [HttpPost]
    public async Task<ActionResult<CategoriasDto>> Create(CategoriasDto dto, CancellationToken ct = default)
    {
        var created = await _service.CreateAsync(dto, ct);
        return CreatedAtAction(nameof(GetById), new { id = created.Id }, created);
    }

    [HttpPut("{id:int}")]
    public async Task<ActionResult<CategoriasDto>> Update(int id, CategoriasDto dto, CancellationToken ct = default)
    {
        var updated = await _service.UpdateAsync(id, dto, ct);
        if (updated is null) return NotFound();
        return updated;
    }

    [HttpDelete("{id:int}")]
    public async Task<IActionResult> Delete(int id, CancellationToken ct = default)
        => await _service.DeleteAsync(id, ct) ? NoContent() : NotFound();
}
