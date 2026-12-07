using System.ComponentModel.DataAnnotations;
namespace Almacen.Application.Dtos;

public class ProductosDto
{
    public int? Id { get; set; }

    [Required(ErrorMessage = "Nombre es obligatorio.")]
    [MaxLength(500, ErrorMessage = "Nombre admite máximo 500 caracteres.")]
    public string Nombre { get; set; } = string.Empty;

    [Required(ErrorMessage = "Precio es obligatorio.")]
    public decimal Precio { get; set; }

    public int? CategoriaId { get; set; }
}