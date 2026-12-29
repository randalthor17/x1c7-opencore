// thinkdytcd: keep the ThinkPad DYTC mode in step with the power source.
//   AC power      -> DYTCMode "performance"  (firmware Desk/MMC performance)
//   Battery power -> DYTCMode "balance"
// Reacts to power-source change notifications and re-checks every 60 s
// (covers sleep/wake, where the firmware may reset the mode).
// Talks to YogaSMC's ThinkVPC service; no root needed.
#include <IOKit/IOKitLib.h>
#include <IOKit/ps/IOPowerSources.h>
#include <IOKit/ps/IOPSKeys.h>
#include <CoreFoundation/CoreFoundation.h>
#include <stdio.h>
#include <string.h>
#include <time.h>

static void logmsg(const char *msg) {
    char ts[32]; time_t t = time(NULL);
    strftime(ts, sizeof ts, "%Y-%m-%d %H:%M:%S", localtime(&t));
    printf("%s %s\n", ts, msg); fflush(stdout);
}

static int on_ac(void) {
    CFTypeRef info = IOPSCopyPowerSourcesInfo();
    if (!info) return 1;
    CFStringRef type = IOPSGetProvidingPowerSourceType(info);
    int ac = type && CFStringCompare(type, CFSTR(kIOPMACPowerKey), 0) == kCFCompareEqualTo;
    CFRelease(info);
    return ac;
}

// Current PerfMode string from ThinkVPC's "DYTC" property: "Performance", "Balance", "Quiet".
static void current_mode(io_service_t s, char *buf, size_t n) {
    buf[0] = 0;
    CFTypeRef d = IORegistryEntryCreateCFProperty(s, CFSTR("DYTC"), kCFAllocatorDefault, 0);
    if (d && CFGetTypeID(d) == CFDictionaryGetTypeID()) {
        CFStringRef m = CFDictionaryGetValue(d, CFSTR("PerfMode"));
        if (m) CFStringGetCString(m, buf, n, kCFStringEncodingUTF8);
    }
    if (d) CFRelease(d);
}

static void sync_mode(void) {
    io_service_t s = IOServiceGetMatchingService(kIOMainPortDefault, IOServiceMatching("ThinkVPC"));
    if (!s) { logmsg("ThinkVPC (YogaSMC) not found"); return; }
    int ac = on_ac();
    const char *want = ac ? "Performance" : "Balance";
    char cur[32]; current_mode(s, cur, sizeof cur);
    if (strcmp(cur, want) != 0) {
        CFStringRef k = CFSTR("DYTCMode");
        CFStringRef v = ac ? CFSTR("performance") : CFSTR("balance");
        CFDictionaryRef dict = CFDictionaryCreate(NULL, (const void **)&k, (const void **)&v, 1,
            &kCFTypeDictionaryKeyCallBacks, &kCFTypeDictionaryValueCallBacks);
        kern_return_t r = IORegistryEntrySetCFProperties(s, dict);
        CFRelease(dict);
        char now[32]; current_mode(s, now, sizeof now);
        char msg[160];
        snprintf(msg, sizeof msg, "%s: %s -> %s (requested %s, kr=0x%x)",
                 ac ? "AC" : "Battery", cur[0] ? cur : "?", now[0] ? now : "?", want, r);
        logmsg(msg);
    }
    IOObjectRelease(s);
}

static void ps_changed(void *ctx) { (void)ctx; sync_mode(); }
static void tick(CFRunLoopTimerRef t, void *ctx) { (void)t; (void)ctx; sync_mode(); }

int main(void) {
    logmsg("thinkdytcd started");
    sync_mode();
    CFRunLoopSourceRef src = IOPSNotificationCreateRunLoopSource(ps_changed, NULL);
    if (src) CFRunLoopAddSource(CFRunLoopGetCurrent(), src, kCFRunLoopDefaultMode);
    CFRunLoopTimerRef t = CFRunLoopTimerCreate(NULL, CFAbsoluteTimeGetCurrent() + 60, 60, 0, 0, tick, NULL);
    CFRunLoopAddTimer(CFRunLoopGetCurrent(), t, kCFRunLoopDefaultMode);
    CFRunLoopRun();
    return 0;
}
