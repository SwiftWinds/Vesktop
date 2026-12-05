/*
 * Vesktop, a desktop app aiming to give you a snappier Discord Experience
 * Copyright (c) 2026 Vendicated and Vesktop contributors
 * SPDX-License-Identifier: GPL-3.0-or-later
 */

#import <AppKit/AppKit.h>
#import <CoreGraphics/CoreGraphics.h>
#include <stdio.h>
#include <stdlib.h>

int main(int argc, const char *argv[]) {
    @autoreleasepool {
        // Quartz represents window IDs as pointer-sized values in this array.
        CFMutableArrayRef ids = CFArrayCreateMutable(NULL, argc - 1, NULL);
        for (int i = 1; i < argc; i++) {
            char *end;
            unsigned long id = strtoul(argv[i], &end, 10);
            if (*end || id == 0 || id > UINT32_MAX) {
                CFRelease(ids);
                return 1;
            }
            CFArrayAppendValue(ids, (const void *)(uintptr_t)id);
        }

        NSArray<NSDictionary *> *windows = CFBridgingRelease(CGWindowListCreateDescriptionFromArray(ids));
        CFRelease(ids);
        NSMutableDictionary *owners = [NSMutableDictionary dictionary];
        for (NSDictionary *window in windows) {
            NSNumber *windowID = window[(__bridge NSString *)kCGWindowNumber];
            NSNumber *pid = window[(__bridge NSString *)kCGWindowOwnerPID];
            NSString *bundle = [NSRunningApplication runningApplicationWithProcessIdentifier:pid.intValue].bundleIdentifier;
            if (windowID && pid && bundle) owners[windowID.stringValue] = @{@"bundle": bundle, @"pid": pid};
        }

        NSData *json = [NSJSONSerialization dataWithJSONObject:owners options:0 error:NULL];
        if (!json) return 1;
        return fwrite(json.bytes, 1, json.length, stdout) != json.length;
    }
}
