import { HttpErrorResponse } from '@angular/common/http';
import { AbstractControl, FormGroup } from '@angular/forms';

const pad = (n: number): string => String(n).padStart(2, '0');

export const toIsoDate = (d: Date): string => `${d.getFullYear()}-${pad(d.getMonth() + 1)}-${pad(d.getDate())}`;

export function fromIsoDate(s: string): Date {
  const [y, m, d] = s.slice(0, 10).split('-').map(Number);
  return new Date(y, m - 1, d);
}

export const withSeconds = (s: string): string => (s.length === 16 || s.length === 5 ? s + ':00' : s);

export function errorText(ctrl: AbstractControl): string {
  if (ctrl.hasError('server')) { return String(ctrl.getError('server')); }
  if (ctrl.hasError('required')) { return 'Campo obligatorio'; }
  if (ctrl.hasError('maxlength')) { return `Maximo ${ctrl.getError('maxlength').requiredLength} caracteres`; }
  if (ctrl.hasError('email')) { return 'Correo no valido'; }
  return 'Valor no valido';
}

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