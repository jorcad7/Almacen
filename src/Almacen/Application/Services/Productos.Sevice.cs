using Almacen.Application.Dtos;
using Almacen.Application.Exceptions;
using Almacen.Application.Interfaces;
using Almacen.Domain.Entities;
namespace Almacen.Application.Services;

public class ProductosService : IProductosService
{
    private readonly IRepository<Productos> _repository;
    public ProductosService(IRepository<Productos> repository) => _repository = repository;

    public async Task<List<ProductosDto>> GetAllAsync(int? categoriaId = null, CancellationToken ct = default)
    {
        var items = await _repository.GetAllAsync(x => categoriaId == null || x.CategoriaId == categoriaId, ct);
        return items.OrderBy(x => x.Id).Select(ToDto).ToList();
    }

    public async Task<ProductosDto?> GetByIdAsync(int id, CancellationToken ct = default)
    {
        var e = await _repository.GetByIdAsync(id, ct);
        return e is null ? null : ToDto(e);
    }

    public async Task<ProductosDto> CreateAsync(ProductosDto dto, CancellationToken ct = default)
    {
        var e = new Productos();
        Apply(e, dto);
        await _repository.AddAsync(e, ct);
        return ToDto(e);
    }

    public async Task<ProductosDto?> UpdateAsync(int id, ProductosDto dto, CancellationToken ct = default)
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

public async Task<List<LookupDto>> LookupAsync(int? categoriaId = null, CancellationToken ct = default)
    {
        var items = await _repository.GetAllAsync(x => categoriaId == null || x.CategoriaId == categoriaId, ct);
        return items.OrderBy(x => x.Nombre).Select(x => new LookupDto(x.Id, x.Nombre)).ToList();
    }

    private static void Apply(Productos e, ProductosDto d)
    {
        e.Nombre = d.Nombre.Trim();
        e.CategoriaId = d.CategoriaId ?? throw new ArgumentException("CategoriaId is required.", nameof(d));
        e.Precio = d.Precio;
    }

    private static ProductosDto ToDto(Productos e) => new() { Id = e.Id, Nombre = e.Nombre, CategoriaId = e.CategoriaId, Precio = e.Precio };

    public Task<List<ProductosDto>> GetAllAsync(CancellationToken ct = default)
    {
        throw new NotImplementedException();
    }
}


