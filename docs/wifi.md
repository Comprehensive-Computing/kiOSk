# Wi-Fi

The image attempts to connect to the SSID configured under `wifi` in
`config.json`. Leave its password empty for an open network. A configured
password is included in the image and can be extracted by anyone with the
image.

From an [SSH session](ssh-access.md) or the [local admin console](local-console.md),
use these NetworkManager shortcuts:

| Task | Command |
| --- | --- |
| List nearby networks | `kiosk-wifi list` |
| Show network device status | `kiosk-wifi status` |
| Connect to a protected network | `kiosk-wifi connect "Network Name" "Password"` |
| Connect to an open network | `kiosk-wifi open "Network Name"` |
| Show saved connections | `kiosk-wifi connections` |
| Forget a connection | `kiosk-wifi forget "Connection Name"` |
| Connect to a hidden open network | `kiosk-wifi hidden "Hidden Network Name"` |
| Connect to a hidden WPA/WPA2-Personal network | `kiosk-wifi hidden "Hidden Network Name" "Password"` |

NetworkManager saves these connections for automatic reconnection. Enterprise
networks need a separately configured profile. The shortcuts wrap `nmcli`,
which can also be used directly:

    nmcli device wifi list
    sudo nmcli device wifi connect "Your WiFi Name" password "YourPassword"
    sudo nmcli device wifi connect "Open Network Name"
