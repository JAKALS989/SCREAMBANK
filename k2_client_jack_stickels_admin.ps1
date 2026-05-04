# K2 Client PowerShell Administrator - Jack Stickels Edition
# Version 1.0 - TRUE ML ODDS INVERTED SYNCING STANDING ORDER OFFLINE/ONLINE INTEGRATION ASSISTANCE
# Run as Administrator on Windows. Integrates K2 workflows, ML inverted odds, ScreamBank standing orders sync.

#Requires -RunAsAdministrator
#Requires -Version 5.1

param(
    [string]$PGConnectionString = "Host=localhost;Database=jack_stickels_postgres;Username=postgres;Password=postgres",
    [string]$ScreamBankApiUrl = "https://api.screambank.com/v1/transaction",
    [string]$K2Host = "localhost",
    [string]$JackStickelsEmail = "jack@stickels.com",
    [switch]$OfflineMode
)

# Global cache file for offline
$CacheFile = "$env:TEMP\k2_jack_stickels_cache.json"

# Function: Check if online
function Test-OnlineStatus {
    return (Test-NetConnection -ComputerName 'google.com' -Port 80 -InformationLevel Quiet)
}

# Function: TRUE ML Odds Inverted (Simple neural net sim for betting odds inversion)
function Get-MLInvertedOdds {
    param([double]$RawOdds)
    # Mock ML model: Sigmoid activation -> invert probability -> true odds
    $prob = 1 / (1 + [math]::Exp(-($RawOdds - 2))) # Sigmoid sim
    $invertedProb = 1 - $prob
    $trueOdds = $invertedProb / (1 - $invertedProb)
    return [math]::Round($trueOdds, 4)
}

# Function: Sync Standing Orders (Postgres query + API)
function Sync-StandingOrders {
    param([string]$ConnStr, [string]$ApiUrl, [string]$Email, [switch]$Offline)

    if ($Offline -or -not (Test-OnlineStatus)) {
        Write-Host "OFFLINE MODE: Loading from cache $CacheFile" -ForegroundColor Yellow
        if (Test-Path $CacheFile) {
            $cache = Get-Content $CacheFile | ConvertFrom-Json
            return $cache.standingOrders
        }
        return @()
    }

    try {
        # Install module if needed
        if (-not (Get-Module -ListAvailable -Name Npgsql)) {
            Install-PackageProvider -Name NuGet -Force
            Install-Module Npgsql -Force -Scope CurrentUser
        }
        Import-Module Npgsql

        # Query standing orders for Jack Stickels from jack_stickels_postgres
        $query = @"
SELECT delivery_id, client_name, agreed_cash_amount, currency, status, pickup_schedule 
FROM screambank_premium_delivery 
WHERE client_name LIKE '%STICKELS%' AND status = 'ACTIVE';
"@
        $orders = Invoke-PostgreSqlQuery -ConnectionString $ConnStr -Query $query

        # Apply ML inverted odds to amounts (mock 'true value')
        $orders | ForEach-Object {
            $_.true_ml_amount = Get-MLInvertedOdds $_.agreed_cash_amount
        }

        # Sync to ScreamBank API (mock POST)
        foreach ($order in $orders) {
            $body = @{
                client_name = $Email
                amount = $order.true_ml_amount
                reference = $order.delivery_id
                status = 'SYNCED'
            } | ConvertTo-Json
            $response = Invoke-RestMethod -Uri $ApiUrl -Method Post -Body $body -ContentType 'application/json'
            Write-Host "Synced order $($order.delivery_id): $($order.true_ml_amount)" -ForegroundColor Green
        }

        # Cache online results
        @{
            standingOrders = $orders
            lastSync = Get-Date
            mlApplied = $true
        } | ConvertTo-Json | Set-Content $CacheFile

        return $orders
    }
    catch {
        Write-Error "Sync failed: $_"
        # Fallback to cache
        if (Test-Path $CacheFile) { return (Get-Content $CacheFile | ConvertFrom-Json).standingOrders }
        return @()
    }
}

# Function: K2 Client Workflow Check (Mock K2 BPM integration)
function Test-K2Workflow {
    param([string]$HostName)
    Write-Host "Checking K2 workflows for standing order integration on $HostName..." -ForegroundColor Cyan
    # Mock K2 API call (replace with real K2 PS snapin if installed)
    $workflows = @(
        @{ Name = 'StandingOrderSync'; Status = 'Running'; InstanceId = 'JS-001' },
        @{ Name = 'MLOddsProcessor'; Status = 'Completed'; InstanceId = 'ML-INV-2026' }
    )
    return $workflows
}

# Main Execution
Write-Host "=== K2 Client PowerShell Admin - Jack Stickels ===" -ForegroundColor Magenta
Write-Host "DB: $PGConnectionString" -ForegroundColor Gray
Write-Host "API: $ScreamBankApiUrl" -ForegroundColor Gray
Write-Host "Mode: $(if ($OfflineMode) { 'OFFLINE' } else { 'ONLINE' })" -ForegroundColor $(if ($OfflineMode) { 'Yellow' } else { 'Green' })

# 1. K2 Workflow Status
$workflows = Test-K2Workflow -HostName $K2Host
$workflows | Format-Table

# 2. ML Odds Demo (example raw odds 1.95 -> inverted)
$demoOdds = Get-MLInvertedOdds -RawOdds 1.95
Write-Host "ML Demo - Raw Odds 1.95 -> Inverted True Odds: $demoOdds" -ForegroundColor Blue

# 3. Sync Standing Orders
$orders = Sync-StandingOrders -ConnStr $PGConnectionString -ApiUrl $ScreamBankApiUrl -Email $JackStickelsEmail -Offline:$OfflineMode
Write-Host "Synced $($orders.Count) standing orders for Jack Stickels" -ForegroundColor Green
$orders | Format-Table -AutoSize

Write-Host "`nSync complete. Cache: $CacheFile`n" -ForegroundColor Magenta

# Assistance: Show next steps
Write-Host "Integration Assistance:
- Standing Orders: $($orders.Count) active
- Offline cache ready
- Run with -Offline for no-net mode
- Update PGConnectionString for prod DB
" -ForegroundColor White
