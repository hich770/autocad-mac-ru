import AppKit

let app=NSApplication.shared
umask(0o077)
let engine=Engine()

final class Controller:NSObject,NSApplicationDelegate,NSWindowDelegate{
    let ui=Board(frame:NSRect(x:0,y:0,width:720,height:490))
    var panel:NSWindow!
    var busy=false
    func applicationDidFinishLaunching(_ notification:Notification){
        panel=NSWindow(contentRect:ui.frame,styleMask:[.titled,.closable,.miniaturizable,.fullSizeContentView],backing:.buffered,defer:false)
        panel.title="Русификатор AutoCAD 2027"
        panel.isReleasedWhenClosed=false;panel.titleVisibility = .hidden;panel.titlebarAppearsTransparent=true
        panel.appearance=NSAppearance(named:.aqua);panel.delegate=self;panel.contentView=ui
        panel.standardWindowButton(.zoomButton)?.isHidden=true
        ui.icon=NSImage(contentsOf:engine.payload.sub("Start.icns"))
        ui.primary={ [weak self] in self?.mainAction() }
        ui.secondary={ [weak self] in self?.extraAction() }
        ui.uninstall={ [weak self] in self?.confirmRemoval() }
        ui.show(.checking)
        panel.center();panel.makeKeyAndOrderFront(nil);NSApp.activate()
        check()
    }
    func applicationShouldTerminateAfterLastWindowClosed(_ sender:NSApplication)->Bool {true}
    func applicationShouldTerminate(_ sender:NSApplication)->NSApplication.TerminateReply{busy ? .terminateCancel:.terminateNow}
    func windowShouldClose(_ sender:NSWindow)->Bool{!busy}
    func showError(_ e:Error){
        busy=false
        ui.show(.blocked,e.localizedDescription,engine.active)
    }
    func check(){
        if busy{return}
        busy=true
        ui.show(.checking)
        DispatchQueue.global(qos:.userInitiated).async {
            do {
                try engine.preflight()
                let ok=try engine.isCurrent()
                let mode:Step=ok ? .done:(engine.active ? .update:.first)
                DispatchQueue.main.async{self.busy=false;self.ui.show(mode)}
            }catch{DispatchQueue.main.async{self.showError(error)}}
        }
    }
    func change(_ remove:Bool){
        if busy{return}
        busy=true
        let mode:Step=remove ? .removing:.working
        ui.show(mode)
        DispatchQueue.global(qos:.userInitiated).async{
            do {
                try engine.change(remove:remove){i in DispatchQueue.main.async{self.ui.show(mode,"",false,i)}}
                DispatchQueue.main.async{self.busy=false;self.ui.show(remove ? .removed:.done)}
            }catch{DispatchQueue.main.async{self.showError(error)}}
        }
    }
    func confirmRemoval(){
        if busy{return}
        let a=NSAlert();a.messageText="Удалить русификатор?"
        a.informativeText="Будут восстановлены настройки меню, удалены модуль и ярлык RU. Копии останутся в папке AutoCAD-RU."
        a.addButton(withTitle:"Отмена");a.addButton(withTitle:"Удалить")
        a.beginSheetModal(for:panel){if $0 == .alertSecondButtonReturn{self.change(true)}}
    }
    func mainAction(){
        switch ui.state{
        case .first,.update:change(false)
        case .blocked:check()
        case .removed:NSApp.terminate(nil)
        case .done:
            do{try engine.checkClosed();try verify(engine.launcher)}
            catch{showError(error);return}
            NSWorkspace.shared.openApplication(at:engine.launcher,configuration:.init()){_,err in
                DispatchQueue.main.async{ if let e=err {self.showError(e)} else {NSApp.terminate(nil)} }
            }
        default:break
        }
    }
    func extraAction(){
        switch ui.state{
        case .done:NSWorkspace.shared.activateFileViewerSelecting([engine.launcher])
        case .removed:NSWorkspace.shared.open(engine.vault)
        default:NSApp.terminate(nil)
        }
    }
}
#if FILM
let view=Board(frame:.init(x:0,y:0,width:720,height:490))
view.appearance=NSAppearance(named:.aqua)
view.icon=NSImage(contentsOfFile:CommandLine.arguments[1])
func file(_ name:String,_ step:Step,_ pos:Int=0){
    view.show(step,"",false,pos)
    view.layoutSubtreeIfNeeded()
    let rep=NSBitmapImageRep(bitmapDataPlanes:nil,pixelsWide:1440,pixelsHigh:980,bitsPerSample:8,samplesPerPixel:4,hasAlpha:true,isPlanar:false,colorSpaceName:.calibratedRGB,bytesPerRow:0,bitsPerPixel:0)!
    rep.size=view.bounds.size
    let ctx=NSGraphicsContext(bitmapImageRep:rep)!
    NSGraphicsContext.saveGraphicsState()
    NSGraphicsContext.current=ctx
    view.displayIgnoringOpacity(view.bounds,in:ctx)
    NSGraphicsContext.restoreGraphicsState()
    try! rep.representation(using:.png,properties:[:])!.write(to:URL(fileURLWithPath:CommandLine.arguments[2]).sub(name+".png"))
}
file("install",.first);file("update",.update);file("ready",.done);file("remove",.removed)
for i in 0...3{file("progress"+String(i),.working,i)}
#else
let controller=Controller()
app.delegate=controller
let menu=NSMenu()
let item=NSMenuItem()
let main=NSMenu()
main.addItem(withTitle:"Завершить установку",action:#selector(NSApplication.terminate(_:)),keyEquivalent:"q")
item.submenu=main
menu.addItem(item)
app.mainMenu=menu
app.setActivationPolicy(.regular)
app.run()
#endif
