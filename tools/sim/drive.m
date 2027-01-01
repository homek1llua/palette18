// Drives the Home Screen from the test workflow: notifyutil -p p18.<step>.
#import "../../src/customization/P18CustomizationController.h"
#import "../../src/customization/P18HomeScreenConfiguration.h"
#import "../../src/private/SpringBoard.h"
#import "../../src/private/SpringBoardHome.h"
#import "../../src/private/IconRendering.h"
#import <Metal/Metal.h>
#import <execinfo.h>
#import <fcntl.h>
#import <notify.h>
#import <objc/message.h>
#import <signal.h>
#import <unistd.h>

@interface P18CustomizationController (Drive)
@property (nonatomic, weak) id picker;
@property (nonatomic, readonly) P18HomeScreenConfiguration *configuration;
- (void)customizationViewController:(id)controller didSelectStyle:(P18HomeScreenStyle)style;
- (void)customizationViewController:(id)controller didSelectLargeIcons:(BOOL)large;
@end

static void on(const char *name, void (^step)(SBHIconManager *, P18CustomizationController *)) {
    int token;
    notify_register_dispatch(name, &token, dispatch_get_main_queue(), ^(__unused int t) {
        SBHIconManager *manager = [[NSClassFromString(@"SBIconController") sharedInstanceIfExists] iconManager];
        P18CustomizationController *controller = [P18CustomizationController controllerForIconManager:manager];
        NSLog(@"P18DRIVE %s manager=%@ controller=%@", name, manager, controller);
        step(manager, controller);
    });
}

static void menu(UIView *view) {
    if ([view isKindOfClass:NSClassFromString(@"SBRootFolderView")]) {
        for (UIAction *item in [(SBRootFolderView *)view editMenu].children)
            NSLog(@"P18DRIVE menu item: %@", item.title);
    }
    for (UIView *child in view.subviews) menu(child);
}

static UIButton *editButton(UIView *view) {
    if ([view isKindOfClass:NSClassFromString(@"SBRootFolderView")])
        return [view respondsToSelector:@selector(editMenuButton)] ? [(SBRootFolderView *)view editMenuButton] : [(SBRootFolderView *)view widgetButton];
    for (UIView *child in view.subviews) { UIButton *found = editButton(child); if (found) return found; }
    return nil;
}

static NSString *corner(UIImage *image) {
    if (!image.CGImage) return @"-";
    uint8_t p[4] = {0};
    CGColorSpaceRef space = CGColorSpaceCreateDeviceRGB();
    CGContextRef c = CGBitmapContextCreate(p, 1, 1, 8, 4, space, kCGImageAlphaPremultipliedLast);
    CGContextTranslateCTM(c, -1, -1);
    CGContextDrawImage(c, CGRectMake(0, 0, CGImageGetWidth(image.CGImage), CGImageGetHeight(image.CGImage)), image.CGImage);
    CGContextRelease(c); CGColorSpaceRelease(space);
    return [NSString stringWithFormat:@"%zu/%d,%d,%d,%d", CGImageGetWidth(image.CGImage), p[0], p[1], p[2], p[3]];
}

static void crashed(int signal) {
    void *frames[60]; int count = backtrace(frames, 60);
    const char *path = getenv("P18_ROOT"); char file[1024]; snprintf(file, sizeof file, "%s/../out/crash.txt", path ?: "/tmp");
    int fd = open(file, O_WRONLY | O_CREAT | O_APPEND, 0644); dprintf(fd, "== signal %d\n", signal);
    backtrace_symbols_fd(frames, count, fd); close(fd); _exit(1);
}

static void images(UIView *view) {
    if ([view isKindOfClass:NSClassFromString(@"SBIconImageView")]) {
        SBIconImageView *image = (id)view;
        SBIcon *icon = image.icon;
        SBHIconImageCache *cache = image.iconImageCache ?: [[NSClassFromString(@"SBIconController") sharedInstanceIfExists] iconManager].iconImageCache;
        NSMutableString *options = [NSMutableString string];
        for (NSUInteger bit = 0; bit <= 8; bit = bit ? bit * 2 : 1)
            [options appendFormat:@" o%lu=%@", (unsigned long)bit, corner([cache cachedImageForIcon:icon imageAppearance:[NSClassFromString(@"SBHIconImageAppearance") lightAppearance] options:bit])];
        NSLog(@"P18DRIVE cache=%@ info=%@", cache.class, NSStringFromCGSize(cache.iconImageInfo.size));
        NSLog(@"P18DRIVE icon %@ view=%@ displayed=%@ flat=%@ unmasked=%@%@ appearance=%@", icon.applicationBundleID, view.class,
              corner(image.displayedImage), corner([cache cachedImageForIcon:icon]), corner([cache cachedUnmaskedImageForIcon:icon]), options, image.effectiveIconImageAppearance);
    }
    for (UIView *child in view.subviews) images(child);
}

__attribute__((constructor)) static void start(void) {
    if (![NSBundle.mainBundle.bundleIdentifier isEqualToString:@"com.apple.springboard"]) return;
    NSLog(@"P18DRIVE loaded in SpringBoard, metal=%@", MTLCreateSystemDefaultDevice().name);
    for (int i = 0; i < 6; i++) signal((int[]){SIGABRT, SIGSEGV, SIGBUS, SIGTRAP, SIGILL, SIGFPE}[i], crashed);
    on("p18.edit", ^(SBHIconManager *m, P18CustomizationController *c) { m.editing = YES; });
    for (int type = 0; type < 4; type++)
        on([NSString stringWithFormat:@"p18.text%d", type].UTF8String, ^(SBHIconManager *m, P18CustomizationController *c) {
            m.editing = YES;
            SBTitledHomeScreenButton *button = (id)editButton(m.rootViewController.view);
            NSLog(@"P18DRIVE edit button type=%ld content=%@ %@", (long)button.type, [button valueForKey:@"content"], button);
            button.type = type; [button setContent:@"Edit"]; [button.superview setNeedsLayout];
            NSLog(@"P18DRIVE now type=%ld content=%@", (long)button.type, [button valueForKey:@"content"]);
        });
    on("p18.menu", ^(SBHIconManager *m, P18CustomizationController *c) { [editButton(m.rootViewController.view) performPrimaryAction]; });
    on("p18.close", ^(SBHIconManager *m, P18CustomizationController *c) {
        [editButton(m.rootViewController.view).contextMenuInteraction dismissMenu];
        [m.rootViewController dismissViewControllerAnimated:NO completion:nil];
    });
    on("p18.page", ^(SBHIconManager *m, P18CustomizationController *c) {
        id root = [c valueForKey:@"rootController"];
        SEL page = NSSelectorFromString(@"setCurrentPageIndex:animated:");
        if ([root respondsToSelector:page]) ((void (*)(id, SEL, NSInteger, BOOL))objc_msgSend)(root, page, [[root valueForKey:@"currentPageIndex"] integerValue] + 1, NO);
    });
    on("p18.panel", ^(SBHIconManager *m, P18CustomizationController *c) {
        menu(m.rootViewController.view);
        NSLog(@"P18DRIVE layout options=%llx large=%d", m.listLayoutProviderLayoutOptions, [m _shouldUseHomeScreenLargeIconSize]);
        [c presentCustomization];
    });
    on("p18.dump", ^(SBHIconManager *m, P18CustomizationController *c) { images(m.rootViewController.view); });
    on("p18.dark", ^(SBHIconManager *m, P18CustomizationController *c) { [c customizationViewController:c.picker didSelectStyle:P18HomeScreenStyleDark]; });
    on("p18.light", ^(SBHIconManager *m, P18CustomizationController *c) { [c customizationViewController:c.picker didSelectStyle:P18HomeScreenStyleLight]; });
    on("p18.tint", ^(SBHIconManager *m, P18CustomizationController *c) { [c customizationViewController:c.picker didSelectStyle:P18HomeScreenStyleTinted]; });
    on("p18.large", ^(SBHIconManager *m, P18CustomizationController *c) { [c customizationViewController:c.picker didSelectLargeIcons:YES];
        NSLog(@"P18DRIVE layout options=%llx large=%d", m.listLayoutProviderLayoutOptions, [m _shouldUseHomeScreenLargeIconSize]); });
}
