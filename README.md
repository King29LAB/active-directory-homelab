# Active Directory Home Lab: Windows Server 2025 on Hyper-V

Building a small corporate-style Windows domain at home: an isolated network, a virtualized domain controller, and (next) domain-joined clients, users and Group Policy.

**Status:** Phase 1 complete, with the domain controller online and verified.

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
- Exported the deployment as a PowerShell script: [`Install-ADForest.ps1`](scripts/Install-ADForest.ps1).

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

---

## Key concepts learned
- **Why a DC points DNS to itself:** Active Directory depends on DNS SRV records hosted on the DC.
- **DNS forwarders:** let internal DNS resolve internet names through an upstream server.
- **DSRM (Directory Services Restore Mode):** an offline recovery mode for a DC, protected by a separate local password set during promotion.
- **OU vs. group:** OUs organize objects and receive Group Policy; groups grant permissions.
- **Checkpoints:** point-in-time VM snapshots for safe experimentation (not a backup replacement).

---

## Screenshots

> Add images to a `screenshots/` folder and they will display here.

| | |
| --- | --- |
| ![Server Manager – Local Server](screenshots/01-local-server.png) | ![nslookup and ping](screenshots/02-dns-tests.png) |
| ![Hyper-V checkpoints](screenshots/03-checkpoints.png) | ![AD DS role in Server Manager](screenshots/04-ad-ds-roles.png) |

---

## Roadmap

- [x] Isolated lab network and IP plan
- [x] Hyper-V host and external virtual switch
- [x] Windows Server 2025 domain controller (AD DS + DNS)
- [ ] OUs, users and security groups
- [ ] Windows 11 client VM joined to the domain
- [ ] Group Policy (password policy, drive mapping, USB restrictions)
- [ ] File server with NTFS/share permissions
- [ ] DC time source (NTP) configuration
- [ ] Bulk user creation with PowerShell

---

## Repo structure

```
active-directory-homelab/
├── README.md
├── scripts/
│   └── Install-ADForest.ps1
└── screenshots/
```

*Built by Kingsley Onakofa, Computer Support Specialist student at Athens Technical College.*
