# Create-KingsCoUsers.ps1
# Adds users and one security group per department in the KingsCo OU structure.
# Run on DC01 as LAB\Administrator. You will be asked for a starting password.

Import-Module ActiveDirectory

$base   = "OU=KingsCo,DC=lab,DC=kings29,DC=local"
$upn    = "lab.kings29.local"
$pass   = Read-Host "Starting password for all new users" -AsSecureString

# Department -> list of users (fictional names)
$staff = @{
    "IT"      = @("Mark Allen", "Grace Okoro", "Daniel Reyes")
    "HR"      = @("Linda Hayes", "Samuel Price")
    "Finance" = @("Olivia Grant", "Peter Chan")      # James Blue already exists here
    "Sales"   = @("Kevin Brooks", "Amara Bello", "Lucy Turner")
}

foreach ($dept in $staff.Keys) {
    $userOU  = "OU=$dept,OU=Users,$base"
    $groupName = "GG-$dept"

    # One global security group per department, stored in the Groups OU
    if (-not (Get-ADGroup -Filter "Name -eq '$groupName'")) {
        New-ADGroup -Name $groupName -GroupScope Global -GroupCategory Security `
            -Path "OU=Groups,$base" -Description "$dept department staff"
    }

    foreach ($full in $staff[$dept]) {
        $first, $last = $full -split " "
        $sam = ("$first.$last").ToLower()

        if (-not (Get-ADUser -Filter "SamAccountName -eq '$sam'")) {
            New-ADUser -Name $full -GivenName $first -Surname $last `
                -SamAccountName $sam -UserPrincipalName "$sam@$upn" `
                -Department $dept -Title "$dept Staff" -Company "KingsCo" `
                -Path $userOU -AccountPassword $pass -Enabled $true `
                -ChangePasswordAtLogon $true
        }
        Add-ADGroupMember -Identity $groupName -Members $sam
    }
}

# Put the existing James Blue into the Finance group too
Add-ADGroupMember -Identity "GG-Finance" -Members "james.blue"

# Show the result
Get-ADUser -Filter * -SearchBase "OU=Users,$base" -Properties Department |
    Select-Object Name, SamAccountName, Department |
    Sort-Object Department, Name | Format-Table -AutoSize

Get-ADGroup -Filter * -SearchBase "OU=Groups,$base" |
    ForEach-Object { "{0}: {1} members" -f $_.Name, (Get-ADGroupMember $_).Count }
