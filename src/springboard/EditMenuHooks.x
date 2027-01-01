#import "P18Hooks.h"
#import "../customization/P18CustomizationController.h"
#import "../private/SpringBoardHome.h"
#import "../ui/P18Localization.h"

#import <objc/runtime.h>
#import <string.h>

static BOOL P18SupportsEditPages;
static const NSInteger P18HomeScreenTextButtonType = 1;

static UIImage *P18EditMenuImage(SBRootFolderView *view, NSString *action) {
    NSString *device = @"Phone";
    if (view.traitCollection.userInterfaceIdiom == UIUserInterfaceIdiomPad) {
        UIInterfaceOrientation orientation = view.window.windowScene.interfaceOrientation;
        device = UIInterfaceOrientationIsLandscape(orientation) ? @"PadLandscape" : @"Pad";
    }
    BOOL rtl = view.effectiveUserInterfaceLayoutDirection == UIUserInterfaceLayoutDirectionRightToLeft;
    NSString *name = [NSString stringWithFormat:@"EditMenu/%@%@%@", action, device,
                                                rtl ? @"RTL" : @""];
    // These are the system glyphs selected by the iOS 18.7 SpringBoardHome edit menu.
    UIImage *image = [UIImage imageNamed:name inBundle:P18ResourceBundle()
           compatibleWithTraitCollection:view.traitCollection];
    return [image imageWithRenderingMode:UIImageRenderingModeAlwaysTemplate];
}

static NSMutableArray<UIMenuElement *> *P18EditMenuItems(SBRootFolderView *view) {
    __weak SBRootFolderView *weakView = view;
    UIImage *widgetImage = [UIImage systemImageNamed:@"widget.small.badge.plus"] ?:
                           [UIImage systemImageNamed:@"plus"];
    UIImage *customizeImage = P18EditMenuImage(view, @"Customize") ?:
                              [UIImage systemImageNamed:@"paintbrush"];
    UIAction *addWidget = [UIAction actionWithTitle:P18LocalizedString(@"Add Widget")
                                            image:widgetImage identifier:@"addwidget"
                                          handler:^(UIAction *action) {
        SBRootFolderView *current = weakView;
        if ([current respondsToSelector:@selector(addWidgetActionTriggered:)])
            [current addWidgetActionTriggered:action];
        else
            [current widgetButtonTriggered:current.widgetButton];
    }];
    UIAction *customize = [UIAction actionWithTitle:P18LocalizedString(@"Customize")
                                            image:customizeImage identifier:@"customize"
                                          handler:^(__unused UIAction *action) {
        SBRootFolderController *currentRoot = weakView.delegate;
        if ([currentRoot isKindOfClass:NSClassFromString(@"SBRootFolderController")]) {
            P18CustomizationController *currentController =
                [P18CustomizationController controllerForRootFolderController:currentRoot];
            [currentController attachToRootFolderController:currentRoot];
            [currentController presentCustomization];
        }
    }];
    NSMutableArray<UIMenuElement *> *items = [NSMutableArray arrayWithObjects:addWidget, customize, nil];
    if (P18SupportsEditPages) {
        [items addObject:[UIAction actionWithTitle:P18LocalizedString(@"Edit Pages")
                                           image:P18EditMenuImage(view, @"EditPages")
                                      identifier:@"pageManagement"
                                         handler:^(__unused UIAction *action) {
            [weakView enterPageManagementUIWithCompletionHandler:nil];
        }]];
    }
    return items;
}

static char P18ButtonTitleKey;

static void P18ShowButtonTitle(SBTitledHomeScreenButton *button, NSString *title) {
    if (!button || objc_getAssociatedObject(button, &P18ButtonTitleKey))
        return;
    objc_setAssociatedObject(button, &P18ButtonTitleKey, title, OBJC_ASSOCIATION_COPY_NONATOMIC);
    // A changed value makes the button draw its content again.
    [button setContent:@""];
    [button setContent:title];
}

// iOS 27 draws symbols on these buttons. iOS 18 spells them out.
static void P18ShowButtonTitles(SBRootFolderView *view) {
    P18ShowButtonTitle(view.editMenuButton, P18LocalizedString(@"Edit"));
    P18ShowButtonTitle(view.doneButton, [[NSBundle bundleWithIdentifier:@"com.apple.UIKit"]
                                            localizedStringForKey:@"Done" value:@"Done" table:nil]);
}

static void P18ConfigureEditMenu(SBRootFolderView *view) {
    SBTitledHomeScreenButton *button = view.widgetButton;
    NSString *identifier = @"moe.sayaome.palette18.edit";
    if (!view.showsAddWidgetButton || !button || [button.menu.identifier isEqualToString:identifier]) {
        return;
    }
    SBRootFolderController *root = view.delegate;
    if (![root isKindOfClass:NSClassFromString(@"SBRootFolderController")]) {
        return;
    }
    P18CustomizationController *controller = [P18CustomizationController controllerForRootFolderController:root];
    if (!controller) {
        return;
    }
    [controller attachToRootFolderController:root];

    NSMutableArray<UIMenuElement *> *items = P18EditMenuItems(view);
    if (button.menu) {
        [items addObjectsFromArray:button.menu.children];
    }
    // Keep the Done button's native style when present. Configurations without
    // one use the native text button style for the Edit title.
    SBTitledHomeScreenButton *doneButton = view.doneButton;
    button.type = doneButton ? doneButton.type : P18HomeScreenTextButtonType;
    [button setContent:P18LocalizedString(@"Edit")];
    button.accessibilityIdentifier = @"avocado-widget-add-button";
    [button removeTarget:view
                  action:@selector(widgetButtonTriggered:)
        forControlEvents:UIControlEventTouchUpInside | UIControlEventPrimaryActionTriggered];
    button.menu = [UIMenu menuWithTitle:@"" image:nil identifier:identifier options:0 children:items];
    button.showsMenuAsPrimaryAction = YES;
    [view setNeedsLayout];
}

%group EditMenu

%hook SBHIconManager

- (void)setRootFolderController:(SBRootFolderController *)controller {
    %orig;
    [[P18CustomizationController controllerForIconManager:self] attachToRootFolderController:controller];
}

%end

%hook SBRootFolderView

- (void)setShowsAddWidgetButton:(BOOL)shows animated:(BOOL)animated {
    %orig;
    P18ConfigureEditMenu(self);
}

- (void)_updateEditingStateAnimated:(BOOL)animated {
    %orig;
    P18ConfigureEditMenu(self);
}

%end

%end

%group NativeEditMenu

%hook SBHIconManager

- (void)setRootFolderController:(SBRootFolderController *)controller {
    %orig;
    [[P18CustomizationController controllerForIconManager:self] attachToRootFolderController:controller];
}

%end

%hook SBRootFolderView

// The native Edit button already exists here. Only its menu differs from iOS 18.
- (UIMenu *)editMenu {
    SBRootFolderController *root = ((SBRootFolderView *)self).delegate;
    if (![root isKindOfClass:NSClassFromString(@"SBRootFolderController")] ||
        ![P18CustomizationController controllerForRootFolderController:root]) {
        return %orig;
    }
    return [UIMenu menuWithTitle:@"" children:P18EditMenuItems(self)];
}


%end

%end

%group EditButtonTitles

%hook SBTitledHomeScreenButton

- (UIImage *)defaultContentImage {
    static BOOL drawing;
    NSString *title = objc_getAssociatedObject(self, &P18ButtonTitleKey);
    if (!title || drawing || !NSThread.isMainThread) {
        return %orig;
    }
    drawing = YES;
    UIImage *image = [self contentImageWithTitle:title];
    drawing = NO;
    return [image isKindOfClass:UIImage.class] ? image : %orig;
}

%end

%hook SBRootFolderView

- (void)setShowsEditMenuButton:(BOOL)shows animated:(BOOL)animated {
    %orig;
    P18ShowButtonTitles(self);
}

- (void)setShowsDoneButton:(BOOL)shows animated:(BOOL)animated {
    %orig;
    P18ShowButtonTitles(self);
}

%end

%end

void P18InstallEditMenuHooks(void) {
    Class manager = NSClassFromString(@"SBHIconManager");
    Class view = NSClassFromString(@"SBRootFolderView");
    Method pages = class_getInstanceMethod(view, @selector(enterPageManagementUIWithCompletionHandler:));
    P18SupportsEditPages = pages && strcmp(method_getTypeEncoding(pages), "v24@0:8@?16") == 0;
    if (class_getInstanceMethod(manager, @selector(setRootFolderController:)) &&
        class_getInstanceMethod(view, @selector(editMenu)) &&
        (class_getInstanceMethod(view, @selector(addWidgetActionTriggered:)) ||
         class_getInstanceMethod(view, @selector(widgetButtonTriggered:)))) {
        %init(NativeEditMenu, SBHIconManager = manager, SBRootFolderView = view);
        Class button = NSClassFromString(@"SBTitledHomeScreenButton");
        if (class_getInstanceMethod(view, @selector(editMenuButton)) &&
            class_getInstanceMethod(button, @selector(defaultContentImage)) &&
            class_getInstanceMethod(button, @selector(contentImageWithTitle:)) &&
            class_getInstanceMethod(view, @selector(setShowsEditMenuButton:animated:)) &&
            class_getInstanceMethod(view, @selector(setShowsDoneButton:animated:))) {
            %init(EditButtonTitles, SBRootFolderView = view);
        }
        return;
    }
    if (!manager || !view || !class_getInstanceMethod(manager, @selector(setRootFolderController:)) ||
        !class_getInstanceMethod(view, @selector(setShowsAddWidgetButton:animated:)) ||
        !class_getInstanceMethod(view, @selector(_updateEditingStateAnimated:))) {
        NSLog(@"Palette18: Edit menu hooks unavailable");
        return;
    }
    %init(EditMenu, SBHIconManager = manager, SBRootFolderView = view);
}
