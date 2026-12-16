#import <UIKit/UIKit.h>
#import <AVFoundation/AVFoundation.h>
#import <PhotosUI/PhotosUI.h>
#import <UniformTypeIdentifiers/UniformTypeIdentifiers.h>

@interface VC : UIViewController <PHPickerViewControllerDelegate, UIDocumentPickerDelegate>
@property (nonatomic, strong) AVQueuePlayer *player;
@property (nonatomic, strong) AVPlayerLooper *looper;
@property (nonatomic, strong) AVPlayerLayer *playerLayer;
@property (nonatomic, strong) UIView *menuView;
@property (nonatomic, strong) UIButton *soundBtn;
@property (nonatomic, strong) UIButton *fillBtn;
@property (nonatomic, assign) BOOL soundOn;
@property (nonatomic, assign) BOOL fillScreen;
@property (nonatomic, assign) BOOL hasVideo;
@end

@implementation VC
- (UIInterfaceOrientationMask)supportedInterfaceOrientations { return UIInterfaceOrientationMaskLandscape; }
- (BOOL)prefersStatusBarHidden { return YES; }
- (BOOL)prefersHomeIndicatorAutoHidden { return YES; }

- (NSString *)savedPath {
    return [NSSearchPathForDirectoriesInDomains(NSDocumentDirectory, NSUserDomainMask, YES).firstObject stringByAppendingPathComponent:@"last.mp4"];
}

- (void)viewDidLoad {
    [super viewDidLoad];
    self.view.backgroundColor = [UIColor blackColor];
    [UIApplication sharedApplication].idleTimerDisabled = YES;
    NSUserDefaults *d = [NSUserDefaults standardUserDefaults];
    self.soundOn = [d objectForKey:@"sound"] ? [d boolForKey:@"sound"] : YES;
    self.fillScreen = [d objectForKey:@"fill"] ? [d boolForKey:@"fill"] : YES;
    [[AVAudioSession sharedInstance] setCategory:AVAudioSessionCategoryPlayback error:nil];
    [[AVAudioSession sharedInstance] setActive:YES error:nil];

    self.player = [AVQueuePlayer queuePlayerWithItems:@[]];
    self.playerLayer = [AVPlayerLayer playerLayerWithPlayer:self.player];
    [self.view.layer addSublayer:self.playerLayer];

    UITapGestureRecognizer *tap = [[UITapGestureRecognizer alloc] initWithTarget:self action:@selector(onTap)];
    [self.view addGestureRecognizer:tap];
    UILongPressGestureRecognizer *lp = [[UILongPressGestureRecognizer alloc] initWithTarget:self action:@selector(onLong:)];
    [self.view addGestureRecognizer:lp];

    [self buildMenu];
    NSString *p = [self savedPath];
    if ([[NSFileManager defaultManager] fileExistsAtPath:p]) {
        [self playURL:[NSURL fileURLWithPath:p]];
    } else {
        self.menuView.hidden = NO;
    }
    [[NSNotificationCenter defaultCenter] addObserver:self selector:@selector(resume) name:UIApplicationDidBecomeActiveNotification object:nil];
}

- (void)resume { if (self.hasVideo && self.menuView.hidden) [self.player play]; }

- (void)viewDidLayoutSubviews {
    [super viewDidLayoutSubviews];
    self.playerLayer.frame = self.view.bounds;
    self.playerLayer.videoGravity = self.fillScreen ? AVLayerVideoGravityResizeAspectFill : AVLayerVideoGravityResizeAspect;
    self.menuView.frame = self.view.bounds;
}

- (UIButton *)btn:(NSString *)t y:(CGFloat)y action:(SEL)a {
    UIButton *b = [UIButton buttonWithType:UIButtonTypeSystem];
    b.frame = CGRectMake(0, y, 320, 56);
    b.center = CGPointMake(self.view.bounds.size.width/2, y);
    b.autoresizingMask = UIViewAutoresizingFlexibleLeftMargin|UIViewAutoresizingFlexibleRightMargin;
    [b setTitle:t forState:UIControlStateNormal];
    b.titleLabel.font = [UIFont boldSystemFontOfSize:22];
    [b setTitleColor:[UIColor whiteColor] forState:UIControlStateNormal];
    b.backgroundColor = [UIColor colorWithRed:0.1 green:0.45 blue:0.95 alpha:1];
    b.layer.cornerRadius = 14;
    [b addTarget:self action:a forControlEvents:UIControlEventTouchUpInside];
    return b;
}

- (void)buildMenu {
    self.menuView = [[UIView alloc] initWithFrame:self.view.bounds];
    self.menuView.backgroundColor = [UIColor colorWithWhite:0 alpha:0.55];
    self.menuView.hidden = YES;
    UILabel *title = [[UILabel alloc] initWithFrame:CGRectMake(0, 40, self.view.bounds.size.width, 40)];
    title.text = @"循环播放器";
    title.textColor = [UIColor whiteColor];
    title.font = [UIFont boldSystemFontOfSize:28];
    title.textAlignment = NSTextAlignmentCenter;
    title.autoresizingMask = UIViewAutoresizingFlexibleWidth;
    [self.menuView addSubview:title];
    UILabel *hint = [[UILabel alloc] initWithFrame:CGRectMake(0, 84, self.view.bounds.size.width, 30)];
    hint.text = @"横屏全屏 · 一直循环 · 长按画面换视频";
    hint.textColor = [UIColor lightGrayColor];
    hint.font = [UIFont systemFontOfSize:16];
    hint.textAlignment = NSTextAlignmentCenter;
    hint.autoresizingMask = UIViewAutoresizingFlexibleWidth;
    [self.menuView addSubview:hint];
    CGFloat cy = self.view.bounds.size.height/2;
    [self.menuView addSubview:[self btn:@"选择视频（相册）" y:cy-90 action:@selector(pickPhotos)]];
    [self.menuView addSubview:[self btn:@"选择视频（文件）" y:cy-20 action:@selector(pickFiles)]];
    self.soundBtn = [self btn:@"" y:cy+50 action:@selector(toggleSound)];
    [self.menuView addSubview:self.soundBtn];
    self.fillBtn = [self btn:@"" y:cy+120 action:@selector(toggleFill)];
    [self.menuView addSubview:self.fillBtn];
    [self refreshBtns];
    [self.view addSubview:self.menuView];
}

- (void)refreshBtns {
    [self.soundBtn setTitle:self.soundOn ? @"声音：开" : @"声音：关" forState:UIControlStateNormal];
    [self.fillBtn setTitle:self.fillScreen ? @"铺满屏幕" : @"完整显示" forState:UIControlStateNormal];
}

- (void)toggleSound {
    self.soundOn = !self.soundOn;
    [[NSUserDefaults standardUserDefaults] setBool:self.soundOn forKey:@"sound"];
    self.player.muted = !self.soundOn;
    self.player.volume = self.soundOn ? 1.0 : 0;
    [self refreshBtns];
}
- (void)toggleFill {
    self.fillScreen = !self.fillScreen;
    [[NSUserDefaults standardUserDefaults] setBool:self.fillScreen forKey:@"fill"];
    [self.view setNeedsLayout];
    [self refreshBtns];
}

- (void)onTap {
    if (!self.menuView.hidden) {
        if (self.hasVideo) { self.menuView.hidden = YES; [self.player play]; }
        return;
    }
    if (self.player.rate > 0) { [self.player pause]; self.menuView.hidden = NO; }
    else [self.player play];
}
- (void)onLong:(UILongPressGestureRecognizer *)g {
    if (g.state == UIGestureRecognizerStateBegan) {
        [self.player pause];
        self.menuView.hidden = NO;
    }
}

- (void)pickPhotos {
    PHPickerConfiguration *cfg = [[PHPickerConfiguration alloc] init];
    cfg.selectionLimit = 1;
    cfg.filter = [PHPickerFilter videosFilter];
    PHPickerViewController *p = [[PHPickerViewController alloc] initWithConfiguration:cfg];
    p.delegate = self;
    [self presentViewController:p animated:YES completion:nil];
}
- (void)picker:(PHPickerViewController *)picker didFinishPicking:(NSArray<PHPickerResult *> *)results {
    [picker dismissViewControllerAnimated:YES completion:nil];
    if (results.count == 0) return;
    NSItemProvider *ip = results.firstObject.itemProvider;
    NSString *type = UTTypeMovie.identifier;
    if (![ip hasItemConformingToTypeIdentifier:type]) type = @"public.movie";
    [ip loadFileRepresentationForTypeIdentifier:type completionHandler:^(NSURL *url, NSError *err) {
        if (!url) return;
        NSString *dest = [self savedPath];
        [[NSFileManager defaultManager] removeItemAtPath:dest error:nil];
        [[NSFileManager defaultManager] copyItemAtPath:url.path toPath:dest error:nil];
        dispatch_async(dispatch_get_main_queue(), ^{ [self playURL:[NSURL fileURLWithPath:dest]]; });
    }];
}

- (void)pickFiles {
    UIDocumentPickerViewController *p = [[UIDocumentPickerViewController alloc] initForOpeningContentTypes:@[UTTypeMovie, UTTypeVideo] asCopy:YES];
    p.delegate = self;
    p.allowsMultipleSelection = NO;
    [self presentViewController:p animated:YES completion:nil];
}
- (void)documentPicker:(UIDocumentPickerViewController *)c didPickDocumentsAtURLs:(NSArray<NSURL *> *)urls {
    if (urls.count == 0) return;
    NSString *dest = [self savedPath];
    [[NSFileManager defaultManager] removeItemAtPath:dest error:nil];
    [[NSFileManager defaultManager] copyItemAtPath:urls.firstObject.path toPath:dest error:nil];
    [self playURL:[NSURL fileURLWithPath:dest]];
}

- (void)playURL:(NSURL *)url {
    AVPlayerItem *item = [AVPlayerItem playerItemWithURL:url];
    [self.player removeAllItems];
    self.looper = [AVPlayerLooper playerLooperWithPlayer:self.player templateItem:item];
    self.player.muted = !self.soundOn;
    self.player.volume = self.soundOn ? 1.0 : 0;
    self.hasVideo = YES;
    self.menuView.hidden = YES;
    [self.player play];
}
@end

@interface AppDelegate : UIResponder <UIApplicationDelegate>
@property (nonatomic, strong) UIWindow *window;
@end
@implementation AppDelegate
- (UIInterfaceOrientationMask)application:(UIApplication *)a supportedInterfaceOrientationsForWindow:(UIWindow *)w {
    return UIInterfaceOrientationMaskLandscape;
}
- (BOOL)application:(UIApplication *)a didFinishLaunchingWithOptions:(NSDictionary *)o {
    self.window = [[UIWindow alloc] initWithFrame:[UIScreen mainScreen].bounds];
    self.window.rootViewController = [[VC alloc] init];
    [self.window makeKeyAndVisible];
    return YES;
}
@end

int main(int argc, char *argv[]) {
    @autoreleasepool { return UIApplicationMain(argc, argv, nil, NSStringFromClass([AppDelegate class])); }
}
