import { Injectable } from '@angular/core';
import { environment } from '../../environments/environment';

@Injectable({ providedIn: 'root' })
export class AppConfigService {
  get apiUrl(): string { return environment.apiUrl.replace(/\/+$/, ''); }
  get appName(): string { return environment.appName; }
}