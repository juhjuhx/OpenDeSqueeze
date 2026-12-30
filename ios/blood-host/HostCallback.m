#import <Foundation/Foundation.h>
#import <stdint.h>

// The Blood callback occurs inside the UIKit host's synchronous render/event
// lease. Copy before returning and enqueue outside the lease; never re-enter it.
void ods_ios_host_command(uint64_t handle, uint32_t command, const uint8_t *bytes, uint64_t len) {
    (void)handle;
    if (![NSThread isMainThread] || (command != 1 && command != 2) || len > 1024 || (len && !bytes)) return;
    NSString *payload = len ? [[NSString alloc] initWithBytes:bytes length:(NSUInteger)len encoding:NSUTF8StringEncoding] : @"";
    if (!payload) return;
    dispatch_async(dispatch_get_main_queue(), ^{
        [NSNotificationCenter.defaultCenter postNotificationName:@"ODSNativeBloodCommand" object:nil
            userInfo:@{@"command": @(command), @"payload": payload}];
    });
}
