using Almacen.Application.Interfaces;
using Almacen.Application.Services;

namespace Almacen.Application;

public static class ServiceRegistration
{
    public static IServiceCollection AddApplicationServices(this IServiceCollection services)
    {
        services.AddScoped<IAuthService, AuthService>();        
        services.AddScoped<ICategoriasService, CategoriasService>();
        services.AddScoped<IProductosService, ProductosService>();
        return services;
    }
}