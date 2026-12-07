using Almacen.Application.Dtos;
using Almacen.Application.Interfaces;
using Almacen.Domain.Entities;
namespace Almacen.Application.Services;

public class CategoriasService : ICategoriasService
{
    private readonly IRepository<Categorias> _repository;
    public CategoriasService(IRepository<Categorias> repository) => _repository = repository;

    public async Task<List<CategoriasDto>> GetAllAsync(CancellationToken ct = default)
    {
        var items = await _repository.GetAllAsync(null, ct);
        return items.OrderBy(x => x.Id).Select(ToDto).ToList();
    }

    public async Task<CategoriasDto?> GetByIdAsync(int id, CancellationToken ct = default)
    {
        var e = await _repository.GetByIdAsync(id, ct);
        return e is null ? null : ToDto(e);
    }

    public async Task<CategoriasDto> CreateAsync(CategoriasDto dto, CancellationToken ct = default)
    {
        var e = new Categorias();
        Apply(e, dto);
        await _repository.AddAsync(e, ct);
        return ToDto(e);
    }

    public async Task<CategoriasDto?> UpdateAsync(int id, CategoriasDto dto, CancellationToken ct = default)
    {
        var e = await _repository.GetByIdAsync(id, ct);
        if (e is null) return null;
        Apply(e, dto);
        await _repository.UpdateAsync(e, ct);
        return ToDto(e);
    }

    public async Task<bool> DeleteAsync(int id, CancellationToken ct = default)
    {
        var e = await _repository.GetByIdAsync(id, ct);
        if (e is null) return false;
        await _repository.DeleteAsync(e, ct);
        return true;
    }

    public async Task<List<LookupDto>> LookupAsync(CancellationToken ct = default)
    {
        var items = await _repository.GetAllAsync(null, ct);
        return items.OrderBy(x => x.Nombre).Select(x => new LookupDto(x.Id, x.Nombre)).ToList();
    }

    private static void Apply(Categorias e, CategoriasDto d) => e.Nombre = d.Nombre.Trim();
    private static CategoriasDto ToDto(Categorias e) => new() { Id = e.Id, Nombre = e.Nombre };
}

