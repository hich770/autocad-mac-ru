#import <AppKit/AppKit.h>
static void message(NSString *text){
    [NSApp setActivationPolicy:NSApplicationActivationPolicyAccessory];
    [NSApp activate];
    NSAlert *a=[NSAlert new];
    a.messageText=@"AutoCAD 2027 · Русский интерфейс";
    a.informativeText=text;
    [a runModal];
}
int main() {
    @autoreleasepool {
        [NSApplication sharedApplication];
        NSString *path=@"/Applications/Autodesk/AutoCAD 2027/AutoCAD 2027.app";
        NSURL *app=[NSURL fileURLWithPath:path isDirectory:YES];
        NSString *file=[NSHomeDirectory() stringByAppendingPathComponent:@"Library/Application Support/Autodesk/ApplicationAddins/ACRUPalettes2027.bundle/Contents/MacOS/ACRUPalettes.bundle"];
        if(![[[NSBundle bundleWithURL:app] objectForInfoDictionaryKey:@"CFBundleVersion"] isEqual:@"26.0.119.246"]){
            message(@"Нужна сборка AutoCAD 26.0.119.246.");return 1;
        }
        if(![[NSFileManager defaultManager] fileExistsAtPath:file]){
            message(@"Откройте образ диска и запустите «Установить RU».");return 1;
        }
        if([NSRunningApplication runningApplicationsWithBundleIdentifier:@"com.autodesk.AutoCAD2027"].count){
            message(@"Для запуска с русским начальным экраном сохраните работу, закройте AutoCAD через ⌘Q и откройте этот ярлык ещё раз.");return 1;
        }
        NSWorkspaceOpenConfiguration *config=[NSWorkspaceOpenConfiguration configuration];
        config.arguments=@[@"-ld",file];
        [[NSWorkspace sharedWorkspace] openApplicationAtURL:app configuration:config completionHandler:^(NSRunningApplication *running,NSError *error){
            dispatch_async(dispatch_get_main_queue(),^{
                if(error)message(error.localizedDescription);
                [NSApp terminate:nil];
            });
        }];
        [NSApp run];
    }
    return 0;
}
