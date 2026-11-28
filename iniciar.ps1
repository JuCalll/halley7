# Levanta Halley-7 completo: .\iniciar.ps1 [-Velocidad 1]
param([double]$Velocidad = 1)
$ErrorActionPreference = "Continue"
Set-Location $PSScriptRoot
$sep = [IO.Path]::PathSeparator
$cp = "trabajo/build-java" + $sep + "java/lib/*"
$integrador = if ($env:OS -eq "Windows_NT") { "../bin/integrador.exe" } else { "../bin/integrador" }
New-Item -ItemType Directory -Force -Path bin, trabajo, logs | Out-Null

# Si otro programa ya usa el puerto 8080, el servidor no podria arrancar
if (Get-NetTCPConnection -LocalPort 8080 -State Listen -ErrorAction SilentlyContinue) {
  throw "El puerto 8080 esta ocupado por otro programa: cierrelo y vuelva a intentar"
}

Write-Host "1/4 Compilando el integrador (Haskell)"
Push-Location haskell
ghc -O -outputdir ../trabajo/build-haskell -o $integrador Main.hs *> ../logs/haskell.log
$ok = $LASTEXITCODE -eq 0
Pop-Location
if (-not $ok) { throw "Fallo Haskell: revise logs/haskell.log" }

Write-Host "2/4 Compilando el visor (Elm)"
Push-Location elm
elm make src/Main.elm --optimize --output=../web/elm.js *> ../logs/elm.log
$ok = $LASTEXITCODE -eq 0
Pop-Location
if (-not $ok) { throw "Fallo Elm: revise logs/elm.log" }

Write-Host "3/4 Compilando el servidor y el simulador (Java)"
$fuentes = Get-ChildItem -Recurse -Path java/src -Filter *.java | ForEach-Object { $_.FullName }
javac -encoding UTF-8 -cp "java/lib/*" -d trabajo/build-java $fuentes *> logs/java.log
if ($LASTEXITCODE -ne 0) { throw "Fallo Java: revise logs/java.log" }

Write-Host "4/4 Levantando el servidor y el simulador"
$servidor = Start-Process -FilePath java -ArgumentList "-cp", "`"$cp`"", "halley.Servidor", "--raiz", "." `
  -RedirectStandardOutput logs/servidor.log -RedirectStandardError logs/servidor.err -NoNewWindow -PassThru
$listo = $false
$espera = 0
while (-not $listo) {
  Start-Sleep -Seconds 1
  $espera++
  if ($servidor.HasExited -or $espera -gt 90) {
    Stop-Process -Id $servidor.Id -ErrorAction SilentlyContinue
    throw "El servidor no respondio en 90 s: revise logs/servidor.err"
  }
  try { Invoke-RestMethod -Uri http://localhost:8080/api/estado | Out-Null; $listo = $true } catch { $listo = $false }
}
$simulador = Start-Process -FilePath java -ArgumentList "-cp", "`"$cp`"", "halley.simulador.Simulador", "--velocidad", "$Velocidad" `
  -RedirectStandardOutput logs/simulador.log -RedirectStandardError logs/simulador.err -NoNewWindow -PassThru
try { Start-Process "http://localhost:8080" } catch { }
Write-Host "Halley-7 listo en http://localhost:8080  (Ctrl+C para detener)"
try { Wait-Process -Id $servidor.Id }
finally {
  Stop-Process -Id $simulador.Id -ErrorAction SilentlyContinue
  Stop-Process -Id $servidor.Id -ErrorAction SilentlyContinue
}
