# ==========================================
# Project: Windows System Health Checker
# Purpose: Automate basic IT support checks
# Author: IT Portfolio
# PowerShell Version: 5.1
# ==========================================
$reportPath = Join-Path $PSScriptRoot (
    "SystemHealthReport_{0}.txt" -f (Get-Date -Format "yyyyMMdd_HHmmss")
)

Start-Transcript -Path $reportPath
Clear-Host

Write-Host "====================================" -ForegroundColor Cyan
Write-Host "     WINDOWS SYSTEM HEALTH CHECKER" -ForegroundColor Cyan
Write-Host "====================================" -ForegroundColor Cyan

Write-Host ""
Write-Host "Starting system health assessment..." -ForegroundColor Yellow
Write-Host ""
# ==========================================
# 1. COMPUTER INFORMATION
# ==========================================

Write-Host "COMPUTER INFORMATION" -ForegroundColor Green

$computerInfo = Get-CimInstance Win32_ComputerSystem
$osInfo = Get-CimInstance Win32_OperatingSystem

Write-Host "Computer Name: $($computerInfo.Name)"
Write-Host "Manufacturer: $($computerInfo.Manufacturer)"
Write-Host "Model: $($computerInfo.Model)"
Write-Host "Windows Version: $($osInfo.Caption)"
Write-Host "Windows Build: $($osInfo.BuildNumber)"
Write-Host ""
# ==========================================
# 2. CPU AND MEMORY INFORMATION
# ==========================================

Write-Host "CPU AND MEMORY INFORMATION" -ForegroundColor Green

$processor = Get-CimInstance Win32_Processor
$totalMemory = Get-CimInstance Win32_ComputerSystem

$totalRAM = [math]::Round($totalMemory.TotalPhysicalMemory / 1GB, 2)

Write-Host "Processor: $($processor.Name)"
Write-Host "CPU Cores: $($processor.NumberOfCores)"
Write-Host "Logical Processors: $($processor.NumberOfLogicalProcessors)"
Write-Host "Total RAM: $totalRAM GB"
Write-Host ""
# ==========================================
# 3. DISK SPACE INFORMATION
# ==========================================

Write-Host "DISK SPACE INFORMATION" -ForegroundColor Green

$disks = Get-CimInstance Win32_LogicalDisk -Filter "DriveType=3"

$diskHealthLog = @()

if (-not $disks) {
    Write-Host "WARNING: No fixed disks detected." -ForegroundColor Red
    $diskHealthLog += "WARNING: No fixed disks detected."
}

foreach ($disk in $disks) {

    $totalSize = [math]::Round($disk.Size / 1GB, 2)
    $freeSpace = [math]::Round($disk.FreeSpace / 1GB, 2)
    $usedSpace = [math]::Round(($disk.Size - $disk.FreeSpace) / 1GB, 2)

    $freePercentage = [math]::Round(
        ($disk.FreeSpace / $disk.Size) * 100, 2
    )

    Write-Host "Drive: $($disk.DeviceID)"
    Write-Host "Total Size: $totalSize GB"
    Write-Host "Used Space: $usedSpace GB"
    Write-Host "Free Space: $freeSpace GB"
    Write-Host "Free Space Percentage: $freePercentage%"

    if ($freePercentage -lt 10) {
        Write-Host "CRITICAL: Disk space is below 10%!" -ForegroundColor Red
        $diskHealthLog += "WARNING: Drive $($disk.DeviceID) has critical disk space ($freePercentage% free)."
    }
    elseif ($freePercentage -lt 15) {
        Write-Host "WARNING: Low disk space!" -ForegroundColor Yellow
        $diskHealthLog += "WARNING: Drive $($disk.DeviceID) has low disk space ($freePercentage% free)."
    }
    else {
        Write-Host "Disk Status: Healthy" -ForegroundColor Green
        $diskHealthLog += "PASS: Drive $($disk.DeviceID) is healthy ($freePercentage% free)."
    }

    Write-Host ""
}
# ==========================================
# 4. WINDOWS SERVICES
# ==========================================

Write-Host "WINDOWS SERVICES STATUS" -ForegroundColor Green

$services = Get-Service

$runningServices = $services | Where-Object {
    $_.Status -eq "Running"
}

$stoppedServices = $services | Where-Object {
    $_.Status -eq "Stopped"
}

Write-Host "Total Services: $($services.Count)"
Write-Host "Running Services: $($runningServices.Count)" -ForegroundColor Green
Write-Host "Stopped Services: $($stoppedServices.Count)" -ForegroundColor Yellow

Write-Host ""
Write-Host "First 10 Stopped Services:" -ForegroundColor Yellow

$stoppedServices | Select-Object -First 10 Name, DisplayName, Status |
    Format-Table -AutoSize

Write-Host ""

# ==========================================
# NETWORK CONFIGURATION AND HEALTH CHECKS
# ==========================================

Write-Host "`nNETWORK CONFIGURATION" -ForegroundColor Green

$networkAdapters = Get-NetIPConfiguration |
    Where-Object { $_.NetAdapter.Status -eq "Up" }

if (-not $networkAdapters) {

    Write-Host "No active network adapters found." -ForegroundColor Red

}
else {

    foreach ($adapter in $networkAdapters) {

        Write-Host "----------------------------------"
        Write-Host "Interface: $($adapter.InterfaceAlias)"
        Write-Host "IPv4 Address: $($adapter.IPv4Address.IPAddress)"
        Write-Host "Default Gateway: $($adapter.IPv4DefaultGateway.NextHop)"

        # Test default gateway connectivity
        if ($adapter.IPv4DefaultGateway) {

            $gateway = $adapter.IPv4DefaultGateway.NextHop

            $gatewayTest = Test-Connection `
                -ComputerName $gateway `
                -Count 2 `
                -Quiet `
                -ErrorAction SilentlyContinue

            if ($gatewayTest) {

                Write-Host "[PASS] Gateway reachable: $gateway" -ForegroundColor Green

            }
            else {

                Write-Host "[FAIL] Gateway unreachable: $gateway" -ForegroundColor Red

            }

        }
        else {

            Write-Host "[WARNING] No default gateway detected." -ForegroundColor Yellow

        }

        Write-Host ""
    }
}

# ==========================================
# INTERNET CONNECTIVITY TEST
# ==========================================

Write-Host "INTERNET CONNECTIVITY" -ForegroundColor Green

$internetTest = Test-NetConnection `
    -ComputerName "8.8.8.8" `
    -Port 53 `
    -InformationLevel Quiet `
    -WarningAction SilentlyContinue

if ($internetTest) {

    Write-Host "[PASS] Internet TCP connectivity confirmed." -ForegroundColor Green

}
else {

    Write-Host "[FAIL] Internet TCP connectivity failed." -ForegroundColor Red

}


# ==========================================
# DNS RESOLUTION TEST
# ==========================================

Write-Host "`nDNS RESOLUTION TEST" -ForegroundColor Green

$dnsTest = $false

try {

    $dnsResult = Resolve-DnsName "google.com" -ErrorAction Stop

    if ($dnsResult) {
        $dnsTest = $true
    }

    Write-Host "[PASS] DNS resolution successful." -ForegroundColor Green

}
catch {

    $dnsTest = $false

    Write-Host "[FAIL] DNS resolution unsuccessful." -ForegroundColor Red
    Write-Host "DNS Error: $($_.Exception.Message)" -ForegroundColor Yellow

}

# ==========================================
# 8. SYSTEM HEALTH CHECK SUMMARY
# ==========================================

Write-Host "`n====================================" -ForegroundColor Cyan
Write-Host "SYSTEM HEALTH CHECK COMPLETED" -ForegroundColor Green
Write-Host "Internet Connectivity: $(if ($internetTest) {'Connected'} else {'Not Connected'})"
Write-Host "DNS Resolution: $(if ($dnsTest) {'Working'} else {'Failed'})"
Write-Host "Report saved to: $reportPath" -ForegroundColor Yellow
Write-Host "====================================" -ForegroundColor Cyan
# ==========================================
# SYSTEM HEALTH CHECK COMPLETED
# ==========================================

# ==========================================
# 7. CPU USAGE MONITORING
# ==========================================

Write-Host "`nCPU USAGE MONITORING" -ForegroundColor Cyan

$cpuUsage = Get-CimInstance Win32_Processor |
    Measure-Object -Property LoadPercentage -Average

$cpuPercentage = [math]::Round($cpuUsage.Average, 2)

Write-Host "Current CPU Usage: $cpuPercentage%" -ForegroundColor Yellow

if ($cpuPercentage -ge 80) {
    Write-Host "CPU Status: High Usage" -ForegroundColor Red
}
else {
    Write-Host "CPU Status: Normal" -ForegroundColor Green
}

# ==========================================
# 8. RAM USAGE MONITORING
# ==========================================

Write-Host "`nRAM USAGE MONITORING" -ForegroundColor Cyan

$memory = Get-CimInstance Win32_OperatingSystem

$totalRAM = [math]::Round($memory.TotalVisibleMemorySize / 1MB, 2)

$freeRAM = [math]::Round($memory.FreePhysicalMemory / 1MB, 2)

$usedRAM = [math]::Round($totalRAM - $freeRAM, 2)

$ramUsage = [math]::Round(($usedRAM / $totalRAM) * 100, 2)

Write-Host "Total RAM: $totalRAM GB"
Write-Host "Used RAM: $usedRAM GB"
Write-Host "Available RAM: $freeRAM GB"
Write-Host "RAM Usage: $ramUsage%" -ForegroundColor Yellow

if ($ramUsage -ge 80) {
    Write-Host "RAM Status: High Usage" -ForegroundColor Red
}
else {
    Write-Host "RAM Status: Normal" -ForegroundColor Green
}


# ==========================================
# 9. SYSTEM WARNING AND ALERTS
# ==========================================

Write-Host "`nSYSTEM HEALTH AUDIT LOG" -ForegroundColor Cyan

$healthLog = @()

# CPU Monitoring
if ($cpuPercentage -ge 80) {
    $healthLog += "WARNING: CPU usage is high ($cpuPercentage%)."
}
else {
    $healthLog += "PASS: CPU usage is normal ($cpuPercentage%)."
}

# RAM Monitoring
if ($ramUsage -ge 80) {
    $healthLog += "WARNING: RAM usage is high ($ramUsage%)."
}
else {
    $healthLog += "PASS: RAM usage is normal ($ramUsage%)."
}

# Disk Monitoring
$healthLog += $diskHealthLog
# Internet Connectivity
if (-not $internetTest) {
    $healthLog += "WARNING: Internet connection unavailable."
}
else {
    $healthLog += "PASS: Internet connection is working."
}

# DNS Resolution
if (-not $dnsTest) {
    $healthLog += "WARNING: DNS resolution failed."
}
else {
    $healthLog += "PASS: DNS resolution is working."
}

# Display Health Audit Log
foreach ($entry in $healthLog) {

    if ($entry -like "WARNING:*") {
        Write-Host $entry -ForegroundColor Red
    }
    else {
        Write-Host $entry -ForegroundColor Green
    }
}

Write-Host "`nSYSTEM HEALTH AUDIT LOG COMPLETED" -ForegroundColor Cyan

# ==========================================
# 10. OVERALL SYSTEM HEALTH STATUS
# ==========================================

Write-Host "`nOVERALL SYSTEM HEALTH STATUS" -ForegroundColor Cyan

$warningCount = @(
    $healthLog | Where-Object { $_ -like "WARNING:*" }
).Count

if ($warningCount -gt 0) {

    $overallStatus = "WARNING"

    Write-Host "Overall Health: WARNING" -ForegroundColor Red
    Write-Host "Issues Detected: $warningCount" -ForegroundColor Red

}
else {

    $overallStatus = "HEALTHY"

    Write-Host "Overall Health: HEALTHY" -ForegroundColor Green
    Write-Host "Issues Detected: 0" -ForegroundColor Green

}

# ==========================================
# 11. SAVE OVERALL HEALTH STATUS
# ==========================================

Write-Host "`nOverall health status saved to report." -ForegroundColor Green

Stop-Transcript
