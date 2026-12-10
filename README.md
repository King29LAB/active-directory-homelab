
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
Use Control + Shift + m to toggle the tab key moving focus. Alternatively, use esc then tab to move to the next interactive element on the page.
No file chosen
Attach files by dragging & dropping, selecting or pasting them.
King29LAB
active-directory-homelab
Repository navigation
Code
Issues
Pull requests
Agents
Actions
Projects
Wiki
Security and quality
Insights
Settings
Files
Go to file
t
T
Install-ADForest.ps1
README.md
README2.md
ad-ds-roles.png
checkpoints.png
dns-tests.png
local-server.png
active-directory-homelab
/
README2.md
in
main

Edit

Preview
Indent mode

Spaces
Indent size

2
Line wrap mode

Soft wrap
Editing README2.md file contents
1
2
3
4
5
6
7
8
9
10
11
12
13
14
15
16
17
18
19
20
21
22
23
24
25
26
27
28
29
30
31
32
33
34
35
36
37
38
39
40
41
42
43
44
45
46
47
48
49
50
51
52
53
54
55
56
57
58
59
60
61
62
63
64
65
66
67
68
69
70
71
72
73
74
75
76
77
78
79
80
81
82
83
84
85
86
87
88
89
90
91
92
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
Use Control + Shift + m to toggle the tab key moving focus. Alternatively, use esc then tab to move to the next interactive element on the page.
No file chosen
Attach files by dragging & dropping, selecting or pasting them.

