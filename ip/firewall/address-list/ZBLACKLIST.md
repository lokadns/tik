# Install ZBlacklist

## 1. Create a new script
Go to `/system script` and create a new script (e.g., `zblacklist-updater`):

```routeros
# Script: zblacklist-updater

# default: zblacklist.rsc // trimmed: zblacklist_small.rsc
:local url "https://githubusercontent.com";
:local fileName "zblacklist.rsc"; # or save onto your USB drive
:local isError false;

:do {
    # download file
    /tool fetch url=url mode=https dst-path=fileName;
} on-error={
    :set isError true;
}
:delay 10s;

:if (\$isError=true) do={
    :log warning "Fetch \$fileName failed!";
} else={
    # mute log
    /system logging set disabled=yes numbers=0;

    # remove old address-list using timeout (no logs) and wait 30 seconds
    /ip firewall address-list set [find list=ZBlacklist && comment!="manual"] timeout=00:00:02;
    :delay 30s;

    # import a new address-list and wait 15 seconds
    /import file-name=\$fileName verbose=yes;
    :delay 15s;

    # unmute log
    /system logging set disabled=no numbers=0;
    :log warning "ZBlacklist has been updated!";
}
```

## 2. Create scheduler
Go to `/system scheduler` and create two schedules: a routine updater and an on-startup updater.

```routeros
# Example scheduler:
/system scheduler
add name=schedule1 \
    on-event=zblacklist-updater \
    policy=ftp,reboot,read,write,policy,test,password,sniff,sensitive,romon \
    start-time=01:00:00 \
    interval=1d
add name=schedule2 \
    on-event=zblacklist-updater \
    policy=ftp,reboot,read,write,policy,test,password,sniff,sensitive,romon \
    start-time=startup
```

---

# Deploy ZBlacklist
There are many ways to stop attacks on MikroTik. Here is one example using RAW and NAT for blackholing. In my experience, this method significantly reduces and slows down unwanted requests to the router.

## 1. Add blackhole routing table

```routeros
# Create rtab-toBlackhole
/routing table
add name=rtab-toBlackhole disabled=no
```

## 2. Create `/ip/route`

```routeros
# Use a local subnet (e.g., 172.31.255.0/24) as the blackhole IP range, and
# make sure this IP range is not attached to any interface (ether/vlan/bridge)
/ip route
add blackhole disabled=no distance=1 dst-address=172.31.255.0/24 \
    routing-table=rtab-toBlackhole
```

## 3. Utilize ZBlacklist in RAW

```routeros
/ip firewall raw
add action=add-src-to-address-list address-list=XBlacklist \
    address-list-timeout=1h chain=prerouting comment=Blacklist \
    in-interface-list=WAN src-address-list=ZBlacklist disabled=no
add action=add-src-to-address-list address-list=XBlacklist \
    address-list-timeout=30m chain=prerouting comment="FTP/SSH/Telnet/WinBox" \
    in-interface-list=WAN protocol=tcp dst-port=21,22,23,8291 disabled=yes
```

If you want to allow SSH or WinBox access from your local network while blocking it from the internet (WAN), feel free to enable the second rule.

## 4. Add blackholing in NAT

```routeros
/ip firewall nat
add action=dst-nat chain=dstnat comment="Blackhole XBlacklist (subnet 172.31.255.0/24)" \
    src-address-list=XBlacklist to-addresses=172.31.255.2
```

Refer to step 2 above and adjust the target IP address if needed (`to-addresses=172.31.255.2`).

### Diagram
```mermaid
sequenceDiagram
Guest ->> RAW: Knock... knock...
ADDR -->> RAW: ZBlacklist is coming!
RAW -->> ADDR: Add into XBlacklist
Guest ->> NAT: Knock... knock...
ADDR -->> NAT: It's flagged as XBlacklist.
NAT -->> Blackholed (Guest): I'll send it to the Blackhole
Guest -x Blackholed (Guest): Hmmm... why is there no response?
```

---

# Sources
This ZBlacklist is compiled daily from 3 sources:

1. **Joshaven.com** - https://joshaven.com (spamhaus, dshield, and bruteforce)
2. **Cinsscore.com** - https://cinsscore.com/list/ci-badguys.txt
3. **Stamparam IPsum** - https://github.com/stamparm/ipsum (Level 7+)
4. **AbuseIPdb.com** - https://api.abuseipdb.com/api/v2/blacklist (IP4, Confident 100%, 10000 list)

When these sources were first compiled, it generated 17,857 unique IP addresses, though the list can sometimes reach 30K IP addresses. If this is too large for your RouterOS device, choose the small version below.

**Download**: [zblacklist.rsc](https://raw.githubusercontent.com/lokadns/tik/refs/heads/main/ip/firewall/address-list/zblacklist.rsc)

### Small Version
The ZBlacklist small version is compiled daily from the default version above, trimmed randomly to 12K IP addresses.

**Download**: [zblacklist_small.rsc](https://raw.githubusercontent.com/lokadns/tik/refs/heads/main/ip/firewall/address-list/zblacklist_small.rsc)

### Extended Version: Infoblox
The ZBlacklist Extended version is compiled periodically following Infoblox updates. This extended version contains more than 30K unique IP addresses. See https://github.com/infobloxopen/threat-intelligence and their [CSV file](https://raw.githubusercontent.com/infobloxopen/threat-intelligence/refs/heads/main/indicators/combined.csv).
