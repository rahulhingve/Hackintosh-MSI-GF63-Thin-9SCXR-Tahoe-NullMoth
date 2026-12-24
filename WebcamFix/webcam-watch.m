// Instant, 0% CPU IOKit watcher for SunplusIT HD Webcam (0x5986:0x211b)
// Automatically re-applies auto-exposure-priority=1 on boot, wake, and MSI Fn+F6 re-attach.
#import <Foundation/Foundation.h>
#import <IOKit/IOKitLib.h>
#import <IOKit/usb/IOUSBLib.h>
#include <spawn.h>
#include <sys/wait.h>
#include <unistd.h>

extern char **environ;

static NSString *gUvcBin = nil;
static NSString *gLogFile = nil;
static IONotificationPortRef gNotifyPort = NULL;
static io_iterator_t gAddedIter = 0;

static void writeLog(NSString *msg) {
    NSDateFormatter *df = [[NSDateFormatter alloc] init];
    df.dateFormat = @"yyyy-MM-dd HH:mm:ss";
    NSString *line = [NSString stringWithFormat:@"%@ %@\n", [df stringFromDate:[NSDate date]], msg];
    NSData *data = [line dataUsingEncoding:NSUTF8StringEncoding];
    NSFileManager *fm = [NSFileManager defaultManager];
    if (![fm fileExistsAtPath:gLogFile]) {
        [data writeToFile:gLogFile atomically:YES];
        return;
    }
    NSFileHandle *fh = [NSFileHandle fileHandleForWritingAtPath:gLogFile];
    if (fh) {
        [fh seekToEndOfFile];
        [fh writeData:data];
        [fh closeFile];
    }
}

static int runUvc(NSArray<NSString *> *args, NSString **outStr) {
    NSTask *task = [[NSTask alloc] init];
    task.executableURL = [NSURL fileURLWithPath:gUvcBin];
    task.arguments = args;
    NSPipe *pipe = [NSPipe pipe];
    task.standardOutput = pipe;
    task.standardError = [NSPipe pipe];
    NSError *err = nil;
    if (![task launchAndReturnError:&err]) {
        return -1;
    }
    [task waitUntilExit];
    if (outStr) {
        NSData *d = [[pipe fileHandleForReading] readDataToEndOfFile];
        NSString *s = [[NSString alloc] initWithData:d encoding:NSUTF8StringEncoding];
        *outStr = [s stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceAndNewlineCharacterSet]];
    }
    return task.terminationStatus;
}

static void applyFix(const char *reason) {
    for (int i = 1; i <= 12; i++) {
        NSString *val = nil;
        if (runUvc(@[@"-V", @"0x5986:0x211b", @"-o", @"auto-exposure-priority"], &val) == 0 &&
            [val isEqualToString:@"1"]) {
            if (i > 1) {
                writeLog([NSString stringWithFormat:@"OK (%s): already 1 (attempt %d)", reason, i]);
            }
            return;
        }
        runUvc(@[@"-V", @"0x5986:0x211b", @"-s", @"auto-exposure-priority=1"], NULL);
        NSString *after = nil;
        if (runUvc(@[@"-V", @"0x5986:0x211b", @"-o", @"auto-exposure-priority"], &after) == 0 &&
            [after isEqualToString:@"1"]) {
            writeLog([NSString stringWithFormat:@"OK (%s): auto-exposure-priority set to 1 (attempt %d, was '%@')",
                      reason, i, val ?: @"unset"]);
            return;
        }
        usleep(500000); // 0.5s
    }
    writeLog([NSString stringWithFormat:@"WARN (%s): failed to set auto-exposure-priority=1", reason]);
}

static void onDeviceAdded(void *refCon, io_iterator_t iterator) {
    io_service_t service;
    BOOL sawDevice = NO;
    while ((service = IOIteratorNext(iterator))) {
        sawDevice = YES;
        IOObjectRelease(service);
    }
    if (sawDevice) {
        // Brief settle so UVC control interface is ready immediately after Fn+F6 re-attach
        usleep(300000);
        applyFix("usb-attach");
    }
}

int main(int argc, const char *argv[]) {
    @autoreleasepool {
        NSString *home = NSHomeDirectory();
        gUvcBin = [home stringByAppendingPathComponent:@".local/bin/uvc-util"];
        gLogFile = [home stringByAppendingPathComponent:@"Library/Logs/webcamfix.log"];

        CFMutableDictionaryRef match = IOServiceMatching("IOUSBHostDevice");
        int vid = 0x5986;
        int pid = 0x211b;
        CFNumberRef vidNum = CFNumberCreate(kCFAllocatorDefault, kCFNumberIntType, &vid);
        CFNumberRef pidNum = CFNumberCreate(kCFAllocatorDefault, kCFNumberIntType, &pid);
        CFDictionarySetValue(match, CFSTR(kUSBVendorID), vidNum);
        CFDictionarySetValue(match, CFSTR(kUSBProductID), pidNum);
        CFRelease(vidNum);
        CFRelease(pidNum);

        gNotifyPort = IONotificationPortCreate(kIOMainPortDefault);
        CFRunLoopAddSource(CFRunLoopGetCurrent(),
                           IONotificationPortGetRunLoopSource(gNotifyPort),
                           kCFRunLoopDefaultMode);

        kern_return_t kr = IOServiceAddMatchingNotification(
            gNotifyPort,
            kIOFirstMatchNotification,
            match,
            onDeviceAdded,
            NULL,
            &gAddedIter
        );
        if (kr != KERN_SUCCESS) {
            writeLog([NSString stringWithFormat:@"ERROR: IOServiceAddMatchingNotification failed: 0x%x", kr]);
            return 1;
        }

        // Drain initial iterator (arms notification) and apply fix immediately on startup
        writeLog(@"webcam-watch started (0% CPU instant IOKit watcher for 0x5986:0x211b)");
        onDeviceAdded(NULL, gAddedIter);

        CFRunLoopRun();
    }
    return 0;
}
