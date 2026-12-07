using Microsoft.EntityFrameworkCore;
using Microsoft.EntityFrameworkCore.Metadata.Builders;
using Almacen.Domain.Entities;
 
namespace Almacen.Infrastructure.Data.Configurations;
 
public class CategoriasConfiguration : IEntityTypeConfiguration<Categorias>
{
    public void Configure(EntityTypeBuilder<Categorias > b)
    {
        b.ToTable("categorias");
        b.HasKey(x => x.Id);
        b.Property(x => x.Nombre).HasMaxLength(100).IsRequired();
        b.HasIndex(x => x.Nombre).IsUnique();
    }
}
 