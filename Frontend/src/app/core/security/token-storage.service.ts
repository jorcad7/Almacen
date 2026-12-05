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