$root = Split-Path $PSScriptRoot -Parent
Start-Process powershell -ArgumentList '-NoExit', '-Command', "cd '$root\src\Almacen'; dotnet run"
Start-Process powershell -ArgumentList '-NoExit', '-Command', "cd '$root\Frontend'; npm start"