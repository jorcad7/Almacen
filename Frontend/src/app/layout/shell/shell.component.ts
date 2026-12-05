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

  readonly extraMenu: MenuItem[] = [];
  readonly menu: MenuItem[] = [...MENU_ITEMS, ...this.extraMenu];

  logout(): void {
    this.auth.logout();
    this.router.navigate(['/login']);
  }
}