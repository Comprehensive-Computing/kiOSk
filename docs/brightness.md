# Screen brightness

Show the current raw brightness, maximum raw brightness, and percentage:

    kiosk-brightness
    kiosk-brightness get

Get only the maximum raw value:

    kiosk-brightness max

Set a raw value from 0 to that maximum:

    kiosk-brightness set VALUE

Set a percentage from 0 to 100. A number alone is also treated as a
percentage:

    kiosk-brightness percent 50
    kiosk-brightness 50

The command uses the tablet's `/sys/class/backlight/intel_backlight` interface.
