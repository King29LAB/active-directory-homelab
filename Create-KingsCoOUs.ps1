# Create-KingsCoOUs.ps1
# Builds a company-style OU structure for the fictional company "KingsCo"
# in the lab.kings29.local domain. Run on DC01 as LAB\Administrator.

Import-Module ActiveDirectory

$domain = "DC=lab,DC=kings29,DC=local"
$root   = "OU=KingsCo,$domain"

# Top-level company OU
New-ADOrganizationalUnit -Name "KingsCo" -Path $domain

# Second level
"Users","Computers","Groups","Servers" | ForEach-Object {
    New-ADOrganizationalUnit -Name $_ -Path $root
}

# Departments under Users
"IT","HR","Finance","Sales" | ForEach-Object {
    New-ADOrganizationalUnit -Name $_ -Path "OU=Users,$root"
}

# Device types under Computers
"Workstations","Laptops" | ForEach-Object {
    New-ADOrganizationalUnit -Name $_ -Path "OU=Computers,$root"
}

# Show the result
Get-ADOrganizationalUnit -Filter * -SearchBase $root |
    Select-Object Name, DistinguishedName |
    Sort-Object DistinguishedName
