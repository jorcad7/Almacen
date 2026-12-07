using Almacen.Application.Dtos;
namespace Almacen.Application.Interfaces;

public interface IProductosService
{
    Task<List<ProductosDto>> GetAllAsync(CancellationToken ct = default);
    Task<ProductosDto?> GetByIdAsync(int id, CancellationToken ct = default);
    Task<ProductosDto> CreateAsync(ProductosDto dto, CancellationToken ct = default);
    Task<ProductosDto?> UpdateAsync(int id, ProductosDto dto, CancellationToken ct = default);
    Task<bool> DeleteAsync(int id, CancellationToken ct = default);
}