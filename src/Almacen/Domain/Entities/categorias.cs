namespace Almacen.Domain.Entities;
 
public class Categorias
{
    public int Id { get; set; }
    public string Nombre { get; set; } = string.Empty;
//   public List<Productos> Productos { get; set; } = new();
    public ICollection<Productos> Productos { get; set; } = new List<Productos>();
}
