namespace Almacen.Domain.Entities;
 
public class Categorias
{
    public int Id { get; set; }
    public string Nombre { get; set; } = string.Empty;
//    public List<Producto> Productos { get; set; } = new();
    public ICollection<Producto> Productos { get; set; } = new List<Producto>();
}
