
# Small Office IT Inventory & Health Check Toolkit

# Find project folder
$ProjectRoot = Split-Path -Parent $PSScriptRoot
$ReportFolder = Join-Path $ProjectRoot "reports"

# Create reports folder if it does not exist
if (!(Test-Path $ReportFolder)) {
    New-Item -ItemType Directory -Path $ReportFolder | Out-Null
}

# Collect computer information
$Computer = Get-CimInstance Win32_ComputerSystem
$OS = Get-CimInstance Win32_OperatingSystem
$Processor = Get-CimInstance Win32_Processor
$Disks = Get-CimInstance Win32_LogicalDisk -Filter "DriveType=3"
$Network = Get-CimInstance Win32_NetworkAdapterConfiguration |
    Where-Object { $_.IPEnabled -eq $true }

# Collect IPv4 address
$IPAddress = ($Network.IPAddress |
    Where-Object { $_ -match '^\d{1,3}(\.\d{1,3}){3}$' -and $_ -ne "127.0.0.1" } |
    Select-Object -First 1)

# Collect disk information
$DiskDetails = foreach ($Disk in $Disks) {
    $FreeGB = [math]::Round($Disk.FreeSpace / 1GB, 2)
    $TotalGB = [math]::Round($Disk.Size / 1GB, 2)

    "$($Disk.DeviceID): $FreeGB GB free of $TotalGB GB"
}

# Create inventory report
$Report = [PSCustomObject]@{
    ComputerName = $Computer.Name
    Manufacturer = $Computer.Manufacturer
    Model = $Computer.Model
    OperatingSystem = $OS.Caption
    OSVersion = $OS.Version
    Processor = $Processor[0].Name
    RAM_GB = [math]::Round($Computer.TotalPhysicalMemory / 1GB, 2)
    IPAddress = $IPAddress
    DiskInformation = ($DiskDetails -join "; ")
    ReportDate = Get-Date -Format "yyyy-MM-dd HH:mm:ss"
}

# Display report
$Report | Format-List

# Export report to CSV
$FileName = "IT-Inventory-$(Get-Date -Format 'yyyyMMdd-HHmmss').csv"
$OutputPath = Join-Path $ReportFolder $FileName

$Report | Export-Csv -Path $OutputPath -NoTypeInformation

Write-Host " "
Write-Host "Inventory report created successfully!" -ForegroundColor Green
Write-Host "Report location: $OutputPath"
