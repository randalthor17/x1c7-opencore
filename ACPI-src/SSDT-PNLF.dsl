/*
 * Backlight device for WhateverGreen (Coffee Lake / Whiskey Lake).
 *
 * _UID 0x13 (19) selects the Coffee Lake backlight profile in
 * WhateverGreen. On the X1C7 the iGPU is named VID (not GFX0), so the
 * device is placed under \_SB.PCI0 instead of under the GPU. Only
 * loaded under macOS.
 */
DefinitionBlock ("", "SSDT", 2, "X1C7", "PNLF", 0x00000000)
{
    External (_SB_.PCI0, DeviceObj)

    Scope (\_SB.PCI0)
    {
        Device (PNLF)
        {
            Name (_HID, EisaId ("APP0002"))
            Name (_CID, "backlight")
            Name (_UID, 0x13)

            Method (_STA, 0, NotSerialized)
            {
                If (_OSI ("Darwin"))
                {
                    Return (0x0B)
                }

                Return (Zero)
            }
        }
    }
}
