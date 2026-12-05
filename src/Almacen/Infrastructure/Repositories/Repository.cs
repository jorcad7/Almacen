using System.Linq.Expressions;
using Microsoft.EntityFrameworkCore;
using Npgsql;
using Almacen.Application.Exceptions;
using Almacen.Application.Interfaces;
using Almacen.Infrastructure.Data;

namespace Almacen.Infrastructure.Repositories;

public class Repository<T> : IRepository<T> where T : class
{
    private readonly AppDbContext _db;
    public Repository(AppDbContext db) => _db = db;

    public async Task<List<T>> GetAllAsync(Expression<Func<T, bool>>? filter = null, CancellationToken ct = default)
    {
        IQueryable<T> query = _db.Set<T>().AsNoTracking();
        if (filter is not null) query = query.Where(filter);
        return await query.ToListAsync(ct);
    }

    public async Task<T?> GetByIdAsync(object id, CancellationToken ct = default)
        => await _db.Set<T>().FindAsync(new[] { id }, ct);

    public async Task AddAsync(T entity, CancellationToken ct = default)
    {
        _db.Set<T>().Add(entity);
        await SaveAsync(ct);
    }

    public async Task UpdateAsync(T entity, CancellationToken ct = default)
    {
        _db.Set<T>().Update(entity);
        await SaveAsync(ct);
    }

    public async Task DeleteAsync(T entity, CancellationToken ct = default)
    {
        _db.Set<T>().Remove(entity);
        await SaveAsync(ct);
    }

    private async Task SaveAsync(CancellationToken ct)
    {
        try { await _db.SaveChangesAsync(ct); }
        catch (DbUpdateException ex)
        {
            throw new BusinessException((ex.InnerException as PostgresException)?.SqlState switch
            {
                PostgresErrorCodes.UniqueViolation => "Ya existe un registro con ese valor (campo unico).",
                PostgresErrorCodes.ForeignKeyViolation => "Operacion no permitida: el registro tiene datos relacionados o la relacion no existe.",
                PostgresErrorCodes.NotNullViolation => "Falta un campo obligatorio.",
                PostgresErrorCodes.StringDataRightTruncation => "Un texto supera el largo permitido.",
                _ => "No se pudo guardar los cambios."
            });
        }
    }
}