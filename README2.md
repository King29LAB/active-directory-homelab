# Active Directory Home Lab: Windows Server 2025 on Hyper-V

Building a small corporate-style Windows domain at home: an isolated network, a virtualized domain controller, and (next) domain-joined clients, users and Group Policy.

**Status:** Phase 3 complete. A Windows 11 client (CLIENT01) is joined to the domain, and domain users can sign in to it.

---

## Lab overview

| Item | Details |
| --- | --- |
| Hypervisor host | Lenovo ThinkStation P3 Tiny Gen 2 (Intel Core Ultra 7 265, 32 GB RAM), Windows 11 Pro + Hyper-V |
| Lab router | GL.iNet Slate Plus (GL-A1300), behind the home ISP router |
| Lab switch | TP-Link TL-SG108E (managed) |
| Domain controller | `DC01`, Windows Server 2025 Standard (Evaluation), Gen 2 VM |
| Domain | `lab.kings29.local` (NetBIOS: `LAB`) |
| Forest / domain level | Windows Server 2025 |

### Network topology

```
Internet
   │
ISP router (home network)
   │  WAN
GL.iNet Slate Plus ── 10.10.10.1  (lab gateway, DHCP)
   │  LAN
TP-Link TL-SG108E ── 10.10.10.2
   │
ThinkStation P3 Tiny (Hyper-V host) ── 10.10.10.10
   │  External virtual switch: LabSwitch
   └── DC01 (VM) ── 10.10.10.20  (AD DS + DNS)
```

### IP plan (10.10.10.0/24)

| Device | IP | Assignment |
| --- | --- | --- |
| Slate Plus (gateway) | 10.10.10.1 | Static |
| TL-SG108E switch | 10.10.10.2 | DHCP reservation |
| Hyper-V host | 10.10.10.10 | DHCP reservation |
| DC01 | 10.10.10.20 | Static (set in Windows) |
| DHCP pool | 10.10.10.100 to 10.10.10.249 | Slate DHCP |

---

## What I built (Phase 1)

### 1. Isolated lab network
- Placed the Slate Plus behind the ISP router (double NAT) so lab mistakes can't affect the home network.
- Changed the Slate's LAN from `192.168.8.0/24` to `10.10.10.0/24`.
- Removed stale reservations from the old subnet and created DHCP reservations for the host and the switch.
- Verified with `ipconfig /release`, `ipconfig /renew`, and `ping`.

### 2. Hyper-V setup
- Enabled Hyper-V (Management Tools + Platform) on Windows 11 Pro.
- Created an **External** virtual switch (`LabSwitch`) bound to the Intel I219-LM Ethernet adapter.
- Set default VM and disk folders.

### 3. DC01 virtual machine
- Generation 2 VM: 2 vCPUs, 4 GB RAM, dynamically expanding VHDX, Secure Boot + TPM enabled.
- Installed Windows Server 2025 Standard **(Desktop Experience)**.
- Renamed to `DC01`, set time zone to Eastern, and set static IP `10.10.10.20/24` with gateway `10.10.10.1`.

### 4. Active Directory Domain Services
- Installed the AD DS role and promoted DC01 to a domain controller in a **new forest**, `lab.kings29.local`.
- Integrated DNS server and Global Catalog.
- Exported the deployment as a PowerShell script: [`Install-ADForest.ps1`](Install-ADForest.ps1).

### 5. DNS configuration
- Pointed DC01's preferred DNS at itself (`127.0.0.1`).
- Added a DNS forwarder to the gateway (`10.10.10.1`) for internet name resolution.

### 6. Verification
```powershell
nslookup lab.kings29.local   # → 10.10.10.20 (answered by DC01 itself)
ping google.com              # → 4/4 replies, 0% loss (forwarder working)
```

### 7. Checkpoints (rollback points)
```
Fresh-Installed  →  Before-AD  →  AD-Installed  →  Now
```

---

## Problems I hit and how I fixed them

| Problem | Cause | Fix |
| --- | --- | --- |
| VM booted to PXE / "boot loader failed" | Missed the "Press any key to boot from CD" prompt | Reset the VM and pressed a key immediately |
| Server Core installed by mistake (almost) | Default edition selection has no GUI | Selected **Standard Evaluation (Desktop Experience)** |
| Subnet mask set to `255.0.0.0` | Windows auto-fills a classful mask for 10.x addresses | Manually set `255.255.255.0` and re-verified |
| DHCP range error on the Slate | Reservations still on the old `192.168.8.x` subnet | Deleted old reservations, applied the new LAN IP, then re-added them |
| Reservations kept old IPs | The IP field auto-filled with each device's current address | Edited each reservation to the planned IP |
| Ctrl+Alt+Del went to the host | Host OS captures the key combo | Used the VM toolbar's Ctrl+Alt+Delete button (or Ctrl+Alt+End) |
| Checkpoint names were mixed up | Renamed an existing checkpoint instead of creating a new one | Renamed in order; a new checkpoint always appears just above "Now" |
| "Insufficient privileges" when deleting an OU | OUs are protected from accidental deletion by default | Set `-ProtectedFromAccidentalDeletion $false`, then `Remove-ADOrganizationalUnit` |
| Script could not find a user | Logon name had a typo (`james.blues`) | Renamed it with `Set-ADUser -SamAccountName` and re-ran the group step |
| New users not visible in ADUC | Console had not refreshed | Pressed F5; confirmed location with `Get-ADUser ... DistinguishedName` |
| Domain join failed with a credentials error | Wrong Administrator password typed | Re-entered the correct domain admin credentials |
| Domain user couldn't sign in: "you need the right to sign in through Remote Desktop Services" | Hyper-V Enhanced Session uses RDP, and only admins can RDP by default | Signed in through the basic console; the permanent fix is adding `Domain Users` to the local Remote Desktop Users group |

---

## Key concepts learned
- **Why a DC points DNS to itself:** Active Directory depends on DNS SRV records hosted on the DC.
- **DNS forwarders:** let internal DNS resolve internet names through an upstream server.
- **DSRM (Directory Services Restore Mode):** an offline recovery mode for a DC, protected by a separate local password set during promotion.
- **OU vs. group:** OUs organize objects and receive Group Policy; groups grant permissions.
- **Checkpoints:** point-in-time VM snapshots for safe experimentation (not a backup replacement).

---

## Phase 2: OUs, users and groups (fictional company "KingsCo")

### 1. Company OU structure (PowerShell)
Built with [`Create-KingsCoOUs.ps1`](Create-KingsCoOUs.ps1):

```
lab.kings29.local
└── KingsCo
    ├── Users
    │   ├── IT
    │   ├── HR
    │   ├── Finance
    │   └── Sales
    ├── Computers
    │   ├── Workstations
    │   └── Laptops
    ├── Groups
    └── Servers
```

### 2. Users and security groups (PowerShell)
Built with [`Create-KingsCoUsers.ps1`](Create-KingsCoUsers.ps1):
- 11 users across 4 departments, using a `first.last` naming standard (e.g. `mark.allen@lab.kings29.local`)
- Department, title and company attributes filled in on every account
- Users must change their password at first logon
- One global security group per department, stored in the `Groups` OU

| Group | Members |
| --- | --- |
| GG-IT | 3 |
| GG-HR | 2 |
| GG-Finance | 3 |
| GG-Sales | 3 |

### 3. Cleanup
- Moved a manually created user into the Finance OU and corrected their logon name with `Set-ADUser`
- Removed the first test OUs by turning off **Protect from accidental deletion** and deleting them with PowerShell

---

## Phase 3: Windows 11 client joined to the domain

| Item | Details |
| --- | --- |
| Client VM | `CLIENT01`, Windows 11 Enterprise Evaluation, Gen 2 VM (2 vCPU, 4 GB RAM, TPM enabled) |
| IP | DHCP from the lab router (10.10.10.x) |
| DNS | Manual: `10.10.10.20` (DC01) |
| OU | `KingsCo > Computers > Workstations` |

### Steps
1. Built the CLIENT01 VM on the `LabSwitch` external switch and installed Windows 11 Enterprise.
2. Pointed the client's DNS at DC01 (`10.10.10.20`). The router's DNS doesn't know about the domain, so the join fails without this.
3. Renamed the PC to `CLIENT01` and restarted.
4. Joined `lab.kings29.local` (System Properties > Change > Domain) using the domain Administrator account.
5. Signed in as a domain user, `LAB\james.blue`.
6. Moved the CLIENT01 computer object from the default `Computers` container into `KingsCo > Computers > Workstations`, so future Group Policy can target it.

### Verification
```
C:\Users\james.blue> whoami
lab\james.blue

C:\Users\james.blue> echo %logonserver%
\\DC01
```

![Domain user signed in on CLIENT01](client01-domain-login.png)

---

## Screenshots

| | |
| --- | --- |
| ![Server Manager – Local Server](local-server.png) | ![nslookup and ping](dns-tests.png) |
| ![Hyper-V checkpoints](checkpoints.png) | ![AD DS role in Server Manager](ad-ds-roles.png) |
| ![KingsCo OUs created with PowerShell](kingsco-ous-powershell.png) | ![KingsCo OU structure in ADUC](kingsco-ou-structure.png) |
| ![Users and group membership counts](kingsco-users-groups.png) | |

## Roadmap

- [x] Isolated lab network and IP plan
- [x] Hyper-V host and external virtual switch
- [x] Windows Server 2025 domain controller (AD DS + DNS)
- [x] OUs, users and security groups (KingsCo)
- [x] Windows 11 client VM joined to the domain (CLIENT01)
- [ ] Group Policy (password policy, drive mapping, USB restrictions)
- [ ] File server with NTFS/share permissions
- [ ] DC time source (NTP) configuration
- [x] Bulk user creation with PowerShell

---

## Repo structure

```
active-directory-homelab/
├── README.md
├── Install-ADForest.ps1
├── Create-KingsCoOUs.ps1
├── Create-KingsCoUsers.ps1
└── *.png  (screenshots, incl. client01-domain-login.png)
```

*Built by Kingsley Onakofa, Computer Support Specialist student at Athens Technical College.*
