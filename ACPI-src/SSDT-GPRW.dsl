/*
 * SSDT-GPRW: stop the instant wake from sleep on macOS (GPE 0x6D / 0x0D).
 *
 * On this ThinkPad, devices declare their wake GPE with _PRW, which calls the
 * DSDT method GPRW(GPE, SleepState). The USB device controller (XDCI) wakes
 * macOS immediately after sleep through GPE 0x6D.
 *
 * Needs the config.plist ACPI patch "GPRW to YPRW":
 *   Find 4750525702 ("GPRW", 2 args) -> Replace 5950525702 ("YPRW", 2 args), DSDT only.
 * Do NOT rename to XPRW: this DSDT already has a method called XPRW (0 args, in the
 * Thunderbolt code), and the collision breaks every _PRW on Linux (no wake devices).
 *
 * On macOS, GPE 0x6D and 0x0D get sleep state 0 (cannot wake); every other call,
 * and every call on other OSes, goes to the original method, now called YPRW.
 *
 * The shipped EFI/OC/ACPI/SSDT-GPRW.aml was assembled by hand to match this source
 * byte for byte (99 bytes, OEM "HACK" / "GPRW", compiler INTL 20200925).
 */
DefinitionBlock ("", "SSDT", 2, "HACK", "GPRW", 0x00000000)
{
    External (\YPRW, MethodObj)    // 2 Arguments

    Method (GPRW, 2, NotSerialized)
    {
        If (_OSI ("Darwin"))
        {
            If ((0x6D == Arg0))
            {
                Return (Package (0x02)
                {
                    0x6D,
                    Zero
                })
            }

            If ((0x0D == Arg0))
            {
                Return (Package (0x02)
                {
                    0x0D,
                    Zero
                })
            }
        }

        Return (\YPRW (Arg0, Arg1))
    }
}
