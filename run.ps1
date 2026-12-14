# Jalankan backend Spring Boot dengan JWT_SECRET dari environment Windows.
# Pakai: .\run.ps1
$secret = [Environment]::GetEnvironmentVariable("JWT_SECRET", "User")
if (-not $secret) {
    $bytes = New-Object byte[] 32
    $rng = [System.Security.Cryptography.RandomNumberGenerator]::Create()
    $rng.GetBytes($bytes)
    $secret = [Convert]::ToBase64String($bytes)
    [Environment]::SetEnvironmentVariable("JWT_SECRET", $secret, "User")
    $rng.Dispose()
    Write-Host "JWT_SECRET baru dibuat dan disimpan." -ForegroundColor Green
}
$env:JWT_SECRET = $secret
Write-Host "JWT_SECRET dimuat. Menjalankan backend di port 8081..." -ForegroundColor Green
mvn spring-boot:run
