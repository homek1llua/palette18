// Drives the Home Screen from the test workflow: notifyutil -p p18.<step>.
#import "../../src/customization/P18CustomizationController.h"
#import "../../src/customization/P18HomeScreenConfiguration.h"
#import "../../src/private/SpringBoard.h"
#import "../../src/private/SpringBoardHome.h"
#import "../../src/private/IconRendering.h"
#import <notify.h>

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

static void images(UIView *view) {
    if ([view isKindOfClass:NSClassFromString(@"SBIconImageView")]) {
        SBIconImageView *image = (id)view;
        SBIcon *icon = image.icon;
        UIImage *flat = [image.iconImageCache cachedImageForIcon:icon], *raw = [image.iconImageCache cachedUnmaskedImageForIcon:icon];
        NSLog(@"P18DRIVE icon %@ view=%@ displayed=%@ masked=%@ unmasked=%@ appearance=%@", icon.applicationBundleID, view.class,
              image.displayedImage, flat, raw, [image respondsToSelector:@selector(effectiveIconImageAppearance)] ? image.effectiveIconImageAppearance : nil);
    }
    for (UIView *child in view.subviews) images(child);
}

__attribute__((constructor)) static void start(void) {
    if (![NSBundle.mainBundle.bundleIdentifier isEqualToString:@"com.apple.springboard"]) return;
    NSLog(@"P18DRIVE loaded in SpringBoard");
    on("p18.edit", ^(SBHIconManager *m, P18CustomizationController *c) { m.editing = YES; });
    on("p18.panel", ^(SBHIconManager *m, P18CustomizationController *c) {
        menu(m.rootViewController.view);
        [c presentCustomization];
    });
    on("p18.dump", ^(SBHIconManager *m, P18CustomizationController *c) { images(m.rootViewController.view); });
    on("p18.dark", ^(SBHIconManager *m, P18CustomizationController *c) { [c customizationViewController:c.picker didSelectStyle:P18HomeScreenStyleDark]; });
    on("p18.light", ^(SBHIconManager *m, P18CustomizationController *c) { [c customizationViewController:c.picker didSelectStyle:P18HomeScreenStyleLight]; });
    on("p18.tint", ^(SBHIconManager *m, P18CustomizationController *c) { [c customizationViewController:c.picker didSelectStyle:P18HomeScreenStyleTinted]; });
    on("p18.large", ^(SBHIconManager *m, P18CustomizationController *c) { [c customizationViewController:c.picker didSelectLargeIcons:YES]; });
}
