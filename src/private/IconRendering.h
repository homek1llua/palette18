#import "SpringBoardHome.h"

@interface SBIcon : NSObject
@property (nonatomic, readonly) NSString *applicationBundleID;
@property (nonatomic, readonly) NSString *iconImageCacheIdentifier;
@property (nonatomic, readonly) NSString *leafIdentifier;
- (BOOL)isApplicationIcon;
- (BOOL)isBookmarkIcon;
- (BOOL)isFolderIcon;
- (BOOL)canGenerateIconsInBackground;
@end

@interface SBIconListModel : NSObject
@property (nonatomic, readonly) NSArray<SBIcon *> *icons;
@end

@interface SBIconListView (P18Rendering)
@property (nonatomic, readonly) SBIconListModel *model;
@property (nonatomic, readonly) SBHIconImageCache *iconImageCache;
@property (nonatomic, readonly) SBFolderIconImageCache *folderIconImageCache;
@end

@interface SBFolder : NSObject
- (BOOL)containsIcon:(SBIcon *)icon;
- (SBIconListModel *)listAtIndex:(NSUInteger)index;
- (void)enumerateVisibleListsUsingBlock:(void (^)(SBIconListModel *list))block;
@end

@interface SBFolderIcon : SBIcon
@property (nonatomic, readonly) SBFolder *folder;
@end

@interface SBFolderIconImageCache : NSObject
@property (nonatomic, readonly) SBHIconImageCache *iconImageCache;
- (void)addObserver:(SBFolderIconImageView *)observer forFolderIcon:(SBFolderIcon *)icon;
- (void)removeObserver:(SBFolderIconImageView *)observer forFolderIcon:(SBFolderIcon *)icon;
- (void)rebuildImagesForFolderIcon:(SBFolderIcon *)icon;
- (void)iconImageCache:(SBHIconImageCache *)cache didUpdateImageForIcon:(SBIcon *)icon;
- (void)updateCachedImagesForFolderIcon:(SBFolderIcon *)folderIcon
          afterChangeToContainedForIcon:(SBIcon *)containedIcon
                           imageUpdated:(BOOL)imageUpdated
                         treatmentsOnly:(BOOL)treatmentsOnly;
@end

@interface SBFolderIconImageView (P18Rendering)
- (SBFolderIcon *)_folderIcon;
@end

@interface SBHIconImageAppearance : NSObject
+ (instancetype)lightAppearance;
+ (instancetype)tintedDarkAppearanceWithTintColor:(UIColor *)color;
@end

typedef struct {
    unsigned long long x1;
    double x2;
    double x3;
    long long x4;
} SBHIconImageCacheRequestResultContext;

// iOS 18 and later key every cached image by its appearance.
@interface SBHIconImageCache (P18Appearances)
- (instancetype)initWithName:(NSString *)name iconImageInfo:(SBIconImageInfo)info;
- (UIImage *)imageForIcon:(SBIcon *)icon
          imageAppearance:(SBHIconImageAppearance *)appearance
                  options:(NSUInteger)options;
- (id)cacheImageForIcon:(SBIcon *)icon
        imageAppearance:(SBHIconImageAppearance *)appearance
                options:(NSUInteger)options
      completionHandler:(dispatch_block_t)completion;
- (UIImage *)cachedImageForIcon:(SBIcon *)icon
                imageAppearance:(SBHIconImageAppearance *)appearance
                        options:(NSUInteger)options;
- (void)notifyObserversOfUpdateForIcon:(SBIcon *)icon
                       imageAppearance:(SBHIconImageAppearance *)appearance
                               context:(SBHIconImageCacheRequestResultContext)context;
@end

@interface SBHIconImageStyleConfiguration : NSObject
+ (instancetype)colorLightStyleConfiguration;
+ (instancetype)colorDarkStyleConfiguration;
+ (instancetype)styleConfigurationWithIconImageAppearance:(SBHIconImageAppearance *)appearance;
@end

@interface SBIconView (P18Appearances)
@property (nonatomic, copy) SBHIconImageStyleConfiguration *overrideIconImageStyleConfiguration;
@end

@interface SBIconImageView (P18Appearances)
@property (nonatomic, readonly) SBHIconImageAppearance *effectiveIconImageAppearance;
- (void)updateImageContentsWithImage:(UIImage *)image
                     imageAppearance:(SBHIconImageAppearance *)appearance
                            animated:(BOOL)animated
           shouldClearDisplayedLayer:(BOOL)clear;
@end

@interface SBHIconImageCache (P18Rendering)
@property (nonatomic, readonly) UIImage *genericImage;
- (UIImage *)imageForIcon:(SBIcon *)icon;
- (UIImage *)realImageForIcon:(SBIcon *)icon;
- (UIImage *)realImageForIcon:(SBIcon *)icon options:(NSUInteger)options;
- (UIImage *)cachedImageForIcon:(SBIcon *)icon;
- (UIImage *)unmaskedImageForIcon:(SBIcon *)icon;
- (UIImage *)unmaskedImageForIcon:(SBIcon *)icon options:(NSUInteger)options;
- (UIImage *)cachedUnmaskedImageForIcon:(SBIcon *)icon;
- (void)cacheImageForIcon:(SBIcon *)icon
                  options:(NSUInteger)options
        completionHandler:(dispatch_block_t)completion;
- (void)notifyObserversOfUpdateForIcon:(SBIcon *)icon;
- (void)iconImageDidUpdate:(SBIcon *)icon;
- (void)purgeCachedImagesForIcons:(NSArray<SBIcon *> *)icons;
- (void)purgeAllCachedImages;
@end

@interface SBIconImageView (P18Rendering)
@property (nonatomic, readonly) SBHIconImageCache *iconImageCache;
@property (nonatomic, readonly) SBIconView *iconView;
@property (nonatomic, readonly) UIImage *displayedImage;
- (UIImage *)contentsImage;
- (UIImage *)squareContentsImage;
- (void)updateImageAnimated:(BOOL)animated;
@end

@interface SBIconView (P18MatchingImage)
@property (nonatomic, readonly) NSUInteger imageLoadingBehavior;
- (void)configureMatchingIconView:(SBIconView *)view;
@end

@interface SBRootFolderView (P18Rendering)
@property (nonatomic, readonly) UIView *pageControl;
@end

@interface SBIconListGridLayout (P18AppearanceMetrics)
- (UIEdgeInsets)layoutInsetsForOrientation:(UIInterfaceOrientation)orientation;
@end
