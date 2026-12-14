# tikfetch

Run neofetch on your Tik, kinda. rsc script that emulates a neofetch-style output. Useful for showing system information as well as showing off.

> [!NOTE]
> This was shamelessly vibecoded using Claude Code.

## Example
```
             MMMMMM               core-rtr01
          MMMMMMMMMMMM            ----------
      MMMMMMMMMMMMMMMMMMMM        OS: RouterOS 7.16.1 (stable)
   MMMMMMMMMMMM  MMMMMMMMMMMM     Host: RB4011iGS+
 MMMMMMMMMMMMM       MMMMMMMMMM   Serial: HD0123ABCDE
 MMMMMMM MMMMMMMMM      MMMMMMM   Firmware: 7.16.1
 MMMMMM      MMMMMM      MMMMMM   Uptime: 12 days, 3 hours, 41 mins
 MMMMMMMMM               MMMMMM   Packages: 1 enabled
 MMMMMM   MMMM    MMMM   MMMMMM   Shell: RouterOS CLI
 MMMMMM   MMMMM   MMMM   MMMMMM   CPU: ARM (4) @ 1400 MHz
 MMMMMM   MMMMM   MMMM   MMMMMM   Arch: arm
 MMMMMMM  MMMMM   MMMM  MMMMMMM   CPU Load: 3%
 MMMMMMMMMMMMMM   MMMMMMMMMMMMM   Memory: 212 MiB / 1024 MiB (20%)
   MMMMMMMMMMMM  MMMMMMMMMMMM     Storage: 23 MiB / 512 MiB (4%)
      MMMMMMMMMMMMMMMMMMMM        Temp: 41C
          MMMMMMMMMMMM            Voltage: 24.1V
             MMMMMM               Interfaces: 6 running / 14 total
                                  Address: 192.168.88.1/24 (bridge)
                                  Gateway: 203.0.113.1
                                  DHCP Leases: 17 bound / 21 total
                                  Connections: 842
                                  Users: 1 logged in
                                  License: level 5
                                  Clock: 2026-12-04 10:22:31
```

## Install

```
/tool fetch url="https://raw.githubusercontent.com/<user>/<repo>/main/tikfetch.rsc"; /import file-name=tikfetch.rsc; /file remove tikfetch.rsc
```

## Options

You can set these before running the script to change its behaviour.

```
:global tikfetchNoColor true   # plain text, no ANSI colours (e.g. for logs)
:global tikfetchNoLogo true    # info only, no ASCII art
```
