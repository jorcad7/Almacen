<#
.SYNOPSIS
  Generador BASE (academico): crea solo la estructura y las primitivas.
    - API .NET 10 por capas (Domain / Application / Infrastructure / Controllers): conexion a PostgreSQL (EF Core),
      IRepository<T> generico, JWT + login, Swagger con Bearer, filtro de errores de negocio. SIN tablas.
    - Front Angular 18 + Material: config / core (JWT) / layout (shell + menu) / shared / login. SIN pantallas.
  Las tablas (Categoria, Producto) y sus pantallas se hacen a mano siguiendo GUIA-PASO-A-PASO.md.

.EXAMPLE
  .\new-sistema-base.ps1 -Name Tienda -OutputPath C:\Development\Projects -InstallFront
#>
param(
    [Parameter(Mandatory = $true)][string]$Name,
    [string]$OutputPath = (Get-Location).Path,
    [int]$DbPort = 5432,
    [int]$AppPort = 5080,
    [string]$FirstRoute = 'categorias',
    [switch]$InstallFront,
    [switch]$OnlyFiles
)

$ErrorActionPreference = 'Stop'

if ($Name -notmatch '^[A-Za-z][A-Za-z0-9_]*$') { throw "Name debe ser un identificador valido de C# (sin espacios ni guiones)." }

$Lower = $Name.ToLower()
$Root  = Join-Path $OutputPath $Name
$Proj  = Join-Path $Root "src\$Name"
$Front = Join-Path $Root "Frontend"
if (Test-Path $Root) { throw "Ya existe $Root" }

$script:Written = 0
$script:Kept    = 0
$script:FirstRoute = $FirstRoute

function Write-File([string]$RelPath, [string]$Content, [switch]$Once) {
    $full = Join-Path $Root $RelPath
    if ($Once -and (Test-Path $full)) { $script:Kept++; return }
    $dir = Split-Path $full -Parent
    if (-not (Test-Path $dir)) { New-Item -ItemType Directory -Path $dir -Force | Out-Null }
    $text = $Content.Replace('__NAME__', $Name).Replace('__LOWER__', $Lower).Replace('__DBPORT__', "$DbPort").Replace('__APPPORT__', "$AppPort").Replace('__FIRSTROUTE__', [string]$script:FirstRoute)
    $text = $text -replace "`r`n", "`n"
    $text = Remove-Comments $text $RelPath
    [System.IO.File]::WriteAllText($full, $text, (New-Object System.Text.UTF8Encoding($false)))
    $script:Written++
}

function Remove-Comments([string]$Text, [string]$Path) {
    $ext = [System.IO.Path]::GetExtension($Path).ToLower()
    switch ($ext) {
        { $_ -in '.cs', '.ts' } {
            $Text = [regex]::Replace($Text, '(?m)^[ \t]*//.*(\n|$)', '')
            $Text = [regex]::Replace($Text, '(?m)[ \t]+//[ \t].*$', '')
        }
        '.scss' { $Text = [regex]::Replace($Text, '/\*.*?\*/', '', 'Singleline') }
        '.html' { $Text = [regex]::Replace($Text, '<!--.*?-->', '', 'Singleline') }
        '.ps1'  {
            $Text = [regex]::Replace($Text, '<#.*?#>', '', 'Singleline')
            $Text = [regex]::Replace($Text, '(?m)^[ \t]*#(?!!).*(\n|$)', '')
        }
        '.env'  { $Text = [regex]::Replace($Text, '(?m)^[ \t]*#.*(\n|$)', '') }
        default { return $Text }
    }
    $Text = [regex]::Replace($Text, '\n{3,}', "`n`n")
    return $Text.TrimStart("`n")
}


function Write-Base {
    Write-File "src\$Name\Application\ServiceRegistration.cs" -Once @'
using __NAME__.Application.Interfaces;
using __NAME__.Application.Services;

namespace __NAME__.Application;

public static class ServiceRegistration
{
    public static IServiceCollection AddApplicationServices(this IServiceCollection services)
    {
        services.AddScoped<IAuthService, AuthService>();
        return services;
    }
}
'@
    Write-File "Frontend\src\app\features\features.module.ts" -Once @'
import { NgModule } from '@angular/core';
import { SharedModule } from '../shared/shared.module';

@NgModule({
  declarations: [],
  imports: [SharedModule]
})
export class FeaturesModule {}
'@
    Write-File "Frontend\src\app\features\features.routes.ts" -Once @'
import { Routes } from '@angular/router';

export const FEATURE_ROUTES: Routes = [];
'@
    Write-File "Frontend\src\app\layout\menu.ts" -Once @'
import { MenuItem } from './menu-item';

export const MENU_ITEMS: MenuItem[] = [];
'@
}

New-Item -ItemType Directory -Path $Root -Force | Out-Null
New-Item -ItemType Directory -Path (Join-Path $Proj 'Domain\Entities') -Force | Out-Null

function Write-BackendScaffold {
    $b = "src\$Name"

    Write-File "$b\Application\Interfaces\IRepository.cs" -Once @'
using System.Linq.Expressions;

namespace __NAME__.Application.Interfaces;

public interface IRepository<T> where T : class
{
    Task<List<T>> GetAllAsync(Expression<Func<T, bool>>? filter = null, CancellationToken ct = default);
    Task<T?> GetByIdAsync(object id, CancellationToken ct = default);
    Task AddAsync(T entity, CancellationToken ct = default);
    Task UpdateAsync(T entity, CancellationToken ct = default);
    Task DeleteAsync(T entity, CancellationToken ct = default);
}
'@

    Write-File "$b\Application\Interfaces\IAuthService.cs" -Once @'
using __NAME__.Application.Dtos;

namespace __NAME__.Application.Interfaces;

public interface IAuthService
{
    Task<LoginResponse?> LoginAsync(LoginRequest request, CancellationToken ct = default);
}
'@

    Write-File "$b\Application\Interfaces\ITokenService.cs" -Once @'
namespace __NAME__.Application.Interfaces;

public interface ITokenService
{
    (string Token, DateTime ExpiresAtUtc) Create(string username);
}
'@

    Write-File "$b\Application\Interfaces\ICredentialValidator.cs" -Once @'
namespace __NAME__.Application.Interfaces;

public interface ICredentialValidator
{
    Task<bool> ValidateAsync(string username, string password, CancellationToken ct = default);
}
'@

    Write-File "$b\Application\Dtos\LookupDto.cs" -Once @'
namespace __NAME__.Application.Dtos;

public record LookupDto(object Id, string Label);
'@

    Write-File "$b\Application\Dtos\LoginRequest.cs" -Once @'
using System.ComponentModel.DataAnnotations;

namespace __NAME__.Application.Dtos;

public class LoginRequest
{
    [Required(ErrorMessage = "Usuario es obligatorio.")]
    public string Username { get; set; } = string.Empty;

    [Required(ErrorMessage = "Clave es obligatoria.")]
    public string Password { get; set; } = string.Empty;
}
'@

    Write-File "$b\Application\Dtos\LoginResponse.cs" -Once @'
namespace __NAME__.Application.Dtos;

public record LoginResponse(string Token, DateTime ExpiresAtUtc, string Username);
'@

    Write-File "$b\Application\Exceptions\BusinessException.cs" -Once @'
namespace __NAME__.Application.Exceptions;

public class BusinessException : Exception
{
    public BusinessException(string message) : base(message) { }
}
'@

    Write-File "$b\Application\Services\AuthService.cs" -Once @'
using __NAME__.Application.Dtos;
using __NAME__.Application.Interfaces;

namespace __NAME__.Application.Services;

public class AuthService : IAuthService
{
    private readonly ICredentialValidator _credentials;
    private readonly ITokenService _tokens;

    public AuthService(ICredentialValidator credentials, ITokenService tokens)
    {
        _credentials = credentials;
        _tokens = tokens;
    }

    public async Task<LoginResponse?> LoginAsync(LoginRequest request, CancellationToken ct = default)
    {
        if (!await _credentials.ValidateAsync(request.Username, request.Password, ct)) return null;
        var (token, expires) = _tokens.Create(request.Username);
        return new LoginResponse(token, expires, request.Username);
    }
}
'@

    Write-File "$b\Infrastructure\Data\AppDbContext.cs" -Once @'
using Microsoft.EntityFrameworkCore;

namespace __NAME__.Infrastructure.Data;

public class AppDbContext : DbContext
{
    public AppDbContext(DbContextOptions<AppDbContext> options) : base(options) { }

    protected override void OnModelCreating(ModelBuilder modelBuilder)
        => modelBuilder.ApplyConfigurationsFromAssembly(typeof(AppDbContext).Assembly);
}
'@

    Write-File "$b\Infrastructure\Repositories\Repository.cs" -Once @'
using System.Linq.Expressions;
using Microsoft.EntityFrameworkCore;
using Npgsql;
using __NAME__.Application.Exceptions;
using __NAME__.Application.Interfaces;
using __NAME__.Infrastructure.Data;

namespace __NAME__.Infrastructure.Repositories;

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
'@

    Write-File "$b\Infrastructure\Security\JwtOptions.cs" -Once @'
namespace __NAME__.Infrastructure.Security;

public class JwtOptions
{
    public string Key { get; set; } = string.Empty;
    public string Issuer { get; set; } = string.Empty;
    public string Audience { get; set; } = string.Empty;
    public int Minutes { get; set; } = 60;

    public static JwtOptions FromConfiguration(IConfiguration config)
    {
        var options = new JwtOptions
        {
            Key = config["JWT_KEY"] ?? throw new InvalidOperationException("Falta la variable JWT_KEY"),
            Issuer = config["JWT_ISSUER"] ?? "__NAME__",
            Audience = config["JWT_AUDIENCE"] ?? "__NAME__-clients",
            Minutes = int.TryParse(config["JWT_MINUTES"], out var minutes) ? minutes : 60
        };
        if (options.Key.Length < 32) throw new InvalidOperationException("JWT_KEY debe tener al menos 32 caracteres");
        return options;
    }
}
'@

    Write-File "$b\Infrastructure\Security\JwtTokenService.cs" -Once @'
using System.Security.Claims;
using System.Text;
using Microsoft.IdentityModel.JsonWebTokens;
using Microsoft.IdentityModel.Tokens;
using __NAME__.Application.Interfaces;

namespace __NAME__.Infrastructure.Security;

public class JwtTokenService : ITokenService
{
    private readonly JwtOptions _options;

    public JwtTokenService(JwtOptions options) => _options = options;

    public (string Token, DateTime ExpiresAtUtc) Create(string username)
    {
        var expires = DateTime.UtcNow.AddMinutes(_options.Minutes);
        var descriptor = new SecurityTokenDescriptor
        {
            Subject = new ClaimsIdentity(new[]
            {
                new Claim(JwtRegisteredClaimNames.Sub, username),
                new Claim(ClaimTypes.Name, username)
            }),
            Expires = expires,
            Issuer = _options.Issuer,
            Audience = _options.Audience,
            SigningCredentials = new SigningCredentials(
                new SymmetricSecurityKey(Encoding.UTF8.GetBytes(_options.Key)), SecurityAlgorithms.HmacSha256)
        };
        return (new JsonWebTokenHandler().CreateToken(descriptor), expires);
    }
}
'@

    Write-File "$b\Infrastructure\Security\EnvCredentialValidator.cs" -Once @'
using System.Security.Cryptography;
using System.Text;
using __NAME__.Application.Interfaces;

namespace __NAME__.Infrastructure.Security;

public class EnvCredentialValidator : ICredentialValidator
{
    private readonly string _user;
    private readonly string _password;

    public EnvCredentialValidator(IConfiguration config)
    {
        _user = config["AUTH_USER"] ?? throw new InvalidOperationException("Falta la variable AUTH_USER");
        _password = config["AUTH_PASSWORD"] ?? throw new InvalidOperationException("Falta la variable AUTH_PASSWORD");
    }

    public Task<bool> ValidateAsync(string username, string password, CancellationToken ct = default)
        => Task.FromResult(Same(username, _user) & Same(password, _password));

    private static bool Same(string a, string b)
        => CryptographicOperations.FixedTimeEquals(Encoding.UTF8.GetBytes(a), Encoding.UTF8.GetBytes(b));
}
'@

    Write-File "$b\Infrastructure\DependencyInjection.cs" -Once @'
using Microsoft.EntityFrameworkCore;
using Npgsql;
using __NAME__.Application.Interfaces;
using __NAME__.Infrastructure.Data;
using __NAME__.Infrastructure.Repositories;
using __NAME__.Infrastructure.Security;

namespace __NAME__.Infrastructure;

public static class DependencyInjection
{
    public static IServiceCollection AddInfrastructure(this IServiceCollection services, IConfiguration config)
    {
        var connectionString = new NpgsqlConnectionStringBuilder
        {
            Host = config["DB_HOST"] ?? "localhost",
            Port = int.TryParse(config["DB_PORT"], out var port) ? port : 5432,
            Database = config["DB_NAME"] ?? throw new InvalidOperationException("Falta la variable DB_NAME"),
            Username = config["DB_USER"] ?? throw new InvalidOperationException("Falta la variable DB_USER"),
            Password = config["DB_PASSWORD"] ?? throw new InvalidOperationException("Falta la variable DB_PASSWORD")
        }.ConnectionString;

        services.AddDbContext<AppDbContext>(options => options.UseNpgsql(connectionString));
        services.AddScoped(typeof(IRepository<>), typeof(Repository<>));

        services.AddSingleton(JwtOptions.FromConfiguration(config));
        services.AddScoped<ITokenService, JwtTokenService>();
        services.AddScoped<ICredentialValidator, EnvCredentialValidator>();
        return services;
    }

    public static async Task ApplyMigrationsAsync(this WebApplication app)
    {
        using var scope = app.Services.CreateScope();
        var db = scope.ServiceProvider.GetRequiredService<AppDbContext>();
        for (var attempt = 1; ; attempt++)
        {
            try { await db.Database.MigrateAsync(); return; }
            catch (NpgsqlException) when (attempt < 10) { await Task.Delay(TimeSpan.FromSeconds(2)); }
        }
    }
}
'@

    Write-File "$b\Extensions\AuthenticationExtensions.cs" -Once @'
using System.Text;
using Microsoft.AspNetCore.Authentication.JwtBearer;
using Microsoft.IdentityModel.Tokens;
using __NAME__.Infrastructure.Security;

namespace __NAME__.Extensions;

public static class AuthenticationExtensions
{
    public static IServiceCollection AddJwtAuthentication(this IServiceCollection services, IConfiguration config)
    {
        var jwt = JwtOptions.FromConfiguration(config);

        services.AddAuthentication(JwtBearerDefaults.AuthenticationScheme)
            .AddJwtBearer(options =>
            {
                options.TokenValidationParameters = new TokenValidationParameters
                {
                    ValidateIssuer = true,
                    ValidIssuer = jwt.Issuer,
                    ValidateAudience = true,
                    ValidAudience = jwt.Audience,
                    ValidateIssuerSigningKey = true,
                    IssuerSigningKey = new SymmetricSecurityKey(Encoding.UTF8.GetBytes(jwt.Key)),
                    ValidateLifetime = true,
                    ClockSkew = TimeSpan.FromSeconds(30)
                };
            });

        services.AddAuthorization();
        return services;
    }
}
'@

    Write-File "$b\Extensions\SwaggerExtensions.cs" -Once @'
using Microsoft.OpenApi.Models;

namespace __NAME__.Extensions;

public static class SwaggerExtensions
{
    public static IServiceCollection AddSwaggerWithBearer(this IServiceCollection services)
    {
        services.AddEndpointsApiExplorer();
        services.AddSwaggerGen(options =>
        {
            options.SwaggerDoc("v1", new OpenApiInfo { Title = "__NAME__ API", Version = "v1" });
            options.AddSecurityDefinition("Bearer", new OpenApiSecurityScheme
            {
                Name = "Authorization",
                Type = SecuritySchemeType.Http,
                Scheme = "bearer",
                BearerFormat = "JWT",
                In = ParameterLocation.Header,
                Description = "Token JWT obtenido en POST /api/auth/login"
            });
            options.AddSecurityRequirement(new OpenApiSecurityRequirement
            {
                {
                    new OpenApiSecurityScheme { Reference = new OpenApiReference { Type = ReferenceType.SecurityScheme, Id = "Bearer" } },
                    Array.Empty<string>()
                }
            });
        });
        return services;
    }
}
'@

    Write-File "$b\Filters\BusinessExceptionFilter.cs" -Once @'
using Microsoft.AspNetCore.Mvc;
using Microsoft.AspNetCore.Mvc.Filters;
using __NAME__.Application.Exceptions;

namespace __NAME__.Filters;

public class BusinessExceptionFilter : IExceptionFilter
{
    public void OnException(ExceptionContext context)
    {
        if (context.Exception is not BusinessException ex) return;
        context.Result = new ConflictObjectResult(new { message = ex.Message });
        context.ExceptionHandled = true;
    }
}
'@

    Write-File "$b\Controllers\AuthController.cs" -Once @'
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using __NAME__.Application.Dtos;
using __NAME__.Application.Interfaces;

namespace __NAME__.Controllers;

[ApiController]
[Route("api/auth")]
public class AuthController : ControllerBase
{
    private readonly IAuthService _service;

    public AuthController(IAuthService service) => _service = service;

    [HttpPost("login")]
    [AllowAnonymous]
    [ProducesResponseType(StatusCodes.Status401Unauthorized)]
    public async Task<ActionResult<LoginResponse>> Login(LoginRequest request, CancellationToken ct = default)
    {
        var response = await _service.LoginAsync(request, ct);
        if (response is null) return Unauthorized(new { message = "Usuario o clave incorrectos." });
        return response;
    }

    [HttpGet("me")]
    [Authorize]
    public IActionResult Me() => Ok(new { Username = User.Identity?.Name });
}
'@

    Write-File "$b\Program.cs" -Once @'
using __NAME__.Application;
using __NAME__.Extensions;
using __NAME__.Filters;
using __NAME__.Infrastructure;

try { DotNetEnv.Env.NoClobber().TraversePath().Load(); } catch (FileNotFoundException) { }

var builder = WebApplication.CreateBuilder(args);

builder.Services.AddControllers(options =>
{
    options.SuppressImplicitRequiredAttributeForNonNullableReferenceTypes = true;
    options.Filters.Add<BusinessExceptionFilter>();
}).AddJsonOptions(options =>
{
    options.JsonSerializerOptions.PropertyNamingPolicy = null;
    options.JsonSerializerOptions.DictionaryKeyPolicy = null;
});

builder.Services.AddApplicationServices();
builder.Services.AddInfrastructure(builder.Configuration);
builder.Services.AddJwtAuthentication(builder.Configuration);
builder.Services.AddSwaggerWithBearer();

var origins = (builder.Configuration["CORS_ORIGINS"] ?? "http://localhost:4200")
    .Split(',', StringSplitOptions.RemoveEmptyEntries | StringSplitOptions.TrimEntries);
builder.Services.AddCors(options => options.AddDefaultPolicy(policy =>
    policy.WithOrigins(origins).AllowAnyHeader().AllowAnyMethod()));

var app = builder.Build();

await app.ApplyMigrationsAsync();

app.UseSwagger();
app.UseSwaggerUI();
app.UseCors();
app.UseAuthentication();
app.UseAuthorization();

app.MapGet("/", () => Results.Redirect("/swagger")).ExcludeFromDescription();
app.MapControllers();

app.Run();
'@
}


function Write-FrontScaffold {
    $f = 'Frontend'

    Write-File "$f\package.json" -Once @'
{
  "name": "__LOWER__-front",
  "version": "0.0.0",
  "private": true,
  "scripts": {
    "ng": "ng",
    "start": "ng serve",
    "build": "ng build"
  },
  "dependencies": {
    "@angular/animations": "^18.2.0",
    "@angular/cdk": "^18.2.0",
    "@angular/common": "^18.2.0",
    "@angular/compiler": "^18.2.0",
    "@angular/core": "^18.2.0",
    "@angular/forms": "^18.2.0",
    "@angular/material": "^18.2.0",
    "@angular/platform-browser": "^18.2.0",
    "@angular/platform-browser-dynamic": "^18.2.0",
    "@angular/router": "^18.2.0",
    "rxjs": "~7.8.0",
    "tslib": "^2.3.0",
    "zone.js": "~0.14.10"
  },
  "devDependencies": {
    "@angular-devkit/build-angular": "^18.2.0",
    "@angular/cli": "^18.2.0",
    "@angular/compiler-cli": "^18.2.0",
    "typescript": "~5.5.2"
  }
}
'@

    Write-File "$f\angular.json" -Once @'
{
  "$schema": "./node_modules/@angular/cli/lib/config/schema.json",
  "version": 1,
  "newProjectRoot": "projects",
  "cli": { "analytics": false },
  "projects": {
    "app": {
      "projectType": "application",
      "root": "",
      "sourceRoot": "src",
      "prefix": "app",
      "architect": {
        "build": {
          "builder": "@angular-devkit/build-angular:browser",
          "options": {
            "outputPath": "dist/app",
            "index": "src/index.html",
            "main": "src/main.ts",
            "polyfills": ["zone.js"],
            "tsConfig": "tsconfig.app.json",
            "inlineStyleLanguage": "scss",
            "assets": [],
            "styles": [
              "@angular/material/prebuilt-themes/indigo-pink.css",
              "src/styles.scss"
            ],
            "scripts": []
          },
          "configurations": {
            "production": {
              "outputHashing": "all",
              "fileReplacements": [
                { "replace": "src/environments/environment.ts", "with": "src/environments/environment.prod.ts" }
              ]
            },
            "development": {
              "optimization": false,
              "extractLicenses": false,
              "sourceMap": true
            }
          },
          "defaultConfiguration": "production"
        },
        "serve": {
          "builder": "@angular-devkit/build-angular:dev-server",
          "configurations": {
            "production": { "buildTarget": "app:build:production" },
            "development": { "buildTarget": "app:build:development" }
          },
          "defaultConfiguration": "development"
        }
      }
    }
  }
}
'@

    Write-File "$f\tsconfig.json" -Once @'
{
  "compileOnSave": false,
  "compilerOptions": {
    "outDir": "./dist/out-tsc",
    "strict": true,
    "noImplicitReturns": true,
    "noFallthroughCasesInSwitch": true,
    "skipLibCheck": true,
    "esModuleInterop": true,
    "sourceMap": true,
    "declaration": false,
    "experimentalDecorators": true,
    "moduleResolution": "node",
    "importHelpers": true,
    "target": "ES2022",
    "module": "ES2022",
    "useDefineForClassFields": false,
    "lib": ["ES2022", "dom"]
  },
  "angularCompilerOptions": {
    "enableI18nLegacyMessageIdFormat": false,
    "strictInjectionParameters": true,
    "strictInputAccessModifiers": true,
    "strictTemplates": true
  }
}
'@

    Write-File "$f\tsconfig.app.json" -Once @'
{
  "extends": "./tsconfig.json",
  "compilerOptions": { "outDir": "./out-tsc/app", "types": [] },
  "files": ["src/main.ts"],
  "include": ["src/**/*.d.ts"]
}
'@

    Write-File "$f\.gitignore" -Once "node_modules/`ndist/`n.angular/`n"

    Write-File "$f\src\index.html" -Once @'
<!doctype html>
<html lang="es">
<head>
  <meta charset="utf-8">
  <title>__NAME__</title>
  <base href="/">
  <meta name="viewport" content="width=device-width, initial-scale=1">
  <link href="https://fonts.googleapis.com/css2?family=Roboto:wght@300;400;500&display=swap" rel="stylesheet">
  <link href="https://fonts.googleapis.com/icon?family=Material+Icons" rel="stylesheet">
</head>
<body>
  <app-root></app-root>
</body>
</html>
'@

    Write-File "$f\src\main.ts" -Once @'
import { platformBrowserDynamic } from '@angular/platform-browser-dynamic';
import { AppModule } from './app/app.module';

platformBrowserDynamic()
  .bootstrapModule(AppModule)
  .catch(err => console.error(err));
'@

    Write-File "$f\src\app\models\lookup.ts" -Once @'
// Respuesta de GET api/<tabla>/lookup (LookupDto del backend): sirve para llenar los selects.
export interface Lookup {
  Id: number | string;
  Label: string;
}
'@

    Write-File "$f\src\app\shared\form-utils.ts" -Once @'
import { HttpErrorResponse } from '@angular/common/http';
import { AbstractControl, FormGroup } from '@angular/forms';

const pad = (n: number): string => String(n).padStart(2, '0');

// Date (datepicker) -> "yyyy-MM-dd" (lo que espera la API)
export const toIsoDate = (d: Date): string => `${d.getFullYear()}-${pad(d.getMonth() + 1)}-${pad(d.getDate())}`;

// "yyyy-MM-dd" -> Date
export function fromIsoDate(s: string): Date {
  const [y, m, d] = s.slice(0, 10).split('-').map(Number);
  return new Date(y, m - 1, d);
}

// "2026-01-31T10:30" -> "2026-01-31T10:30:00" ; "10:30" -> "10:30:00"
export const withSeconds = (s: string): string => (s.length === 16 || s.length === 5 ? s + ':00' : s);

// Mensaje bajo un campo (<mat-error>)
export function errorText(ctrl: AbstractControl): string {
  if (ctrl.hasError('server')) { return String(ctrl.getError('server')); }
  if (ctrl.hasError('required')) { return 'Campo obligatorio'; }
  if (ctrl.hasError('maxlength')) { return `Maximo ${ctrl.getError('maxlength').requiredLength} caracteres`; }
  if (ctrl.hasError('email')) { return 'Correo no valido'; }
  return 'Valor no valido';
}

// Errores de la API:
//   400 { errors: { Campo: ["mensaje"] } }  -> se pone en cada campo
//   409 { message: "..." }                  -> se devuelve para mostrarlo arriba del formulario
export function errorMessage(err: HttpErrorResponse): string {
  if (err.status === 0) { return 'No hay conexion con el servidor.'; }
  return err.error?.message ?? err.error?.title ?? `Error ${err.status}`;
}

export function showServerErrors(form: FormGroup, err: HttpErrorResponse): string | null {
  if (err.status === 0) { return 'No hay conexion con el servidor.'; }
  const errors = err.error?.errors as Record<string, string | string[]> | undefined;
  if (!errors) { return err.error?.message ?? err.error?.title ?? `Error ${err.status}`; }
  const general: string[] = [];
  for (const [key, value] of Object.entries(errors)) {
    const msg = Array.isArray(value) ? value.join(' ') : value;
    const ctrl = form.get(key);
    if (ctrl) { ctrl.setErrors({ server: msg }); } else { general.push(msg); }
  }
  form.markAllAsTouched();
  return general.length ? general.join(' ') : null;
}
'@

    Write-File "$f\src\app\shared\material.module.ts" -Once @'
import { NgModule } from '@angular/core';
import { MatButtonModule } from '@angular/material/button';
import { MatCheckboxModule } from '@angular/material/checkbox';
import { MatNativeDateModule } from '@angular/material/core';
import { MatDatepickerModule } from '@angular/material/datepicker';
import { MatDialogModule } from '@angular/material/dialog';
import { MatFormFieldModule } from '@angular/material/form-field';
import { MatCardModule } from '@angular/material/card';
import { MatIconModule } from '@angular/material/icon';
import { MatInputModule } from '@angular/material/input';
import { MatListModule } from '@angular/material/list';
import { MatMenuModule } from '@angular/material/menu';
import { MatPaginatorModule } from '@angular/material/paginator';
import { MatProgressBarModule } from '@angular/material/progress-bar';
import { MatSelectModule } from '@angular/material/select';
import { MatSidenavModule } from '@angular/material/sidenav';
import { MatSnackBarModule } from '@angular/material/snack-bar';
import { MatTableModule } from '@angular/material/table';
import { MatToolbarModule } from '@angular/material/toolbar';
import { MatTooltipModule } from '@angular/material/tooltip';

// Aqui se listan los componentes de Angular Material que usa la app. Si usas otro, agregalo aqui.
const MATERIAL = [
  MatButtonModule, MatCardModule, MatCheckboxModule, MatNativeDateModule, MatDatepickerModule, MatDialogModule, MatFormFieldModule,
  MatIconModule, MatInputModule, MatListModule, MatMenuModule, MatPaginatorModule, MatProgressBarModule, MatSelectModule, MatSidenavModule,
  MatSnackBarModule, MatTableModule, MatToolbarModule, MatTooltipModule
];

@NgModule({ imports: MATERIAL, exports: MATERIAL })
export class MaterialModule {}
'@

    Write-File "$f\src\app\shared\shared.module.ts" -Once @'
import { CommonModule } from '@angular/common';
import { NgModule } from '@angular/core';
import { ReactiveFormsModule } from '@angular/forms';
import { MaterialModule } from './material.module';

// Lo que necesitan todas las pantallas: Angular Common + formularios reactivos + Material.
@NgModule({
  imports: [CommonModule, ReactiveFormsModule, MaterialModule],
  exports: [CommonModule, ReactiveFormsModule, MaterialModule]
})
export class SharedModule {}
'@

    Write-File "$f\src\styles.scss" -Once @'
html, body { height: 100%; }
body { margin: 0; font-family: Roboto, "Helvetica Neue", sans-serif; background: #fafafa; }

.spacer { flex: 1 1 auto; }
.user { margin-right: 8px; font-size: 14px; }

.shell { height: 100vh; }
.shell-nav { width: 240px; }
.shell-brand { padding: 18px 16px; font-size: 18px; font-weight: 500; }
.shell-content { padding: 20px; max-width: 1200px; margin: 0 auto; }
.active-link { background: rgba(63, 81, 181, .12); }

.page-header { display: flex; align-items: center; gap: 8px; margin-bottom: 12px; }
.page-header h2 { margin: 0; }
.page-header .subtitle { color: #666; font-size: 14px; }
.filter { width: 320px; max-width: 100%; }
.table-wrap { overflow-x: auto; background: #fff; }
.table-wrap table { width: 100%; }
.table-wrap .actions { width: 56px; text-align: right; }
.table-wrap .empty { padding: 16px; color: #777; }

.form-grid { display: grid; grid-template-columns: 1fr 1fr; gap: 0 16px; padding-top: 6px; }
.form-grid .full { grid-column: 1 / -1; }
.form-grid mat-form-field { width: 100%; }
.form-error { color: #b00020; margin: 0; }
@media (max-width: 600px) { .form-grid { grid-template-columns: 1fr; } }

.login-page { min-height: 100vh; display: flex; align-items: center; justify-content: center; background: #eef0f7; }
.login-card { width: 360px; max-width: 94vw; padding: 12px; }
.login-card form { display: flex; flex-direction: column; }
'@

    Write-File "$f\src\environments\environment.ts" -Once @'
export const environment = {
  production: false,
  apiUrl: 'http://localhost:__APPPORT__',
  appName: '__NAME__'
};
'@

    Write-File "$f\src\environments\environment.prod.ts" -Once @'
export const environment = {
  production: true,
  apiUrl: 'http://localhost:__APPPORT__',
  appName: '__NAME__'
};
'@

    Write-File "$f\src\app\app.component.ts" -Once @'
import { Component } from '@angular/core';

@Component({
  selector: 'app-root',
  templateUrl: './app.component.html',
  standalone: false
})
export class AppComponent {}
'@

    Write-File "$f\src\app\app.component.html" -Once "<router-outlet></router-outlet>`n"

    Write-File "$f\src\app\app.module.ts" -Once @'
import { HttpClientModule } from '@angular/common/http';
import { NgModule } from '@angular/core';
import { MAT_DATE_LOCALE } from '@angular/material/core';
import { BrowserModule } from '@angular/platform-browser';
import { BrowserAnimationsModule } from '@angular/platform-browser/animations';
import { AppComponent } from './app.component';
import { AppRoutingModule } from './app-routing.module';
import { CoreModule } from './core/core.module';
import { AuthModule } from './features/auth/auth.module';
import { FeaturesModule } from './features/features.module';
import { AppLayoutModule } from './layout/layout.module';
import { SharedModule } from './shared/shared.module';

@NgModule({
  declarations: [AppComponent],
  imports: [
    BrowserModule, BrowserAnimationsModule, HttpClientModule,
    SharedModule, CoreModule, AppLayoutModule, AuthModule, FeaturesModule, AppRoutingModule
  ],
  providers: [{ provide: MAT_DATE_LOCALE, useValue: 'es-EC' }],
  bootstrap: [AppComponent]
})
export class AppModule {}
'@

    Write-File "$f\src\app\app-routing.module.ts" -Once @'
import { NgModule } from '@angular/core';
import { RouterModule, Routes } from '@angular/router';
import { authGuard } from './core/security/auth.guard';
import { LoginComponent } from './features/auth/login.component';
import { FEATURE_ROUTES } from './features/features.routes';
import { ShellComponent } from './layout/shell/shell.component';

const routes: Routes = [
  { path: 'login', component: LoginComponent },
  {
    path: '',
    component: ShellComponent,
    canActivate: [authGuard],
    children: [
      { path: '', pathMatch: 'full', redirectTo: '__FIRSTROUTE__' },
      ...FEATURE_ROUTES
    ]
  },
  { path: '**', redirectTo: '' }
];

@NgModule({
  imports: [RouterModule.forRoot(routes)],
  exports: [RouterModule]
})
export class AppRoutingModule {}
'@

    Write-File "$f\src\app\config\app-config.service.ts" -Once @'
import { Injectable } from '@angular/core';
import { environment } from '../../environments/environment';

@Injectable({ providedIn: 'root' })
export class AppConfigService {
  get apiUrl(): string { return environment.apiUrl.replace(/\/+$/, ''); }
  get appName(): string { return environment.appName; }
}
'@

    Write-File "$f\src\app\features\auth\auth.module.ts" -Once @'
import { NgModule } from '@angular/core';
import { SharedModule } from '../../shared/shared.module';
import { LoginComponent } from './login.component';

@NgModule({
  declarations: [LoginComponent],
  imports: [SharedModule]
})
export class AuthModule {}
'@

    Write-File "$f\src\app\core\core.module.ts" -Once @'
import { HTTP_INTERCEPTORS } from '@angular/common/http';
import { NgModule } from '@angular/core';
import { AuthInterceptor } from './security/auth.interceptor';

// Servicios transversales (seguridad). Se importa UNA vez, en AppModule.
@NgModule({
  providers: [{ provide: HTTP_INTERCEPTORS, useClass: AuthInterceptor, multi: true }]
})
export class CoreModule {}
'@

    Write-File "$f\src\app\core\security\login-response.ts" -Once @'
export interface LoginResponse {
  Token: string;
  ExpiresAtUtc: string;
  Username: string;
}
'@

    Write-File "$f\src\app\core\security\token-storage.service.ts" -Once @'
import { Injectable } from '@angular/core';
import { LoginResponse } from './login-response';

interface StoredSession { token: string; expiresAt: string; username: string; }
const KEY = 'auth.session';

@Injectable({ providedIn: 'root' })
export class TokenStorageService {
  save(r: LoginResponse): void {
    localStorage.setItem(KEY, JSON.stringify({ token: r.Token, expiresAt: r.ExpiresAtUtc, username: r.Username } as StoredSession));
  }

  clear(): void { localStorage.removeItem(KEY); }

  get token(): string | null { return this.isValid() ? this.read()!.token : null; }
  get username(): string { return this.read()?.username ?? ''; }

  isValid(): boolean {
    const s = this.read();
    if (!s) { return false; }
    const iso = s.expiresAt.endsWith('Z') ? s.expiresAt : s.expiresAt + 'Z';
    const exp = Date.parse(iso);
    return Number.isFinite(exp) && exp > Date.now();
  }

  private read(): StoredSession | null {
    try {
      const raw = localStorage.getItem(KEY);
      return raw ? (JSON.parse(raw) as StoredSession) : null;
    } catch {
      return null;
    }
  }
}
'@

    Write-File "$f\src\app\core\security\auth.service.ts" -Once @'
import { HttpClient } from '@angular/common/http';
import { Injectable, inject } from '@angular/core';
import { Observable, tap } from 'rxjs';
import { AppConfigService } from '../../config/app-config.service';
import { LoginResponse } from './login-response';
import { TokenStorageService } from './token-storage.service';

@Injectable({ providedIn: 'root' })
export class AuthService {
  private readonly http = inject(HttpClient);
  private readonly config = inject(AppConfigService);
  private readonly tokens = inject(TokenStorageService);

  login(username: string, password: string): Observable<LoginResponse> {
    return this.http
      .post<LoginResponse>(`${this.config.apiUrl}/api/auth/login`, { Username: username, Password: password })
      .pipe(tap(r => this.tokens.save(r)));
  }

  logout(): void { this.tokens.clear(); }
  isAuthenticated(): boolean { return this.tokens.isValid(); }
  get username(): string { return this.tokens.username; }
}
'@

    Write-File "$f\src\app\core\security\auth.guard.ts" -Once @'
import { inject } from '@angular/core';
import { CanActivateFn, Router } from '@angular/router';
import { AuthService } from './auth.service';

export const authGuard: CanActivateFn = () => {
  const auth = inject(AuthService);
  const router = inject(Router);
  return auth.isAuthenticated() ? true : router.createUrlTree(['/login']);
};
'@

    Write-File "$f\src\app\core\security\auth.interceptor.ts" -Once @'
import { HttpErrorResponse, HttpEvent, HttpHandler, HttpInterceptor, HttpRequest } from '@angular/common/http';
import { Injectable, inject } from '@angular/core';
import { Router } from '@angular/router';
import { Observable, catchError, throwError } from 'rxjs';
import { AppConfigService } from '../../config/app-config.service';
import { TokenStorageService } from './token-storage.service';

// Agrega "Authorization: Bearer <token>" a las llamadas a la API y, si la API responde 401, cierra sesion.
@Injectable()
export class AuthInterceptor implements HttpInterceptor {
  private readonly tokens = inject(TokenStorageService);
  private readonly config = inject(AppConfigService);
  private readonly router = inject(Router);

  intercept(req: HttpRequest<unknown>, next: HttpHandler): Observable<HttpEvent<unknown>> {
    const isApi = req.url.startsWith(this.config.apiUrl);
    const token = this.tokens.token;
    const request = token && isApi ? req.clone({ setHeaders: { Authorization: `Bearer ${token}` } }) : req;

    return next.handle(request).pipe(
      catchError((err: HttpErrorResponse) => {
        if (err.status === 401 && isApi && !req.url.endsWith('/api/auth/login')) {
          this.tokens.clear();
          this.router.navigate(['/login']);
        }
        return throwError(() => err);
      })
    );
  }
}
'@

    Write-File "$f\src\app\layout\menu-item.ts" -Once @'
export interface MenuItem {
  label: string;
  route: string;
  icon: string;
}
'@

    Write-File "$f\src\app\layout\layout.module.ts" -Once @'
import { NgModule } from '@angular/core';
import { RouterModule } from '@angular/router';
import { SharedModule } from '../shared/shared.module';
import { ShellComponent } from './shell/shell.component';

@NgModule({
  declarations: [ShellComponent],
  imports: [SharedModule, RouterModule],
  exports: [ShellComponent]
})
export class AppLayoutModule {}
'@

    Write-File "$f\src\app\layout\shell\shell.component.ts" -Once @'
import { Component, inject } from '@angular/core';
import { Router } from '@angular/router';
import { AppConfigService } from '../../config/app-config.service';
import { AuthService } from '../../core/security/auth.service';
import { MENU_ITEMS } from '../menu';
import { MenuItem } from '../menu-item';

@Component({
  selector: 'app-shell',
  templateUrl: './shell.component.html',
  standalone: false
})
export class ShellComponent {
  private readonly auth = inject(AuthService);
  private readonly router = inject(Router);

  readonly appName = inject(AppConfigService).appName;
  readonly username = this.auth.username;

  // Tus opciones de menu propias (ademas de las generadas desde el SQL).
  readonly extraMenu: MenuItem[] = [];
  readonly menu: MenuItem[] = [...MENU_ITEMS, ...this.extraMenu];

  logout(): void {
    this.auth.logout();
    this.router.navigate(['/login']);
  }
}
'@

    Write-File "$f\src\app\layout\shell\shell.component.html" -Once @'
<mat-sidenav-container class="shell">
  <mat-sidenav #nav mode="side" opened class="shell-nav">
    <div class="shell-brand">{{ appName }}</div>
    <mat-nav-list>
      <a mat-list-item *ngFor="let m of menu" [routerLink]="m.route" routerLinkActive="active-link">
        <mat-icon matListItemIcon>{{ m.icon }}</mat-icon>
        <span matListItemTitle>{{ m.label }}</span>
      </a>
    </mat-nav-list>
  </mat-sidenav>

  <mat-sidenav-content>
    <mat-toolbar color="primary">
      <button mat-icon-button (click)="nav.toggle()" aria-label="Menu"><mat-icon>menu</mat-icon></button>
      <span class="spacer"></span>
      <span class="user">{{ username }}</span>
      <button mat-icon-button (click)="logout()" matTooltip="Cerrar sesion"><mat-icon>logout</mat-icon></button>
    </mat-toolbar>
    <main class="shell-content">
      <router-outlet></router-outlet>
    </main>
  </mat-sidenav-content>
</mat-sidenav-container>
'@

    Write-File "$f\src\app\features\auth\login.component.ts" -Once @'
import { HttpErrorResponse } from '@angular/common/http';
import { Component, inject } from '@angular/core';
import { FormBuilder, Validators } from '@angular/forms';
import { Router } from '@angular/router';
import { AppConfigService } from '../../config/app-config.service';
import { AuthService } from '../../core/security/auth.service';
import { errorMessage } from '../../shared/form-utils';

@Component({
  selector: 'app-login',
  templateUrl: './login.component.html',
  standalone: false
})
export class LoginComponent {
  private readonly fb = inject(FormBuilder);
  private readonly auth = inject(AuthService);
  private readonly router = inject(Router);

  readonly appName = inject(AppConfigService).appName;
  readonly form = this.fb.nonNullable.group({
    username: ['', Validators.required],
    password: ['', Validators.required]
  });
  loading = false;
  hide = true;
  error: string | null = null;

  submit(): void {
    this.error = null;
    if (this.form.invalid) { this.form.markAllAsTouched(); return; }
    const { username, password } = this.form.getRawValue();
    this.loading = true;
    this.auth.login(username, password).subscribe({
      next: () => this.router.navigate(['/']),
      error: (e: HttpErrorResponse) => {
        this.loading = false;
        this.error = e.status === 401 ? 'Usuario o clave incorrectos.' : errorMessage(e);
      }
    });
  }
}
'@

    Write-File "$f\src\app\features\auth\login.component.html" -Once @'
<div class="login-page">
  <mat-card class="login-card">
    <mat-card-header><mat-card-title>{{ appName }}</mat-card-title><mat-card-subtitle>Iniciar sesion</mat-card-subtitle></mat-card-header>
    <mat-card-content>
      <form [formGroup]="form" (ngSubmit)="submit()" novalidate>
        <mat-form-field appearance="outline">
          <mat-label>Usuario</mat-label>
          <input matInput formControlName="username" autocomplete="username">
          <mat-error>Campo obligatorio</mat-error>
        </mat-form-field>

        <mat-form-field appearance="outline">
          <mat-label>Clave</mat-label>
          <input matInput [type]="hide ? 'password' : 'text'" formControlName="password" autocomplete="current-password">
          <button mat-icon-button matSuffix type="button" (click)="hide = !hide" aria-label="Mostrar clave">
            <mat-icon>{{ hide ? 'visibility_off' : 'visibility' }}</mat-icon>
          </button>
          <mat-error>Campo obligatorio</mat-error>
        </mat-form-field>

        <p class="form-error" *ngIf="error">{{ error }}</p>
        <button mat-flat-button color="primary" type="submit" [disabled]="loading">Entrar</button>
      </form>
    </mat-card-content>
  </mat-card>
</div>
'@
}

function Write-Extras {
Write-File "src\$Name\Properties\launchSettings.json" -Once @'
{
  "$schema": "https://json.schemastore.org/launchsettings.json",
  "profiles": {
    "http": {
      "commandName": "Project",
      "dotnetRunMessages": true,
      "launchBrowser": true,
      "launchUrl": "swagger",
      "applicationUrl": "http://localhost:__APPPORT__",
      "environmentVariables": { "ASPNETCORE_ENVIRONMENT": "Development" }
    }
  }
}
'@

$jwtKey       = -join ((48..57) + (65..90) + (97..122) | Get-Random -Count 48 | ForEach-Object { [char]$_ })
$authPassword = -join ((48..57) + (65..90) + (97..122) | Get-Random -Count 12 | ForEach-Object { [char]$_ })

Write-File "sample.env" -Once @'
DB_HOST=localhost
DB_PORT=__DBPORT__
DB_NAME=__LOWER__
DB_USER=postgres
DB_PASSWORD=la_clave_de_tu_postgres
ASPNETCORE_URLS=http://localhost:__APPPORT__
JWT_KEY=cambia_esta_clave_larga_de_al_menos_32_caracteres
JWT_ISSUER=__NAME__
JWT_AUDIENCE=__NAME__-clients
JWT_MINUTES=60
AUTH_USER=admin
AUTH_PASSWORD=cambia_esta_clave
CORS_ORIGINS=http://localhost:4200
'@

Write-File ".env" -Once @"
DB_HOST=localhost
DB_PORT=$DbPort
DB_NAME=$Lower
DB_USER=postgres
DB_PASSWORD=postgres
ASPNETCORE_URLS=http://localhost:$AppPort
JWT_KEY=$jwtKey
JWT_ISSUER=$Name
JWT_AUDIENCE=$Name-clients
JWT_MINUTES=60
AUTH_USER=admin
AUTH_PASSWORD=$authPassword
CORS_ORIGINS=http://localhost:4200
"@

Write-File ".gitignore" -Once "bin/`nobj/`n.vs/`n*.user`n.env`nnode_modules/`n"

Write-File "scripts\migrations.ps1" -Once @'
<#
  Uso:  .\scripts\migrations.ps1 -Name NombreDelCambio
  Crea una migracion nueva (despues de cambiar una entidad o agregar una tabla). Se aplican solas al arrancar la API.
  En Visual Studio (Package Manager Console):  Add-Migration NombreDelCambio -OutputDir Infrastructure/Data/Migrations
#>
param([Parameter(Mandatory = $true)][string]$Name)

$root = Split-Path $PSScriptRoot -Parent
$proj = Join-Path $root 'src\__NAME__\__NAME__.csproj'

dotnet ef migrations add $Name `
    --project $proj --startup-project $proj `
    --context AppDbContext `
    --output-dir Infrastructure/Data/Migrations
'@

Write-File "scripts\start.ps1" -Once @'
<#
  Levanta la API y el front, cada uno en su propia ventana:
     API    http://localhost:__APPPORT__/swagger
     Front  http://localhost:4200
#>
$root = Split-Path $PSScriptRoot -Parent
Start-Process powershell -ArgumentList '-NoExit', '-Command', "cd '$root\src\__NAME__'; dotnet run"
Start-Process powershell -ArgumentList '-NoExit', '-Command', "cd '$root\Frontend'; npm start"
'@

}

if (-not $OnlyFiles) {
    Push-Location $Root
    try {
        Write-Host ">> Creando solucion y proyecto..." -ForegroundColor Cyan
        dotnet new sln -n $Name --format sln | Out-Null
        dotnet new web -n $Name -o "src/$Name" --no-https | Out-Null
        dotnet sln "$Name.sln" add "src/$Name/$Name.csproj" | Out-Null
        Remove-Item "src/$Name/Program.cs" -Force
        Remove-Item "src/$Name/Properties/launchSettings.json" -Force -ErrorAction SilentlyContinue
        Write-Host ">> Instalando paquetes NuGet..." -ForegroundColor Cyan
        $packages = @(
            @{ Id = 'Microsoft.EntityFrameworkCore';         Version = '10.0.0' },
            @{ Id = 'Microsoft.EntityFrameworkCore.Design';  Version = '10.0.0' },
            @{ Id = 'Npgsql.EntityFrameworkCore.PostgreSQL'; Version = '10.0.0' },
            @{ Id = 'Microsoft.AspNetCore.Authentication.JwtBearer'; Version = '10.0.0' },
            @{ Id = 'Swashbuckle.AspNetCore';                Version = '9.0.4' },
            @{ Id = 'DotNetEnv';                             Version = $null }
        )
        Push-Location "src/$Name"
        foreach ($pkg in $packages) {
            if ($pkg.Version) { dotnet add package $pkg.Id --version $pkg.Version } else { dotnet add package $pkg.Id }
            if ($LASTEXITCODE -ne 0) { throw "Fallo al instalar $($pkg.Id)" }
        }
        Pop-Location
    }
    finally { Pop-Location }
}

Write-Base
Write-BackendScaffold
Write-FrontScaffold
Write-Extras

if (-not $OnlyFiles) {
    $efMajor = 0
    try { $efOut = (dotnet ef --version 2>$null | Select-Object -Last 1); if ($efOut -match '^(\d+)\.') { $efMajor = [int]$Matches[1] } } catch { }
    if ($efMajor -eq 0) { dotnet tool install --global dotnet-ef --version 10.0.0 }
    elseif ($efMajor -ne 10) { dotnet tool update --global dotnet-ef --version 10.0.0 }

    Write-Host ">> Compilando API..." -ForegroundColor Cyan
    dotnet build (Join-Path $Root "$Name.sln") -c Release --nologo -v q
    if ($LASTEXITCODE -ne 0) { throw "El build de la API fallo" }

    if ($InstallFront) {
        Write-Host ">> npm install (Frontend)..." -ForegroundColor Cyan
        Push-Location $Front
        try { npm install; if ($LASTEXITCODE -ne 0) { throw "npm install fallo" } } finally { Pop-Location }
    }
}

Write-Host ""
Write-Host "Listo: $Root  ($script:Written archivos)" -ForegroundColor Green
Write-Host "  1) Edita $Root\.env y pon en DB_PASSWORD la clave de tu PostgreSQL" -ForegroundColor Yellow
Write-Host "  2) Sigue GUIA-PASO-A-PASO.md: Categoria -> Producto (back), luego el front."
