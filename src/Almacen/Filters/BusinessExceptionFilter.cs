using Microsoft.AspNetCore.Mvc;
using Microsoft.AspNetCore.Mvc.Filters;
using Almacen.Application.Exceptions;

namespace Almacen.Filters;

public class BusinessExceptionFilter : IExceptionFilter
{
    public void OnException(ExceptionContext context)
    {
        if (context.Exception is not BusinessException ex) return;
        context.Result = new ConflictObjectResult(new { message = ex.Message });
        context.ExceptionHandled = true;
    }
}