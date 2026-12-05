import { HttpErrorResponse, HttpEvent, HttpHandler, HttpInterceptor, HttpRequest } from '@angular/common/http';
import { Injectable, inject } from '@angular/core';
import { Router } from '@angular/router';
import { Observable, catchError, throwError } from 'rxjs';
import { AppConfigService } from '../../config/app-config.service';
import { TokenStorageService } from './token-storage.service';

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