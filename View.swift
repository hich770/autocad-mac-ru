import AppKit

func rgb(_ n:Int,_ a:CGFloat=1)->NSColor{
    NSColor(srgbRed:CGFloat(n>>16)/255,green:CGFloat((n>>8)&255)/255,blue:CGFloat(n&255)/255,alpha:a)
}
let ink=rgb(0x172334), gray=rgb(0x566575), red=rgb(0xc72940), green=rgb(0x07805d)
enum Step {case first,update,working,done,removed,blocked,removing,checking}
final class Push:NSButton{
    var highlightedButton=false
    override func draw(_ dirtyRect:NSRect){
        let box=NSBezierPath(roundedRect:bounds.insetBy(dx:0.6,dy:0.6),xRadius:9,yRadius:9)
        (highlightedButton ? (isHighlighted ? rgb(0x99152d):red):(isHighlighted ? rgb(0xe4e8eb):.white)).setFill()
        box.fill()
        if !highlightedButton {rgb(0xc7d1dc).setStroke();box.lineWidth=1;box.stroke()}
        let style:[NSAttributedString.Key:Any]=[.font:NSFont.systemFont(ofSize:15,weight:.semibold),.foregroundColor:highlightedButton ? NSColor.white:ink]
        let t=title as NSString;let size=t.size(withAttributes:style)
        t.draw(at:NSPoint(x:(bounds.width-size.width)/2,y:(bounds.height-size.height)/2),withAttributes:style)
        if window?.firstResponder===self {NSColor.keyboardFocusIndicatorColor.setStroke();box.lineWidth=2;box.stroke()}
    }
}
final class Board:NSView {
    override var isFlipped:Bool {true}
    var icon:NSImage?
    var primary:(()->Void)?
    var secondary:(()->Void)?
    var uninstall:(()->Void)?
    var state:Step = .checking
    var detail=""
    var hasOld=false
    var status=0
    override func draw(_ dirtyRect:NSRect){
        NSColor.white.setFill();bounds.fill()
        let hero=NSRect(x:0,y:0,width:720,height:154)
        NSGraphicsContext.saveGraphicsState()
        NSBezierPath(rect:hero).addClip()
        NSGradient(starting:rgb(0x101d30),ending:rgb(0x223e5b))!.draw(in:hero,angle:0)
        func line(_ p:(Double,Double),_ q:(Double,Double),_ color:NSColor,_ width:CGFloat=1){
            let path=NSBezierPath()
            path.move(to:.init(x:p.0,y:p.1));path.line(to:.init(x:q.0,y:q.1))
            color.setStroke();path.lineWidth=width;path.stroke()
        }
        let faint=rgb(0xcdeaff,0.07),thin=rgb(0xb7dcff,0.39),bright=rgb(0xc5e7ff,0.78)
        for i in stride(from:0.0,through:722.0,by:22){line((i,0),(i,154),faint)}
        for j in stride(from:0.0,through:154.0,by:22){line((0,j),(720,j),faint)}
        func pt(_ x:Double,_ y:Double,_ z:Double)->(Double,Double){(596+(x-y)*0.86,115+(x+y)*0.39-z)}
        func prism(_ x:Double,_ y:Double,_ z:Double,_ w:Double,_ h:Double,_ d:Double){
            for k in [0.0,d]{
                line(pt(x,y,z+k),pt(x+w,y,z+k),thin)
                line(pt(x+w,y,z+k),pt(x+w,y+h,z+k),bright)
                line(pt(x+w,y+h,z+k),pt(x,y+h,z+k),bright)
                line(pt(x,y+h,z+k),pt(x,y,z+k),thin)
            }
            for a in [x,x+w]{for b in [y,y+h]{line(pt(a,b,z),pt(a,b,z+d),thin)}}
        }
        prism(-69,-50,0,138,100,6);prism(-55,-42,6,56,86,57);prism(1,-42,6,58,86,34)
        prism(-61,-47,63,68,96,6);prism(-2,-47,40,67,96,5)
        for i in 0...6{let x=Double(i)*8;line(pt(-51+x,44,6),pt(-51+x,44,58),thin)}
        for i in 0...8{let y=Double(i)*10;line(pt(59,-40+y,6),pt(59,-40+y,40),thin)}
        line(pt(-83,61,72),pt(14,61,72),rgb(0xff6a69),1.6)
        for x in [-83.0,14.0]{line(pt(x,61,67),pt(x,61,77),rgb(0xff6a69),1.6)}
        line(pt(-99,61,0),pt(109,61,0),thin)
        NSGraphicsContext.restoreGraphicsState()
        icon?.draw(in:NSRect(x:26,y:36,width:102,height:102),from:.zero,operation:.sourceOver,fraction:1,respectFlipped:true,hints:nil)
        if [.first,.update,.done].contains(state) {
            for y in [265,309,353]{
                let b=NSRect(x:39,y:y-1,width:21,height:21)
                rgb(0xdff6ee).setFill();NSBezierPath(ovalIn:b).fill()
                let p=NSBezierPath();p.move(to:.init(x:44,y:y+9));p.line(to:.init(x:48,y:y+13));p.line(to:.init(x:55,y:y+5))
                p.lineWidth=2;p.lineCapStyle = .round;p.lineJoinStyle = .round;green.setStroke();p.stroke()
            }
        }
        rgb(0xf6f8fa).setFill();NSRect(x:0,y:405,width:720,height:85).fill()
        line((0,405),(720,405),rgb(0xe1e6eb))
    }
    func label(_ text:String,_ x:CGFloat,_ y:CGFloat,_ w:CGFloat,_ h:CGFloat,_ size:CGFloat,_ weight:NSFont.Weight,_ color:NSColor,_ align:NSTextAlignment = .left){
        let v=NSTextField(wrappingLabelWithString:text)
        v.font=NSFont.systemFont(ofSize:size,weight:weight);v.textColor=color;v.alignment=align
        v.frame=NSRect(x:x,y:y,width:w,height:h);v.isSelectable=false
        v.lineBreakMode = .byWordWrapping
        addSubview(v)
    }
    @objc func didPress(_ sender:Push){ if sender.tag==0 {primary?()} else if sender.tag==1 {secondary?()}else{uninstall?()} }
    func button(_ text:String,_ x:CGFloat,_ width:CGFloat,_ action:Int){
        let v=Push(frame:NSRect(x:x,y:426,width:width,height:42))
        v.target=self;v.action=#selector(didPress(_:));v.tag=action;v.title=text;v.isBordered=false;v.highlightedButton=action==0
        v.setAccessibilityLabel(text)
        if action==0 { v.keyEquivalent="\r" }
        addSubview(v)
    }
    func show(_ mode:Step,_ message:String="",_ old:Bool=false,_ progress:Int=0){
        state=mode;detail=message;hasOld=old;status=progress
        subviews.forEach{$0.removeFromSuperview()}
        label("AutoCAD 2027 RU",135,49,360,45,33,.bold,.white)
        label("Русский интерфейс для Mac",136,95,390,28,17,.medium,rgb(0xbcd4ea))
        let headline:String
        var hint=""
        var pairs=[(String,String)]()
        switch mode{
        case .first,.update:
            headline=mode == .first ? "Всё готово к установке" : "Можно обновить русификатор"
            hint="Изменения затронут только ваш профиль и папку приложений."
            pairs=[("AutoCAD 2027 для Mac",productBuild),("Профиль пользователя","Найден"),("Резервная копия настроек","Будет создана")]
            button(mode == .first ? "Установить":"Обновить",475,205,0)
            if mode == .update {button("Удалить…",39,126,2)} else {button("Отмена",340,120,1)}
        case .done:
            headline="Русификатор установлен"
            hint="Для русского начального экрана открывайте AutoCAD через ярлык RU."
            pairs=[("Меню и команды","Настроены"),("Начальный экран и палитры","Подключены"),("Ярлык в папке «Программы»","AutoCAD 2027 RU")]
            button("Запустить AutoCAD",475,205,0);button("Показать ярлык",290,170,1);button("Удалить…",39,126,2)
        case .removed:
            headline="Русификатор удалён"
            hint="Теперь открывайте AutoCAD через обычный значок."
            label("Резервные копии настроек остались на этом Mac.",39,269,634,68,17,.regular,gray)
            button("Закрыть",475,205,0);button("Показать копии",290,170,1)
        case .checking,.working,.removing:
            headline=mode == .checking ? "Проверяем совместимость" : (mode == .working ? "Устанавливаем перевод" : "Восстанавливаем настройки")
            hint="Это займёт несколько секунд."
            let steps=["Проверка файлов","Создание резервной копии","Обновление профиля","Проверка результата"]
            label(steps[min(3,progress)],39,275,620,26,17,.medium,ink)
            let bar=NSProgressIndicator(frame:NSRect(x:39,y:311,width:642,height:12))
            bar.isIndeterminate=false;bar.doubleValue=[16,43,73,97][min(3,progress)];addSubview(bar)
        case .blocked:
            headline="Установка приостановлена"
            label(message,39,230,638,145,17,.regular,gray)
            button("Проверить снова",475,205,0);button("Закрыть",341,120,1)
            if old {button("Удалить…",39,126,2)}
        }
        label(headline,38,180,646,37,25,.semibold,ink)
        if !hint.isEmpty{label(hint,39,218,650,40,15,.regular,gray)}
        for (i,p) in pairs.enumerated(){
            let y=CGFloat(264+i*44)
            label(p.0,71,y,344,30,16,.medium,ink)
            label(p.1,404,y,276,30,16,.regular,gray,.right)
        }
        if ![.done,.removed,.update].contains(mode) && !(mode == .blocked && old) {
            label("1.3.0   /   Apple Silicon",39,439,255,25,13,.medium,gray)
        }
        needsDisplay=true
    }
}
