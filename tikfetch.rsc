# tikfetch - neofetch-style system summary for MikroTik RouterOS 6.x and 7.x
#
# Install (or update): upload this file to the router, then
#   /import file-name=tikfetch.rsc
# That stores it as a system script. Run it with:
#   /system script run tikfetch
#
# Options (set before running, persist until reboot):
#   :global tikfetchNoColor true    -> plain output, no ANSI colours
#   :global tikfetchNoLogo true     -> info only, no ASCII art
#
# Anything that differs between v6 and v7 (or may be missing because a package
# is not installed) is run through :parse inside on-error, so a menu that does
# not exist on this version cannot break the whole script at parse time.

/system script remove [find name="tikfetch"]
/system script add name="tikfetch" policy=read,test comment="neofetch-style system summary" source={
:global tikfetchNoColor
:global tikfetchNoLogo

# ---------- helpers ----------

# Run a RouterOS expression safely; returns "" if the menu/property is missing.
:local safe do={
  :local r ""
  :do { :set r [[:parse (":return [" . $1 . "]")]] } on-error={ :set r "" }
  :if ([:typeof $r] = "nil") do={ :set r "" }
  :return $r
}

# Right-pad a string with spaces to a given width.
:local pad do={
  :local s [:tostr $1]
  :local w [:tonum $2]
  :while ([:len $s] < $w) do={ :set s ($s . " ") }
  :return $s
}

# Human readable size from bytes.
:local fmtSize do={
  :local b [:tonum $1]
  :if ($b >= 1073741824) do={
    :local t ($b * 10 / 1073741824)
    :return (($t / 10) . "." . ($t % 10) . " GiB")
  }
  :if ($b >= 1048576) do={ :return (($b / 1048576) . " MiB") }
  :return (($b / 1024) . " KiB")
}

# Format one "Label: value" line.
:local ln do={ :return ($3 . $1 . $4 . ": " . $2) }

# Is a value present (not empty / nil)?
:local has do={ :return ([:len [:tostr $1]] > 0) }

# ---------- colours ----------
:local esc "\1B["
:local cRst ($esc . "0m")
:local cLab ($esc . "1;34m")
:local cHead ($esc . "1;36m")
:local cLogoA ($esc . "1;36m")
:local cLogoB ($esc . "1;34m")
:local cDim ($esc . "2m")
:if ($tikfetchNoColor = true) do={
  :set cRst ""; :set cLab ""; :set cHead ""; :set cLogoA ""; :set cLogoB ""; :set cDim ""
}

# ---------- gather ----------
:local ver [/system resource get version]
:local major [:tonum [:pick $ver 0 [:find $ver "."]]]

:local identity [/system identity get name]

:local board [/system resource get board-name]
:local model [$safe "/system routerboard get model"]
:if (![$has $model]) do={ :set model $board }

:local fwCur [$safe "/system routerboard get current-firmware"]
:local fwUpg [$safe "/system routerboard get upgrade-firmware"]
:local serial [$safe "/system routerboard get serial-number"]

:local arch [$safe "/system resource get architecture-name"]
:local cpu [/system resource get cpu]
:local cpuCount [/system resource get cpu-count]
:local cpuFreq [$safe "/system resource get cpu-frequency"]
:local cpuLoad [/system resource get cpu-load]

:local memFree [/system resource get free-memory]
:local memTotal [/system resource get total-memory]
:local hddFree [$safe "/system resource get free-hdd-space"]
:local hddTotal [$safe "/system resource get total-hdd-space"]

# Uptime: "1w2d03:04:05" -> "9 days, 3 hours, 4 mins"
:local up [:tostr [/system resource get uptime]]
:local days 0
:local p [:find $up "w"]
:if ([:typeof $p] != "nil") do={
  :set days ([:tonum [:pick $up 0 $p]] * 7)
  :set up [:pick $up ($p + 1) [:len $up]]
}
:set p [:find $up "d"]
:if ([:typeof $p] != "nil") do={
  :set days ($days + [:tonum [:pick $up 0 $p]])
  :set up [:pick $up ($p + 1) [:len $up]]
}
:local hrs ([:tonum [:pick $up 0 1]] * 10 + [:tonum [:pick $up 1 2]])
:local mins ([:tonum [:pick $up 3 4]] * 10 + [:tonum [:pick $up 4 5]])
:local uptime ""
:if ($days > 0) do={
  :set uptime ($days . " day")
  :if ($days != 1) do={ :set uptime ($uptime . "s") }
  :set uptime ($uptime . ", ")
}
:if ($days > 0 || $hrs > 0) do={
  :set uptime ($uptime . $hrs . " hour")
  :if ($hrs != 1) do={ :set uptime ($uptime . "s") }
  :set uptime ($uptime . ", ")
}
:set uptime ($uptime . $mins . " min")
:if ($mins != 1) do={ :set uptime ($uptime . "s") }

:local pkgs [:len [/system package find where disabled=no]]

:local license [$safe "/system license get nlevel"]
:if ([$has $license]) do={
  :set license ("level " . $license)
} else={
  :set license [$safe "/system license get level"]
}

# Health: v6 exposes properties directly, v7 exposes a list of named sensors.
:local temp ""
:local volt ""
:local tempSrc
:local voltSrc
:if ($major >= 7) do={
  :set tempSrc {"cpu-temperature";"temperature";"board-temperature1";"switch-temperature"}
  :set voltSrc {"voltage";"psu1-voltage";"psu2-voltage"}
  :foreach n in=$tempSrc do={
    :if (![$has $temp]) do={ :set temp [$safe ("/system health get [find where name=\"" . $n . "\"] value")] }
  }
  :foreach n in=$voltSrc do={
    :if (![$has $volt]) do={ :set volt [$safe ("/system health get [find where name=\"" . $n . "\"] value")] }
  }
} else={
  :set tempSrc {"cpu-temperature";"temperature"}
  :foreach n in=$tempSrc do={
    :if (![$has $temp]) do={ :set temp [$safe ("/system health get " . $n)] }
  }
  :set volt [$safe "/system health get voltage"]
}

:local ifRun [:len [/interface find where running=yes]]
:local ifAll [:len [/interface find]]

:local gw [$safe "/ip route get [:pick [find where dst-address=0.0.0.0/0 active=yes] 0] gateway"]
:local pubIp [$safe "/ip cloud get public-address"]

:local dhcpServers [$safe ":len [/ip dhcp-server find]"]
:local leases [$safe ":len [/ip dhcp-server lease find]"]
:local leasesBound [$safe ":len [/ip dhcp-server lease find where status=bound]"]

# Wireless clients across whichever wireless stacks exist on this box.
:local wlan 0
:local wlanFound false
:foreach m in={"/interface wireless registration-table";"/interface wifiwave2 registration-table";"/interface wifi registration-table";"/caps-man registration-table"} do={
  :local c [$safe (":len [" . $m . " find]")]
  :if ([:typeof $c] = "num") do={ :set wlan ($wlan + $c); :set wlanFound true }
}

:local conns [$safe "/ip firewall connection tracking get total-entries"]
:local users [:len [/user active find]]
:local date [/system clock get date]
:local time [/system clock get time]

# ---------- build info lines ----------
:local info ({})
:set info ($info, ($cHead . $identity . $cRst))
:local ul ""
:for i from=1 to=[:len $identity] do={ :set ul ($ul . "-") }
:set info ($info, $ul)

:set info ($info, [$ln "OS" ("RouterOS " . $ver) $cLab $cRst])
:set info ($info, [$ln "Host" $model $cLab $cRst])
:if ($board != $model) do={ :set info ($info, [$ln "Board" $board $cLab $cRst]) }
:if ([$has $serial]) do={ :set info ($info, [$ln "Serial" $serial $cLab $cRst]) }
:if ([$has $fwCur]) do={
  :local fw $fwCur
  :if ([$has $fwUpg] && $fwUpg != $fwCur) do={ :set fw ($fw . " (" . $fwUpg . " available)") }
  :set info ($info, [$ln "Firmware" $fw $cLab $cRst])
}
:set info ($info, [$ln "Uptime" $uptime $cLab $cRst])
:set info ($info, [$ln "Packages" ($pkgs . " enabled") $cLab $cRst])
:set info ($info, [$ln "Shell" "RouterOS CLI" $cLab $cRst])

:local cpuStr ($cpu . " (" . $cpuCount . ")")
:if ([$has $cpuFreq] && [:tonum $cpuFreq] > 0) do={ :set cpuStr ($cpuStr . " @ " . $cpuFreq . " MHz") }
:set info ($info, [$ln "CPU" $cpuStr $cLab $cRst])
:if ([$has $arch]) do={ :set info ($info, [$ln "Arch" $arch $cLab $cRst]) }
:set info ($info, [$ln "CPU Load" ($cpuLoad . "%") $cLab $cRst])

:local memUsed ($memTotal - $memFree)
:set info ($info, [$ln "Memory" ([$fmtSize $memUsed] . " / " . [$fmtSize $memTotal] . " (" . ($memUsed * 100 / $memTotal) . "%)") $cLab $cRst])
:if ([$has $hddTotal] && [:tonum $hddTotal] > 0) do={
  :local hddUsed ($hddTotal - $hddFree)
  :set info ($info, [$ln "Storage" ([$fmtSize $hddUsed] . " / " . [$fmtSize $hddTotal] . " (" . ($hddUsed * 100 / $hddTotal) . "%)") $cLab $cRst])
}
:if ([$has $temp]) do={ :set info ($info, [$ln "Temp" ($temp . "C") $cLab $cRst]) }
:if ([$has $volt]) do={ :set info ($info, [$ln "Voltage" ($volt . "V") $cLab $cRst]) }

:set info ($info, [$ln "Interfaces" ($ifRun . " running / " . $ifAll . " total") $cLab $cRst])
:local addrCount 0
:foreach a in=[/ip address find where disabled=no] do={
  :if ($addrCount < 3) do={
    :set info ($info, [$ln "Address" ([/ip address get $a address] . " (" . [/ip address get $a interface] . ")") $cLab $cRst])
  }
  :set addrCount ($addrCount + 1)
}
:if ($addrCount > 3) do={ :set info ($info, ($cDim . "            +" . ($addrCount - 3) . " more" . $cRst)) }
:if ([$has $gw]) do={ :set info ($info, [$ln "Gateway" [:tostr $gw] $cLab $cRst]) }
:if ([$has $pubIp]) do={ :set info ($info, [$ln "Public IP" $pubIp $cLab $cRst]) }
:if ([$has $dhcpServers] && $dhcpServers > 0) do={ :set info ($info, [$ln "DHCP Leases" ($leasesBound . " bound / " . $leases . " total") $cLab $cRst]) }
:local wlanIfs [:len [/interface find where type~"wlan|wifi|cap"]]
:if ($wlanFound && ($wlan > 0 || $wlanIfs > 0)) do={ :set info ($info, [$ln "WLAN Clients" $wlan $cLab $cRst]) }
:if ([$has $conns]) do={ :set info ($info, [$ln "Connections" $conns $cLab $cRst]) }
:set info ($info, [$ln "Users" ($users . " logged in") $cLab $cRst])
:if ([$has $license]) do={ :set info ($info, [$ln "License" $license $cLab $cRst]) }
:set info ($info, [$ln "Clock" ($date . " " . $time) $cLab $cRst])

:if ($tikfetchNoColor != true) do={
  :set info ($info, " ")
  :local bar1 ""
  :local bar2 ""
  :for c from=0 to=7 do={
    :set bar1 ($bar1 . $esc . "4" . $c . "m   ")
    :set bar2 ($bar2 . $esc . "10" . $c . "m   ")
  }
  :set info ($info, ($bar1 . $cRst))
  :set info ($info, ($bar2 . $cRst))
}

# ---------- logo ----------
:local logo ({})
:local logoSplit 0
:local logoW 0
:if ($tikfetchNoLogo != true) do={
  :set logo ($logo, "             MMMMMM")
  :set logo ($logo, "          MMMMMMMMMMMM")
  :set logo ($logo, "      MMMMMMMMMMMMMMMMMMMM")
  :set logo ($logo, "   MMMMMMMMMMMM  MMMMMMMMMMMM")
  :set logo ($logo, " MMMMMMMMMMMMM       MMMMMMMMMM")
  :set logo ($logo, " MMMMMMM MMMMMMMMM      MMMMMMM")
  :set logo ($logo, " MMMMMM      MMMMMM      MMMMMM")
  :set logo ($logo, " MMMMMMMMM               MMMMMM")
  :set logo ($logo, " MMMMMM   MMMM    MMMM   MMMMMM")
  :set logo ($logo, " MMMMMM   MMMMM   MMMM   MMMMMM")
  :set logo ($logo, " MMMMMM   MMMMM   MMMM   MMMMMM")
  :set logo ($logo, " MMMMMMM  MMMMM   MMMM  MMMMMMM")
  :set logo ($logo, " MMMMMMMMMMMMMM   MMMMMMMMMMMMM")
  :set logo ($logo, "   MMMMMMMMMMMM  MMMMMMMMMMMM")
  :set logo ($logo, "      MMMMMMMMMMMMMMMMMMMM")
  :set logo ($logo, "          MMMMMMMMMMMM")
  :set logo ($logo, "             MMMMMM")
  :set logoSplit 17
  :set logoW 34
}

# ---------- render ----------
:put ""
:local n [:len $logo]
:if ([:len $info] > $n) do={ :set n [:len $info] }
:for i from=0 to=($n - 1) do={
  :local l ""
  :local r ""
  :if ($i < [:len $logo]) do={ :set l [:pick $logo $i] }
  :if ($i < [:len $info]) do={ :set r [:pick $info $i] }
  :if ($logoW > 0) do={
    :local col $cLogoA
    :if ($i >= $logoSplit) do={ :set col $cLogoB }
    :put ($col . [$pad $l $logoW] . $cRst . $r)
  } else={
    :put $r
  }
}
:put ""
}
:put "tikfetch installed. Run it with: /system script run tikfetch"
