# ==========================================
# Project: Active Directory User Management
# Purpose: Automate routine user administration
# Author: IT Portfolio
# PowerShell Version: 5.1
# Environment: Simulation
# ==========================================

Clear-Host

# Simulated Active Directory user database

$ADUsers = @(
    [PSCustomObject]@{
        Username = "j.smith"
        FullName = "John Smith"
        Department = "IT"
        Enabled = $true
        LockedOut = $false
    }

    [PSCustomObject]@{
        Username = "a.johnson"
        FullName = "Anna Johnson"
        Department = "HR"
        Enabled = $true
        LockedOut = $false
    }

    [PSCustomObject]@{
        Username = "m.brown"
        FullName = "Michael Brown"
        Department = "Finance"
        Enabled = $false
        LockedOut = $false
    }

    [PSCustomObject]@{
        Username = "s.davis"
        FullName = "Sarah Davis"
        Department = "IT"
        Enabled = $true
        LockedOut = $true
    }
)

# ==========================================
# FUNCTION 1: VIEW ALL USERS
# ==========================================

function Show-AllUsers {

    Write-Host "`n===== ALL ACTIVE DIRECTORY USERS =====" -ForegroundColor Cyan

    $ADUsers | Format-Table Username, FullName, Department, Enabled, LockedOut -AutoSize
}

# ==========================================
# FUNCTION 2: SEARCH FOR A USER
# ==========================================

function Search-ADUser {

    $SearchUsername = Read-Host "`nEnter username to search"

    $FoundUser = $ADUsers | Where-Object {
        $_.Username -eq $SearchUsername.Trim()
    }

    if ($FoundUser) {

        Write-Host "`nUser account found!" -ForegroundColor Green

        $FoundUser | Format-List Username, FullName, Department, Enabled, LockedOut

    }
    else {

        Write-Host "`nUser account not found." -ForegroundColor Red
    }
}

# ==========================================
# FUNCTION 3: VIEW ENABLED ACCOUNTS
# ==========================================

function Show-EnabledUsers {

    Write-Host "`n===== ENABLED ACCOUNTS =====" -ForegroundColor Green

    $ADUsers | Where-Object {
        $_.Enabled -eq $true
    } | Format-Table Username, FullName, Department -AutoSize
}

# ==========================================
# FUNCTION 4: VIEW DISABLED ACCOUNTS
# ==========================================

function Show-DisabledUsers {

    Write-Host "`n===== DISABLED ACCOUNTS =====" -ForegroundColor Yellow

    $ADUsers | Where-Object {
        $_.Enabled -eq $false
    } | Format-Table Username, FullName, Department -AutoSize
}

# ==========================================
# FUNCTION 5: VIEW LOCKED-OUT ACCOUNTS
# ==========================================

function Show-LockedOutUsers {

    Write-Host "`n===== LOCKED-OUT ACCOUNTS =====" -ForegroundColor Red

    $ADUsers | Where-Object {
        $_.LockedOut -eq $true
    } | Format-Table Username, FullName, Department -AutoSize
}
# ==========================================
# FUNCTION 6: GENERATE ACCOUNT AUDIT REPORT
# ==========================================

function New-AccountAuditReport {

    $ReportFolder = Join-Path $PSScriptRoot "Reports"

    if (-not (Test-Path $ReportFolder)) {
        New-Item -Path $ReportFolder -ItemType Directory -Force | Out-Null
    }

    $Timestamp = Get-Date -Format "yyyyMMdd_HHmmss"

    $ReportPath = Join-Path $ReportFolder "AD_Account_Audit_$Timestamp.txt"

    $TotalUsers = $ADUsers.Count

    $EnabledUsers = @($ADUsers | Where-Object { $_.Enabled -eq $true })

    $DisabledUsers = @($ADUsers | Where-Object { $_.Enabled -eq $false })

    $LockedUsers = @($ADUsers | Where-Object { $_.LockedOut -eq $true })

    $Report = @"

==========================================
ACTIVE DIRECTORY ACCOUNT AUDIT REPORT
==========================================

Audit Date: $(Get-Date -Format "dd/MM/yyyy HH:mm:ss")

ENVIRONMENT: SIMULATION

ACCOUNT SUMMARY
------------------------------------------

Total Accounts: $TotalUsers
Enabled Accounts: $($EnabledUsers.Count)
Disabled Accounts: $($DisabledUsers.Count)
Locked-Out Accounts: $($LockedUsers.Count)

INDIVIDUAL ACCOUNT DETAILS
------------------------------------------

"@

    foreach ($User in $ADUsers) {

        $Report += @"

Username: $($User.Username)
Full Name: $($User.FullName)
Department: $($User.Department)
Enabled: $($User.Enabled)
Locked Out: $($User.LockedOut)

------------------------------------------

"@
    }

    try {

        $Report | Out-File -FilePath $ReportPath -Encoding UTF8 -ErrorAction Stop

        Write-Host "`nAccount audit report generated successfully!" -ForegroundColor Green

        Write-Host "Report location: $ReportPath" -ForegroundColor Cyan

    }
    catch {

        Write-Host "`nFailed to generate account audit report." -ForegroundColor Red

        Write-Host $_.Exception.Message -ForegroundColor Red
    }
}
# ==========================================
# MAIN INTERACTIVE MENU
# ==========================================

Write-Host "`nSimulated user database loaded successfully." -ForegroundColor Green

$ExitMenu = $false

while (-not $ExitMenu) {

    Write-Host "`n==========================================" -ForegroundColor Cyan
    Write-Host " ACTIVE DIRECTORY USER MANAGEMENT" -ForegroundColor Cyan
    Write-Host "==========================================" -ForegroundColor Cyan

    Write-Host "1. View All Users"
    Write-Host "2. Search for a User"
    Write-Host "3. View Enabled Accounts"
    Write-Host "4. View Disabled Accounts"
    Write-Host "5. View Locked-Out Accounts"
Write-Host "6. Generate Account Audit Report"
Write-Host "7. Exit"

    Write-Host "==========================================" -ForegroundColor Cyan

    $Choice = Read-Host "Select an option"

    switch ($Choice) {

        "1" {
            Show-AllUsers
        }

        "2" {
            Search-ADUser
        }

        "3" {
            Show-EnabledUsers
        }

        "4" {
            Show-DisabledUsers
        }

                "5" {
            Show-LockedOutUsers
        }

        "6" {
            New-AccountAuditReport
        }

        "7" {
            Write-Host "`nExiting Active Directory User Management Tool." -ForegroundColor Green
            $ExitMenu = $true
        }

               default {
            Write-Host "`nInvalid selection. Please enter a number between 1 and 7." -ForegroundColor Red
        }
    }
}