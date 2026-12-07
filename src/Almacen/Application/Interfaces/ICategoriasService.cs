using Almacen.Application.Dtos;
namespace Almacen.Application.Interfaces;
 
public interface ICategoriasService
{
    Task<List<CategoriasDto>> GetAllAsync(CancellationToken ct = default);
    Task<CategoriasDto?> GetByIdAsync(int id, CancellationToken ct = default);
    Task<CategoriasDto> CreateAsync(CategoriasDto dto, CancellationToken ct = default);
    Task<CategoriasDto?> UpdateAsync(int id, CategoriasDto dto, CancellationToken ct = default);
    Task<bool> DeleteAsync(int id, CancellationToken ct = default);
    Task<List<LookupDto>> LookupAsync(CancellationToken ct = default);
}
 