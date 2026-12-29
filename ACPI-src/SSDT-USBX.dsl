/*
 * USB power properties for macOS (USBX device).
 *
 * The ThinkPad X1C7 embedded controller is already named EC
 * (\_SB.PCI0.LPCB.EC), so no fake EC device is needed: this table only
 * adds USBX. Values are the ones Dortania uses for MacBookPro SMBIOS.
 */
DefinitionBlock ("", "SSDT", 2, "X1C7", "USBX", 0x00001000)
{
    Scope (\_SB)
    {
        Device (USBX)
        {
            Name (_ADR, Zero)
            Method (_DSM, 4, NotSerialized)
            {
                If ((Arg2 == Zero))
                {
                    Return (Buffer (One) { 0x03 })
                }

                Return (Package (0x08)
                {
                    "kUSBSleepPowerSupply",
                    0x13EC,
                    "kUSBSleepPortCurrentLimit",
                    0x0834,
                    "kUSBWakePowerSupply",
                    0x13EC,
                    "kUSBWakePortCurrentLimit",
                    0x0834
                })
            }

            Method (_STA, 0, NotSerialized)
            {
                If (_OSI ("Darwin"))
                {
                    Return (0x0F)
                }

                Return (Zero)
            }
        }
    }
}
