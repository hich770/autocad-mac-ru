import Foundation
import AppKit
import CryptoKit
import Darwin

let fm = FileManager.default
let productBuild = "26.0.119.246"
let launcherName = "AutoCAD 2027 RU.app"
let moduleName = "ACRUPalettes2027.bundle"
let nested = "Contents/MacOS/ACRUPalettes.bundle"
let keys = "HKEY_CURRENT_USER.SOFTWARE.AUTODESK.AUTOCAD.PROFILES.<<UNNAMED PROFILE>>.DIALOGS.APPLOAD.STARTUP."
let stems = ["PopMainMenu":"MainMenu.cui","PopMenuRoot":"PopMenuRootUser.cui","ToolSetDefault":"ToolSetUser.cui","MenuGroup":"MenuGroup.cui"]
let names = Array(stems.values).sorted()
typealias Map = [String:Any]
typealias Files = [String:Data]
extension URL {
    func sub(_ leaf:String) -> URL { appendingPathComponent(leaf) }
    var present:Bool { fm.fileExists(atPath:path) }
    func safe() throws {
        if (try? fm.destinationOfSymbolicLink(atPath:path)) != nil { throw Problem("Обнаружена символическая ссылка «\(lastPathComponent)». Файлы оставлены на месте.") }
    }
    func mkdir() throws { try safe(); try fm.createDirectory(at:self,withIntermediateDirectories:true,attributes:[.posixPermissions:0o700]) }
    func read() throws -> Data? { try safe(); return present ? try Data(contentsOf:self) : nil }
    func put(_ d:Data?) throws {
        try safe()
        if let d=d {try d.write(to:self,options:.atomic)} else if present {try fm.removeItem(at:self)}
    }
}
struct Problem: LocalizedError {
    var errorDescription:String?
    init(_ text:String) {errorDescription=text}
}
func ensure(_ ok:Bool,_ message:String) throws { if !ok {throw Problem(message)} }
func sha(_ data:Data)->String {SHA256.hash(data:data).map{String(format:"%02x",$0)}.joined()}
func readJSON(_ bytes:Data)throws->Map {
    guard let m=try JSONSerialization.jsonObject(with:bytes) as? Map else {throw Problem("Неверный формат данных.")}
    return m
}
func snapshot(_ path:URL)throws->Files {
    try path.safe()
    var m=Files()
    for n in names {m[n]=try path.sub(n).read()}
    return m
}
func archive(_ path:URL, _ f:Files)throws {
    try path.mkdir()
    for n in names { if let b=f[n] {try b.write(to:path.sub(n), options:.withoutOverwriting)}}
}
func hashes(_ files:Files)->Map {
    var m=Map()
    for n in names { if let d=files[n]{m[n]=sha(d)}else{m[n]=NSNull()} }
    return m
}
func tree(_ root:URL)throws->String? {
    try root.safe()
    if !root.present {return nil}
    var parts=[String:String]()
    func walk(_ dir:URL,_ prefix:String)throws {
        for p in try fm.contentsOfDirectory(at:dir,includingPropertiesForKeys:[.isDirectoryKey,.isRegularFileKey]) {
            try p.safe()
            if p.lastPathComponent==".DS_Store" {continue}
            let rel=prefix+p.lastPathComponent, v=try p.resourceValues(forKeys:[.isDirectoryKey,.isRegularFileKey])
            if v.isDirectory==true {try walk(p, rel+"/")}
            else {
                try ensure(v.isRegularFile==true,"Посторонний объект в модуле.")
                parts[rel]=sha(try Data(contentsOf:p))
            }
        }
    }
    try walk(root,"")
    // Match the digest in the 1.2 setup log. Release payload names are ASCII.
    let str="{"+parts.keys.sorted().map{"\"\($0)\": \"\(parts[$0]!)\""}.joined(separator:", ")+"}"
    return sha(Data(str.utf8))
}
func verify(_ url:URL)throws {
    let process=Process()
    process.executableURL=URL(fileURLWithPath:"/usr/bin/codesign")
    process.arguments=["--verify","--strict",url.path]
    process.standardOutput=FileHandle.nullDevice;process.standardError=FileHandle.nullDevice
    try process.run();process.waitUntilExit()
    try ensure(process.terminationStatus==0,"Подпись «\(url.lastPathComponent)» не прошла проверку. Возьмите исходный образ.")
}
func parseXML(_ data:Data)throws -> XMLDocument {
    if data.range(of:Data("<!DOCTYPE".utf8)) != nil {throw Problem("В файле CUI обнаружено неподдерживаемое описание типа.")}
    let doc=try XMLDocument(data:data,options:[.nodeLoadExternalEntitiesNever])
    try ensure(doc.rootElement()?.name=="Root" && doc.rootElement()?.attribute(forName:"SchemaVersion")?.stringValue=="1","Версия CUI не поддерживается.")
    return doc
}
extension XMLElement {
    func val(_ name:String)->String? {attribute(forName:name)?.stringValue}
    func set(_ key:String,_ val:String){
        if let a=attribute(forName:key) { a.stringValue=val }
        else {addAttribute(XMLNode.attribute(withName:key,stringValue:val) as! XMLNode)}
    }
    var childrenE:[XMLElement]{(children ?? []).compactMap{$0 as? XMLElement}}
    func by(_ key:String)->[String:XMLElement]{
        var all=[String:XMLElement](); for c in childrenE {if let k=c.val(key){all[k]=c}}
        return all
    }
}
func rootPair(_ doc:XMLDocument)throws->XMLElement{
    guard let r=doc.rootElement(),r.childrenE.count==1,let c=r.childrenE.first,c.name=="Collection",c.val("UUID") != nil else {throw Problem("Неизвестный формат настроек CUI.")}
    return c
}
func makeMenus(_ resources:URL,_ host:URL,_ before:Files)throws->Files {
    let pinned=try readJSON(Data(contentsOf:resources.sub("data/sources.json")))
    var out=before
    for (stem,n) in stems {
        let bytes=try Data(contentsOf:host.sub("Resources/"+stem+".cui"))
        try ensure(pinned[stem] as? String==sha(bytes),"Ресурс \(stem) изменился. Нужна сборка \(productBuild).")
        let original=try parseXML(bytes),source=try rootPair(original)
        let dict=try readJSON(Data(contentsOf:resources.sub("data/"+stem+".json")))
        let doc:XMLDocument
        if let data=before[n]{doc=try parseXML(data)}
        else{
            let r=XMLElement(name:"Root"); r.set("SchemaVersion","1")
            let group=XMLElement(name:"Collection"); group.set("UUID",source.val("UUID")!)
            r.addChild(group);doc=XMLDocument(rootElement:r);doc.version="1.0";doc.characterEncoding="UTF-8"
        }
        let dest=try rootPair(doc)
        try ensure(source.val("UUID")==dest.val("UUID"),"Неизвестная структура \(n). Изменения не внесены.")
        var hits=Set<String>()
        if stem=="MenuGroup" {
            let present=dest.by("UID")
            for c in source.childrenE {
                guard let id=c.val("UID"),present[id]==nil,let names=dict[id] as? [String],names.count==2 else {continue}
                let add=c.copy() as! XMLElement
                add.set("Name",names[0]);add.set("Help",names[1])
                dest.addChild(add);hits.insert(id)
            }
        } else {
            func merge(_ a:XMLElement,_ b:XMLElement){
                let all=b.by("UUID")
                for c in a.childrenE {
                    guard let tag=c.name,["Collection","Control"].contains(tag),let id=c.val("UUID") else {continue}
                    let item=all[id] ?? XMLElement(name:tag)
                    if item.name != tag || (item.attributes ?? []).contains(where:{["delete","deleted","remove","removed"].contains($0.name?.lowercased() ?? "")}) {continue}
                    if all[id]==nil{item.set("UUID",id)}
                    if let t=dict[id] as? String,item.val("Name")==nil { item.set("Name",t);hits.insert(id) }
                    if tag=="Collection"{merge(c,item)}
                    if all[id]==nil && (item.childCount>0 || item.val("Name") != nil) {b.addChild(item)}
                }
            }
            merge(source,dest)
        }
        try ensure(before[n] != nil || hits.count==dict.count,"Не удалось сопоставить все подписи \(n).")
        if !hits.isEmpty {
            let data=doc.xmlData(options:[.nodeExpandEmptyElement])
            _ = try parseXML(data)
            out[n]=data
        }
    }
    return out
}
func same(_ a:XMLElement,_ b:XMLElement)->Bool{
    if a.name != b.name || a.attributes?.count != b.attributes?.count || a.childrenE.count != b.childrenE.count{return false}
    for x in a.attributes ?? [] { if let k=x.name, b.val(k) != x.stringValue{return false} }
    return zip(a.childrenE,b.childrenE).allSatisfy{same($0,$1)}
}
func recover(_ before:Files,_ applied:Files,_ now:Files)throws->Files{
    var out=now
    for n in names {
        if before[n]==applied[n] {continue}
        if now[n]==applied[n] {out[n]=before[n];continue}
        guard let live=now[n],let patch=applied[n] else{continue}
        let doc=try parseXML(live), cur=try rootPair(doc), tr=try rootPair(parseXML(patch))
        let orig=try before[n].map{try rootPair(parseXML($0))}
        try ensure(cur.val("UUID")==tr.val("UUID"),"Структура \(n) изменилась. Сохраните настройки отдельно.")
        let key=n=="MenuGroup.cui" ? "UID":"UUID"
        func walk(_ a:XMLElement?,_ b:XMLElement,_ c:XMLElement){
            let existing=a?.by(key) ?? [:], patches=b.by(key)
            for e in c.childrenE {
                guard let id=e.val(key),let p=patches[id] else{continue}
                let base=existing[id]
                if base==nil && same(e,p){e.detach();continue}
                if key=="UID"{continue}
                if base?.val("Name")==nil && p.val("Name") != nil && e.val("Name")==p.val("Name"){e.removeAttribute(forName:"Name")}
                if e.name=="Collection" {walk(base,p,e)}
                if base==nil && e.childCount==0 && e.attributes?.count==1 && e.val(key) != nil {e.detach()}
            }
        }
        walk(orig,tr,cur)
        if orig==nil && cur.childrenE.isEmpty && cur.attributes?.count==1 {out[n]=nil}
        else {out[n]=doc.xmlData(options:[.nodeExpandEmptyElement])}
    }
    return out
}

struct Engine {
    var home=FileManager.default.homeDirectoryForCurrentUser
    var kit=Bundle.main.bundleURL.sub("Contents")
    var host=URL(fileURLWithPath:"/Applications/Autodesk/AutoCAD 2027/AutoCAD 2027.app/Contents")
    var support:URL{home.sub("Library/Application Support")}
    var root:URL{support.sub("Autodesk/AutoCAD 2027/R26.0")}
    var cui:URL{root.sub("roaming/CUI")}
    var registry:URL{root.sub("local/HKCU_V1.plist")}
    var vault:URL{support.sub("AutoCAD-RU/2027")}
    var marker:URL{vault.sub("active.json")}
    var live:URL{support.sub("Autodesk/ApplicationAddins").sub(moduleName)}
    var launcher:URL{home.sub("Applications").sub(launcherName)}
    var payload:URL{kit.sub("Resources")}
    var newLauncher:URL{kit.sub("Helpers").sub(launcherName)}
    var plugin:URL{kit.sub("PlugIns/ACRUPalettes.bundle")}
    var active:Bool {marker.present}
    var installed:Bool {active && launcher.present && live.present}
    var running:Bool {!NSRunningApplication.runningApplications(withBundleIdentifier:"com.autodesk.AutoCAD2027").isEmpty}
    func checkClosed()throws{try ensure(!running,"Сохраните чертежи и полностью закройте AutoCAD через ⌘Q. Затем нажмите «Проверить снова».")}
    func checkProfile()throws {
        try ensure(registry.present && cui.present,"Откройте AutoCAD, создайте пустой чертёж и выйдите через ⌘Q. Затем повторите проверку.")
        try cui.safe();try registry.safe();try vault.safe();try marker.safe()
        try live.deletingLastPathComponent().safe();try launcher.deletingLastPathComponent().safe()
    }
    func preflight()throws {
        try ensure(host.present,"Сначала установите английскую версию AutoCAD 2027 в стандартную папку «Программы».")
        let info=try PropertyListSerialization.propertyList(from:Data(contentsOf:host.sub("Info.plist")),format:nil) as? Map
        try ensure(info?["CFBundleIdentifier"] as? String=="com.autodesk.AutoCAD2027" && info?["CFBundleVersion"] as? String==productBuild,"Эта версия русификатора рассчитана на AutoCAD 2027 для Mac, сборка \(productBuild).")
        let pinned=try readJSON(Data(contentsOf:payload.sub("data/sources.json")))
        for k in stems.keys{try ensure(pinned[k] as? String == sha(try Data(contentsOf:host.sub("Resources/\(k).cui"))),"Файлы AutoCAD не совпадают с поддерживаемой сборкой \(productBuild).")}
        try checkProfile()
        try checkClosed()
        try verify(plugin);try verify(newLauncher)
        if let m=try marker.read(){
            let log=try readJSON(m)
            _=try saved(log)
            try validateTargets(log)
        } else {try validateTargets([:])}
    }
    func validateTargets(_ old:Map)throws{
        if let id=try tree(live){try ensure(old["module"] as? String==id,"В папке дополнения уже есть другие файлы. Установка остановлена, чтобы их сохранить.")}
        if let id=try tree(launcher){try ensure(old["launcher"] as? String==id,"В домашней папке «Программы» уже есть другой файл «AutoCAD 2027 RU». Сохраните его под другим именем.")}
    }
    func saved(_ old:Map)throws->(Files,Files){
        guard let id=old["folder"] as? String,id.range(of:"^[0-9]{8}-[0-9]{6}-[0-9]{6}$",options:.regularExpression) != nil else{throw Problem("Журнал резервной копии повреждён.")}
        let previous=vault.sub(id);try previous.safe()
        let b=try snapshot(previous.sub("before")),a=try snapshot(previous.sub("installed"))
        let ok=(old["before"] as? NSDictionary)?.isEqual(to:hashes(b)) == true && (old["installed"] as? NSDictionary)?.isEqual(to:hashes(a)) == true
        try ensure(ok,"Не удалось подтвердить резервную копию. Существующие настройки сохранены.")
        return (b,a)
    }
    func configure(_ data:Data,remove:Bool,record:inout Map)throws->Data{
        var fmt=PropertyListSerialization.PropertyListFormat.xml
        guard var map=try PropertyListSerialization.propertyList(from:data,format:&fmt) as? Map,
              map.keys.contains(where:{$0.hasPrefix("HKEY_CURRENT_USER.SOFTWARE.AUTODESK.AUTOCAD.PROFILES.<<UNNAMED PROFILE>>.")}) else{throw Problem("Нужен стандартный профиль AutoCAD 2027.")}
        let countKey=keys+"NUMSTARTUP", initial=map[countKey] ?? "0"
        guard let count=Int(String(describing:initial)),count>=0,count<10000 else{throw Problem("Проверьте список Startup Suite.")}
        let found=map.keys.filter{$0.hasPrefix(keys) && $0.hasSuffix("STARTUP") && Int($0.dropFirst(keys.count).dropLast(7)) != nil}
        try ensure(found.count==count,"Не удалось проверить нумерацию Startup Suite.")
        var list=[String](), refs=0
        let target=live.sub(nested).path
        let address="%USERHOME%"+String(target.dropFirst(home.path.count))
        func slot(_ ix:Int)->String{keys+String(ix+1)+"STARTUP"}
        if !remove && record.isEmpty {record["baseline"]=["@","NUMSTARTUP"].filter{map[keys+$0] != nil}}
        for i in 0..<count{
            guard let item=map[slot(i)] as? String else{throw Problem("Нестандартные настройки Startup Suite.")}
            if item==address || item==target {
                refs+=1
                if !remove && refs==1 {list.append(item)}
            } else {list.append(item)}
        }
        if !remove && refs==0 {list.append(address)}
        if !remove && refs==1 || remove && refs==0 {return data}
        for i in 0..<count {map.removeValue(forKey:slot(i))}
        if map[keys+"@"]==nil {map[keys+"@"]="@Invalid()"}
        if initial is String {map[countKey]=String(list.count)} else {map[countKey]=list.count}
        for (i,s) in list.enumerated(){map[slot(i)]=s}
        if remove && list.isEmpty,let base=record["baseline"] as? [String] {
            for k in ["@","NUMSTARTUP"] where !base.contains(k){map.removeValue(forKey:keys+k)}
        }
        let new=try PropertyListSerialization.data(fromPropertyList:map,format:fmt,options:0)
        let again=try PropertyListSerialization.propertyList(from:new,format:nil) as? NSDictionary
        try ensure(again?.isEqual(to:map)==true,"Не удалось проверить настройки автозагрузки.")
        return new
    }
    func change(remove:Bool,progress:(Int)->Void={_ in})throws{
        try checkClosed();try checkProfile()
        try vault.mkdir()
        let fd=open(vault.sub(".lock").path,O_RDWR|O_CREAT|O_NOFOLLOW,0o600)
        try ensure(fd>=0,"Не удалось открыть журнал.")
        defer{close(fd)}
        try ensure(flock(fd,LOCK_EX|LOCK_NB)==0,"Установка уже выполняется в другом окне.")
        if !remove {try preflight()}
        let prior=try marker.read()
        if remove && prior==nil{throw Problem("Русификатор уже удалён.")}
        var record=try prior.map{try readJSON($0)} ?? [:]
        try validateTargets(record)
        let oldModule=try tree(live),oldLaunch=try tree(launcher)
        let from=try snapshot(cui)
        let raw=try Data(contentsOf:registry)
        let after=try configure(raw,remove:remove,record:&record)
        var base=from
        if prior != nil {
            let (before,patch)=try saved(record)
            base=try recover(before,patch,from)
        }
        progress(1)
        let to=remove ? base : try makeMenus(payload,host,base)
        let fmt=DateFormatter()
        fmt.locale=Locale(identifier:"en_US_POSIX");fmt.dateFormat="yyyyMMdd-HHmmss-SSSSSS"
        let dir=vault.sub(fmt.string(from:Date()))
        try ensure(!dir.present,"Подождите секунду и повторите.")
        try dir.mkdir()
        try archive(dir.sub("prior-CUI"),from)
        try dir.sub("HKCU_V1.plist").put(raw);try dir.sub("prior-active.json").put(prior)
        let stage=dir.sub("staged.bundle"), link=dir.sub("new-launcher.app")
        let previousModule=dir.sub(moduleName), previousLauncher=dir.sub(launcherName)
        var next:Data?=nil, expectedModule:String?=nil, expectedLauncher:String?=nil
        if !remove {
            try archive(dir.sub("before"),base);try archive(dir.sub("installed"),to)
            try stage.sub("Contents/MacOS").mkdir()
            try fm.copyItem(at:plugin,to:stage.sub(nested))
            try fm.copyItem(at:payload.sub("PackageContents.xml"),to:stage.sub("PackageContents.xml"))
            try fm.copyItem(at:newLauncher,to:link)
            try verify(stage.sub(nested));try verify(link)
            expectedModule=try tree(stage);expectedLauncher=try tree(link)
            record["module"]=expectedModule;record["launcher"]=expectedLauncher
            record["before"]=hashes(base);record["installed"]=hashes(to)
            record["folder"]=dir.lastPathComponent;record["release"]="1.3.0"
            next=try JSONSerialization.data(withJSONObject:record,options:.sortedKeys)
            try live.deletingLastPathComponent().mkdir()
            try launcher.deletingLastPathComponent().mkdir()
        }
        progress(2)
        try checkClosed()
        let sameState=try (snapshot(cui)==from && marker.read()==prior && registry.read()==raw && tree(live)==oldModule && tree(launcher)==oldLaunch)
        try ensure(sameState,"Во время установки настройки изменились. Повторите проверку.")
        var undo=[()throws->Void]()
        func move(_ src:URL,_ dst:URL)throws {
            try fm.moveItem(at:src,to:dst)
            undo.append{try fm.moveItem(at:dst,to:src)}
        }
        func replace(_ url:URL,_ original:Data?,_ new:Data?)throws {
            if original==new {return}
            try ensure(try url.read()==original,"Файл изменился во время установки.")
            try url.put(new);undo.append{try url.put(original)}
        }
        do{
            if oldModule != nil{try move(live,previousModule)}
            if oldLaunch != nil{try move(launcher,previousLauncher)}
            if !remove {try move(stage,live);try move(link,launcher)}
            try replace(registry,raw,after)
            for n in names{try replace(cui.sub(n),from[n],to[n])}
            progress(3)
            #if TEST
            if fault {throw Problem("Simulated failure")}
            #endif
            let allGood=try (tree(live)==expectedModule && tree(launcher)==expectedLauncher && snapshot(cui)==to && registry.read()==after)
            try ensure(allGood,"Ошибка проверки после записи. Изменения отменены.")
            if !remove {try verify(live.sub(nested));try verify(launcher)}
            try checkClosed()
            try replace(marker,prior,next)
        }catch {
            var failed=false
            for action in undo.reversed(){do{try action()}catch{failed=true}}
            if failed {throw Problem("Откат выполнен частично. Настройки сохранены в \(dir.path).")}
            throw error
        }
    }
    #if TEST
    var fault=false
    #endif
}

extension Engine {
    func isCurrent()throws->Bool {
        guard installed,let d=try marker.read() else{return false}
        let m=try readJSON(d)
        guard m["release"] as? String=="1.3.0" else{return false}
        let (_,previous)=try saved(m)
        guard try tree(live.sub(nested))==tree(plugin),try tree(launcher)==tree(newLauncher) else{return false}
        let raw=try Data(contentsOf:registry)
        var r=m
        let unchanged=try configure(raw,remove:false,record:&r)
        if unchanged != raw{return false}
        let current=try snapshot(cui)
        for k in names where previous[k] != nil && current[k]==nil{return false}
        return true
    }
}
