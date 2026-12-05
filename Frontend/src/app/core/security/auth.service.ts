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