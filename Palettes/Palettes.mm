#import <AppKit/AppKit.h>

#import <WebKit/WebKit.h>

// Keep the original local page and all help, training and document URLs.
static NSString *homeScript;
static BOOL localHome(NSURL *url, NSURL *resources) {
    if(!url.isFileURL || url.host.length || !resources || url.user || url.password)return NO;
    NSURL *home=[resources URLByAppendingPathComponent:@"Support/ApplicationHome/index.html"];
    return [url.path isEqualToString:home.path];
}

// The zero-document menu is distinct from the user-configurable CUI menus.
// Match both the title and the native action. Do not touch recent filenames.
static void homeMenus() {
    NSMenu *bar=NSApp.mainMenu;
    if(bar.numberOfItems!=3)return;
    for(NSMenuItem *top in bar.itemArray){
        NSMenu *m=top.submenu;
        if(!m)continue;
        NSString *title=nil;
        for(NSMenuItem *item in m.itemArray){
            NSString *action=item.action?NSStringFromSelector(item.action):nil;
            if([action isEqual:@"newDocument:"] && ([top.title isEqual:@"File"] || [top.title isEqual:@"Файл"]))title=@"Файл";
            if([action isEqual:@"help:"] && [top.title isEqual:@"Help"])title=@"Справка";
            if([top.title isEqual:@"File"] || [top.title isEqual:@"Файл"]){
                for(NSMenuItem *entry in item.submenu.itemArray)
                    if([entry.title isEqual:@"Clear Menu"] && entry.action && [NSStringFromSelector(entry.action) isEqual:@"clearMRUMenu:"])entry.title=@"Очистить список";
            }
        }
        if(title && ![top.title isEqual:title]){ m.title=title;top.title=title; }
    }
}

static NSHashTable<WKWebView *> *homeViews;
static void translateHome(NSView *view, NSUInteger depth) {
    if(depth>10 || view.hidden || [view isKindOfClass:NSTableView.class] || [NSStringFromClass(view.class) isEqual:@"AcMainView"])return;
    if([view isKindOfClass:WKWebView.class]){
        WKWebView *web=(WKWebView *)view;
        if(!homeScript || !localHome(web.URL,NSBundle.mainBundle.resourceURL))return;
        homeMenus();
        if(web.loading){[homeViews removeObject:web];return;}
        if([homeViews containsObject:web])return;
        [homeViews addObject:web];
        __weak WKWebView *weakWeb=web;
        [web evaluateJavaScript:homeScript inFrame:nil inContentWorld:[WKContentWorld worldWithName:@"local.acru.apphome2027"]
            completionHandler:^(id value, NSError *error){
                WKWebView *w=weakWeb;
                if(w && (error || ![value isEqual:@YES]))[homeViews removeObject:w];
            }];
        return;
    }
    for(NSView *v in view.subviews)translateHome(v,depth+1);
}

// Public ObjectARX application entry point and MDI registration, macOS R26.0.
extern bool acrxRegisterAppMDIAware(void *);
static NSTimer *timer;
static NSDictionary<NSString *, NSString *> *words;
static NSDictionary<NSString *, NSString *> *tips;
static NSMapTable *delegates;
static NSString *ru(NSString *s) {
    return [s isKindOfClass:NSString.class] ? words[s] : nil;
}
// Keep AutoCAD's own shortcut and selection-count suffixes.
static NSString *caption(NSString *title, BOOL numericOnly) {
    if(![title isKindOfClass:NSString.class] || !title.length)return nil;
    NSString *exact=ru(title);
    if(exact || ![title hasSuffix:@")"])return exact;
    NSRange sep=[title rangeOfString:@" (" options:NSBackwardsSearch];
    if(sep.location==NSNotFound)return nil;
    NSString *base=ru([title substringToIndex:sep.location]);
    if(!base)return nil;
    if(numericOnly){
        NSString *count=[title substringWithRange:NSMakeRange(NSMaxRange(sep),title.length-NSMaxRange(sep)-1)];
        if(!count.length || [count rangeOfCharacterFromSet:NSCharacterSet.decimalDigitCharacterSet.invertedSet].location!=NSNotFound)return nil;
    }
    return [base stringByAppendingString:[title substringFromIndex:sep.location]];
}

// The inspector is a cell-based NSOutlineView in this release. Forward its original
// delegate messages and only localize cell text at display time.
@interface ACRURightPalette2027 : NSObject <NSOutlineViewDelegate>
@property(nonatomic,weak) id<NSOutlineViewDelegate> original;
@end
@implementation ACRURightPalette2027
- (BOOL)respondsToSelector:(SEL)action {
    return [super respondsToSelector:action] || [_original respondsToSelector:action];
}
- (id)forwardingTargetForSelector:(SEL)selector {
    if([_original respondsToSelector:selector])return _original;
    return [super forwardingTargetForSelector:selector];
}
- (void)outlineView:(NSOutlineView *)outline willDisplayCell:(id)cell
     forTableColumn:(NSTableColumn *)col item:(id)item {
    id<NSOutlineViewDelegate> target=_original;
    if([target respondsToSelector:_cmd])
        [target outlineView:outline willDisplayCell:cell forTableColumn:col item:item];
    if([cell isKindOfClass:NSButtonCell.class]){
        NSButtonCell *b=(NSButtonCell *)cell;
        if([b.title isEqual:@"UCS per viewport"] || [b.title isEqual:@"Display sun light"]){
            NSString *t=ru(b.title);
            if(t)b.title=t;
        }
        return;
    }
    if(![cell isKindOfClass:NSTextFieldCell.class])return;
    NSTextFieldCell *label=(NSTextFieldCell*)cell;
    if(label.editable)return;
    if(col==outline.tableColumns.firstObject || !col){
        NSString *s=ru(label.stringValue);
        if(s)label.stringValue=s;
    }else if(!label.enabled && [@[@"Not available",@"Model"] containsObject:label.stringValue]){
        label.stringValue=ru(label.stringValue);
    }
}
@end

static void decorateTable(NSOutlineView *o) {
    if(![o.identifier isEqual:@"properties"]||o.numberOfColumns!=2)return;
    ACRURightPalette2027 *link=[delegates objectForKey:o];
    if(!o.delegate||o.delegate==link)return;
    if(![NSStringFromClass([o.delegate class]) isEqual:@"AcOCUiPropertyInspectorController"])return;
    link=[ACRURightPalette2027 new];
    link.original=o.delegate;
    [delegates setObject:link forKey:o];
    o.delegate=link;
    [o setNeedsDisplay:YES];
}

// These views have their own native identifiers, which may differ from
// accessibility identifiers. Only translate known hints on status controls.
static void statusHints(NSView *v, NSUInteger depth) {
    if(!v || depth>16 || v.hidden || [v isKindOfClass:NSTableView.class])return;
    if([v isKindOfClass:NSControl.class]){
        NSString *hint=caption(v.toolTip,NO);
        if([v.toolTip isKindOfClass:NSString.class] && [v.toolTip hasPrefix:@"Quick New with pre-selected template (⌘T)"])
            hint=@"Новый чертёж по шаблону (⌘T)\nПравый щелчок — выбрать шаблон QNEW";
        if(hint)v.toolTip=hint;
    }
    for(NSView *c in v.subviews)statusHints(c,depth+1);
}

static void translate(NSView *v, BOOL pane, NSUInteger depth) {
    if (!v || depth>36 || v.hidden) return;
    NSString *key=[v.identifier isKindOfClass:NSString.class] ? v.identifier : @"";
    if([key isEqual:@"leftPane"]||[key isEqual:@"commandPane"])return;
    if([key isEqual:@"centerPane"]){
        @try { translateHome(v,0); } @catch(NSException *e) { /* Local page unavailable. */ }
        return;
    }
    if([key isEqual:@"bottomPane"]||[key isEqual:@"fileTabPane"]){
        @try { statusHints(v,0); } @catch(NSException *e) { /* A transient control can be gone. */ }
        return;
    }
    if([key hasPrefix:@"ID_"]){
        @try {
            NSString *hint=caption(v.toolTip,NO);
            if(hint)v.toolTip=hint;
        } @catch(NSException *e) { return; }
    }
    BOOL inside=pane || [key isEqual:@"LayerOPM"];
    if(!inside && NSClassFromString(@"ACPaneHorizontalTabButton") && [v isKindOfClass:NSClassFromString(@"ACPaneHorizontalTabButton")]){
        NSString *s=ru(v.toolTip);
        if(s)v.toolTip=s;
    }
    if([v isKindOfClass:NSTableView.class]){
        if([key isEqual:@"properties"] && [v isKindOfClass:NSOutlineView.class])decorateTable((NSOutlineView*)v);
        return;
    }
    if(inside){
        NSString *tip=tips[key];
        if(tip && ![v.toolTip isEqual:tip])v.toolTip=tip;
        if([v isKindOfClass:NSTextField.class]){
            NSTextField *f=(NSTextField *)v;
            if(!f.editable){
                NSString *s=f.stringValue;
                if([f.superview.identifier isEqual:@"viewMode"] && ([s isEqual:@"All"]||[s isEqual:@"My"])) f.stringValue=ru(s);
                else if([@[@"Layers",@"Properties",@"Show Layer List",@"Hide Layer List",@"Current Properties",@"Model Properties",@"Object Properties",@"Layer Properties",@"Layout Properties",@"Select the properties you want to see under “My Properties”."] containsObject:s] && ru(s))
                    f.stringValue=ru(s);
            }
        }else if([v isKindOfClass:NSPopUpButton.class]){
            NSPopUpButton *btn=(NSPopUpButton*)v;
            if([key isEqual:@"objectTypes"] || [key isEqual:@"_NS:118"]){
                NSString *s=btn.title, *t=nil;
                if([key isEqual:@"objectTypes"])t=caption(s,YES);
                else if([s isEqual:@"Unsaved Layer State"])t=ru(s);
                if(t){
                    if(btn.selectedItem)btn.selectedItem.title=t;
                    else ((NSPopUpButtonCell *)btn.cell).title=t;
                }
            }
        }else if([key isEqual:@"viewMode"] && [v isKindOfClass:NSSegmentedControl.class]){
            NSSegmentedControl *s=(NSSegmentedControl*)v;
            for (NSInteger i=0;i<s.segmentCount;i++){
                NSString *str=ru([s labelForSegment:i]);if(str)[s setLabel:str forSegment:i];
            }
        }
    }
    for(NSView *c in v.subviews) translate(c,inside,depth+1);
}
static void refresh() {
    @autoreleasepool {
        if(!NSThread.isMainThread || NSApp.hidden || !words)return;
        // A drawing may be opened in a visible, inactive window. Refresh it
        // less frequently, without depending on an activation event.
        static unsigned background=0;
        if(!NSApp.active && (++background % 4))return;
        for(NSWindow *w in NSApp.windows){
            if(!w.visible || w.miniaturized || w.frame.size.width<=150)continue;
            @try { translate(w.contentView,NO,0); }
            @catch(NSException *e) { /* Try again after the panel has finished loading. */ }
        }
    }
}
static void start() {
    NSBundle *bundle=[NSBundle bundleForClass:ACRURightPalette2027.class];
    NSURL *url=[bundle URLForResource:@"Palettes" withExtension:@"json"];
    NSData *d=url?[NSData dataWithContentsOfURL:url]:nil;
    if (d)words=[NSJSONSerialization JSONObjectWithData:d options:0 error:nil];
    if(![words isKindOfClass:NSDictionary.class] || timer)return;
    NSURL *js=[bundle URLForResource:@"Home" withExtension:@"js"];
    if(js)homeScript=[NSString stringWithContentsOfURL:js encoding:NSUTF8StringEncoding error:nil];
    homeViews=[NSHashTable weakObjectsHashTable];
    delegates=[NSMapTable weakToStrongObjectsMapTable];
    tips=@{@"laymchBtn":@"Перенести на слой образца  (LAYMCH)",@"layerpBtn":@"Предыдущее состояние слоёв  (LAYERP)",@"layisoBtn":@"Изолировать слой  (LAYISO)",@"layunisoBtn":@"Завершить изоляцию  (LAYUNISO)",@"layfrzBtn":@"Заморозить слой  (LAYFRZ)",@"layoffBtn":@"Отключить слой  (LAYOFF)",@"laylckBtn":@"Заблокировать слой  (LAYLCK)",@"layulkBtn":@"Разблокировать слой  (LAYULK)",@"laymcurBtn":@"Сделать слой объекта текущим  (LAYMCUR)",@"customProperties":@"Настроить избранные свойства",@"UndockLayer":@"Открепить палитру слоёв",@"UndockOPM":@"Открепить палитру свойств"};
    timer=[NSTimer scheduledTimerWithTimeInterval:0.45 repeats:YES block:^(NSTimer *t){refresh();}];
    timer.tolerance=0.1;
}
extern "C" __attribute__((visibility("default"))) int acrxEntryPoint(int msg,void *appID) {
    if(msg==1){
        acrxRegisterAppMDIAware(appID);
        @autoreleasepool {
            NSBundle *app=NSBundle.mainBundle;
            if([app.bundleIdentifier isEqual:@"com.autodesk.AutoCAD2027"] && [[app objectForInfoDictionaryKey:@"CFBundleVersion"] isEqual:@"26.0.119.246"] && NSThread.isMainThread)start();
        }
    } else if(msg==2){
        [timer invalidate];timer=nil;
        for(NSOutlineView *o in delegates){
            ACRURightPalette2027 *p=[delegates objectForKey:o];
            if(o.delegate==p)o.delegate=p.original;
        }
        delegates=nil;words=nil;tips=nil;homeViews=nil;homeScript=nil;
    }
    return 0;
}
