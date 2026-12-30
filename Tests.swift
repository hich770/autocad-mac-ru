import Foundation

@main
struct Tests{
    static func main()throws{
        guard CommandLine.arguments.count==3 else {throw Problem("Нужны пути к установщику и каталогу тестов.")}
        let kit=URL(fileURLWithPath:CommandLine.arguments[1]).sub("Contents")
        let path=URL(fileURLWithPath:CommandLine.arguments[2]).sub(UUID().uuidString)
        let e=Engine(home:path,kit:kit)
        try e.cui.mkdir()
        try e.registry.deletingLastPathComponent().mkdir()
        let settings:Map=[keys+"@":"@Invalid()",keys+"NUMSTARTUP":"1",keys+"1STARTUP":"%USERHOME%/drawingTools.lsp","Something":"тест"]
        let original=try PropertyListSerialization.data(fromPropertyList:settings,format:.xml,options:0)
        try e.registry.put(original)
        try e.preflight()
        try e.change(remove:false)
        try ensure(try e.isCurrent(),"Wrong status")
        let files=try snapshot(e.cui)
        let backup=try e.marker.read()
        let raw=try e.registry.read()
        try ensure(files.count==4 && e.installed,"Incomplete install")
        let templates=try readJSON(Data(contentsOf:kit.sub("Resources/data/MenuGroup.json")))
        let originals=try rootPair(parseXML(Data(contentsOf:e.host.sub("Resources/MenuGroup.cui")))).by("UID")
        let generated=try rootPair(parseXML(files["MenuGroup.cui"]!)).by("UID")
        try ensure(generated.count==697,"Command count")
        for (k,c) in generated{
            guard let src=originals[k],let words=templates[k] as? [String] else{throw Problem("Command missing")}
            src.set("Name",words[0]);src.set("Help",words[1])
            try ensure(same(c,src),"Command changed \(k)")
        }
        print("PASS 697 commands and original command attributes, launch app, startup entry, backup")
        var copy=e;copy.fault=true
        do {try copy.change(remove:true);fatalError("Fault was ignored")}catch{try ensure(error.localizedDescription=="Simulated failure","Unexpected error \(error)")}
        try ensure(try e.marker.read()==backup && e.registry.read()==raw && snapshot(e.cui)==files && e.isCurrent(),"Rollback failure")
        print("PASS simulated late failure and rollback")
        let main=try parseXML(files["MainMenu.cui"]!),r=try rootPair(main)
        r.childrenE[0].set("Name","Моя правка")
        try e.cui.sub("MainMenu.cui").put(main.xmlData)
        try e.change(remove:true)
        let restored=try PropertyListSerialization.propertyList(from:Data(contentsOf:e.registry),format:nil) as! NSDictionary
        try ensure(restored.isEqual(to:settings) && !e.launcher.present && !e.live.present && !e.active,"Removal did not restore profile")
        let edited=try snapshot(e.cui)
        try ensure(edited.count==1 && rootPair(parseXML(edited["MainMenu.cui"]!)).childrenE[0].val("Name")=="Моя правка","Custom menu lost")
        try e.change(remove:false)
        try e.change(remove:true)
        try ensure(try snapshot(e.cui)==edited,"Previous settings were lost")
        print("PASS removal retains existing and subsequent customizations and unrelated startup apps")
        try e.launcher.mkdir()
        do{try e.change(remove:false);fatalError("Conflict was not detected")}catch{try ensure(error.localizedDescription.contains("другой файл"),"Unexpected conflict \(error)")}
        print("PASS collision detection")
    }
}
