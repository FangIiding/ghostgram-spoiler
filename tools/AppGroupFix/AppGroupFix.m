// AppGroupFix.m — Minimal, zero-dependency App Group sandbox fallback dylib for sideloaded iOS apps.
//
// When an app is signed with a wildcard / personal certificate that lacks App Group entitlements,
// -[NSFileManager containerURLForSecurityApplicationGroupIdentifier:] returns nil, causing
// Telegram / Ghostgram to abort launch with a white screen ("Error 2").
//
// This dylib hooks only Apple's Foundation APIs via <objc/runtime.h> (no CydiaSubstrate / ElleKit):
//   1. If the real App Group container exists (TrollStore / TestFlight / explicit App ID), it is
//      returned untouched.
//   2. Only when the real container is nil does it fall back to:
//      <Sandbox>/Library/Application Support/AppGroupFallback
//   3. When the real App Group is unavailable, -[NSURLSessionConfiguration setSharedContainerIdentifier:]
//      clears the shared container identifier so background URL sessions remain functional.

#import <Foundation/Foundation.h>
#import <objc/runtime.h>

typedef NSURL *(*GGContainerURLIMP)(id, SEL, NSString *);
typedef void (*GGSetSharedContainerIMP)(id, SEL, NSString *);

static GGContainerURLIMP sOrigContainerURL = NULL;
static GGSetSharedContainerIMP sOrigSetSharedContainer = NULL;

static NSURL *gg_fallbackAppGroupURL(void) {
    NSFileManager *fm = [NSFileManager defaultManager];
    NSArray<NSURL *> *urls = [fm URLsForDirectory:NSApplicationSupportDirectory
                                        inDomains:NSUserDomainMask];
    NSURL *base = urls.firstObject;
    if (base == nil) {
        NSString *path = [NSHomeDirectory() stringByAppendingPathComponent:@"Library/Application Support"];
        base = [NSURL fileURLWithPath:path isDirectory:YES];
    }
    NSURL *fallback = [base URLByAppendingPathComponent:@"AppGroupFallback" isDirectory:YES];
    [fm createDirectoryAtURL:fallback
 withIntermediateDirectories:YES
                  attributes:nil
                       error:nil];
    return fallback;
}

static NSURL *gg_swizzledContainerURL(id self, SEL _cmd, NSString *groupIdentifier) {
    if (sOrigContainerURL != NULL) {
        NSURL *realURL = sOrigContainerURL(self, _cmd, groupIdentifier);
        if (realURL != nil) {
            return realURL;
        }
    }
    return gg_fallbackAppGroupURL();
}

static void gg_swizzledSetSharedContainerIdentifier(id self, SEL _cmd, NSString *identifier) {
    if (identifier.length > 0 && sOrigContainerURL != NULL) {
        NSURL *realURL = sOrigContainerURL(
            [NSFileManager defaultManager],
            @selector(containerURLForSecurityApplicationGroupIdentifier:),
            identifier
        );
        if (realURL == nil) {
            if (sOrigSetSharedContainer != NULL) {
                sOrigSetSharedContainer(self, _cmd, nil);
            }
            return;
        }
    }
    if (sOrigSetSharedContainer != NULL) {
        sOrigSetSharedContainer(self, _cmd, identifier);
    }
}

__attribute__((constructor))
static void gg_installAppGroupFix(void) {
    static dispatch_once_t onceToken;
    dispatch_once(&onceToken, ^{
        SEL containerSel = @selector(containerURLForSecurityApplicationGroupIdentifier:);
        Method fmMethod = class_getInstanceMethod([NSFileManager class], containerSel);
        if (fmMethod != NULL) {
            sOrigContainerURL = (GGContainerURLIMP)method_setImplementation(fmMethod, (IMP)gg_swizzledContainerURL);
        }

        // NSURLSessionConfiguration is a class cluster; hook the concrete runtime class.
        SEL sharedSel = @selector(setSharedContainerIdentifier:);
        Class cfgClass = object_getClass([NSURLSessionConfiguration defaultSessionConfiguration]);
        Method cfgMethod = class_getInstanceMethod(cfgClass, sharedSel);
        if (cfgMethod == NULL) {
            cfgMethod = class_getInstanceMethod([NSURLSessionConfiguration class], sharedSel);
        }
        if (cfgMethod != NULL) {
            sOrigSetSharedContainer = (GGSetSharedContainerIMP)method_setImplementation(
                cfgMethod,
                (IMP)gg_swizzledSetSharedContainerIdentifier
            );
        }
    });
}
