// Prints the Objective-C methods of the given classes, as the running simulator has them.
#import <Foundation/Foundation.h>
#import <objc/runtime.h>
#import <dlfcn.h>
int main(int argc, char **argv) { @autoreleasepool {
    for (NSString *n in @[@"SpringBoardHome", @"SpringBoard", @"SpringBoardFoundation", @"IconServices", @"PaperBoardUI", @"UserNotificationsUIKit", @"ChronoUIServices"]) {
        NSString *root = NSProcessInfo.processInfo.environment[@"SIMULATOR_ROOT"] ?: @"";
        NSString *p = [NSString stringWithFormat:@"%@/System/Library/PrivateFrameworks/%@.framework/%@", root, n, n];
        printf("load %s: %s\n", n.UTF8String, dlopen(p.UTF8String, RTLD_NOW) ? "ok" : dlerror());
    }
    for (int i = 1; i < argc; i++) {
        Class c = objc_getClass(argv[i]);
        printf("## %s : %s\n", argv[i], c ? class_getName(class_getSuperclass(c)) : "MISSING");
        for (int meta = 0; c && meta < 2; meta++) {
            unsigned count; Method *m = class_copyMethodList(meta ? object_getClass(c) : c, &count);
            for (unsigned j = 0; j < count; j++) printf("%c %s %s\n", meta ? '+' : '-', sel_getName(method_getName(m[j])), method_getTypeEncoding(m[j]));
        }
        unsigned count; Ivar *v = c ? class_copyIvarList(c, &count) : NULL;
        for (unsigned j = 0; v && j < count; j++) printf("@ %s %s\n", ivar_getName(v[j]), ivar_getTypeEncoding(v[j]) ?: "");
    }
} }
