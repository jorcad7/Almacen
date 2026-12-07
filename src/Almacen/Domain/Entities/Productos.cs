namespace Almacen.Domain.Entities;
 
public class Productos
{
    public int Id { get; set; }
    public string Nombre { get; set; } = string.Empty;
    public decimal Precio { get; set; }
    public int CategoriaId { get; set; }
    public Categorias Categorias { get; set; } = null!;
}
