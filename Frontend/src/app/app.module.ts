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