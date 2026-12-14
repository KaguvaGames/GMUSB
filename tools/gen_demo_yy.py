# Writes the demo project's .yy files and GMUSB.yyp (resources are made by hand: never gm-cli resourcetool).
#     python tools/gen_demo_yy.py source/GMUSB_gml
import os, json, sys
G = sys.argv[1]
EV = {"Create_0": (0, 0), "Step_0": (3, 0), "Draw_64": (8, 64), "Other_3": (7, 3), "CleanUp_0": (12, 0)}
objs = {
 "obj_usb_app": True, "obj_usb_menu": False, "obj_usb_control": False, "obj_usb_tests": False,
}
for o, persistent in objs.items():
    d = os.path.join(G, "objects", o)
    evs = []
    for f in sorted(os.listdir(d)):
        if not f.endswith(".gml"): continue
        t, n = EV[f[:-4]]
        evs.append('    {"$GMEvent":"v1","%%Name":"","collisionObjectId":null,"eventNum":%d,"eventType":%d,"isDnD":false,"name":"","resourceType":"GMEvent","resourceVersion":"2.0",},' % (n, t))
    txt = '''{
  "$GMObject":"",
  "%%Name":"%s",
  "eventList":[
%s
  ],
  "managed":true,
  "name":"%s",
  "overriddenProperties":[],
  "parent":{
    "name":"Objects",
    "path":"folders/Demo/Objects.yy",
  },
  "parentObjectId":null,
  "persistent":%s,
  "physicsAngularDamping":0.1,
  "physicsDensity":0.5,
  "physicsFriction":0.2,
  "physicsGroup":1,
  "physicsKinematic":false,
  "physicsLinearDamping":0.1,
  "physicsObject":false,
  "physicsRestitution":0.1,
  "physicsSensor":false,
  "physicsShape":1,
  "physicsShapePoints":[],
  "physicsStartAwake":true,
  "properties":[],
  "resourceType":"GMObject",
  "resourceVersion":"2.0",
  "solid":false,
  "spriteId":null,
  "spriteMaskId":null,
  "visible":true,
}''' % (o, "\n".join(evs), o, "true" if persistent else "false")
    open(os.path.join(d, o + ".yy"), "w", newline="\n").write(txt)

rooms = {
 "rm_usb_menu": ["obj_usb_app", "obj_usb_menu"], "rm_usb_control": ["obj_usb_control"],
 "rm_usb_tests": ["obj_usb_tests"],
}
view = '    {"hborder":32,"hport":720,"hspeed":-1,"hview":720,"inherit":false,"objectId":null,"vborder":32,"visible":false,"vspeed":-1,"wport":1280,"wview":1280,"xport":0,"xview":0,"yport":0,"yview":0,},'
for r, insts in rooms.items():
    d = os.path.join(G, "rooms", r); os.makedirs(d, exist_ok=True)
    tag = r.upper().replace("RM_USB_", "USB_")
    names = ["inst_%s_%d" % (tag, i) for i in range(len(insts))]
    order = "\n".join('    {"name":"%s","path":"rooms/%s/%s.yy",},' % (n, r, r) for n in names)
    il = "\n".join('        {"$GMRInstance":"v4","%%Name":"%s","colour":4294967295,"frozen":false,"hasCreationCode":false,"ignore":false,"imageIndex":0,"imageSpeed":1.0,"inheritCode":false,"inheritedItemId":null,"inheritItemSettings":false,"isDnd":false,"name":"%s","objectId":{"name":"%s","path":"objects/%s/%s.yy",},"properties":[],"resourceType":"GMRInstance","resourceVersion":"2.0","rotation":0.0,"scaleX":1.0,"scaleY":1.0,"x":0.0,"y":0.0,},' % (n, n, o, o, o) for n, o in zip(names, insts))
    txt = '''{
  "$GMRoom":"v1",
  "%%Name":"%s",
  "creationCodeFile":"",
  "inheritCode":false,
  "inheritCreationOrder":false,
  "inheritLayers":false,
  "instanceCreationOrder":[
%s
  ],
  "isDnd":false,
  "layers":[
    {"$GMRInstanceLayer":"","%%Name":"Instances","depth":0,"effectEnabled":true,"effectType":null,"gridX":32,"gridY":32,"hierarchyFrozen":false,"inheritLayerDepth":false,"inheritLayerSettings":false,"inheritSubLayers":true,"inheritVisibility":true,"instances":[
%s
      ],"layers":[],"name":"Instances","properties":[],"resourceType":"GMRInstanceLayer","resourceVersion":"2.0","userdefinedDepth":false,"visible":true,},
    {"$GMRBackgroundLayer":"","%%Name":"Background","animationFPS":30.0,"animationSpeedType":0,"colour":4280295456,"depth":100,"effectEnabled":true,"effectType":null,"gridX":32,"gridY":32,"hierarchyFrozen":false,"hspeed":0.0,"htiled":false,"inheritLayerDepth":false,"inheritLayerSettings":false,"inheritSubLayers":true,"inheritVisibility":true,"layers":[],"name":"Background","properties":[],"resourceType":"GMRBackgroundLayer","resourceVersion":"2.0","spriteId":null,"stretch":false,"userdefinedAnimFPS":false,"userdefinedDepth":false,"visible":true,"vspeed":0.0,"vtiled":false,"x":0,"y":0,},
  ],
  "name":"%s",
  "parent":{
    "name":"Rooms",
    "path":"folders/Demo/Rooms.yy",
  },
  "parentRoom":null,
  "physicsSettings":{
    "inheritPhysicsSettings":false,
    "PhysicsWorld":false,
    "PhysicsWorldGravityX":0.0,
    "PhysicsWorldGravityY":10.0,
    "PhysicsWorldPixToMetres":0.1,
  },
  "resourceType":"GMRoom",
  "resourceVersion":"2.0",
  "roomSettings":{
    "Height":720,
    "inheritRoomSettings":false,
    "persistent":false,
    "Width":1280,
  },
  "sequenceId":null,
  "views":[
%s
  ],
  "viewSettings":{
    "clearDisplayBuffer":true,
    "clearViewBackground":false,
    "enableViews":false,
    "inheritViewSettings":false,
  },
  "volume":1.0,
}''' % (r, order, il, r, "\n".join([view] * 8))
    open(os.path.join(d, r + ".yy"), "w", newline="\n").write(txt)

scripts = ["scr_usb_ui"]
for s in scripts:
    open(os.path.join(G, "scripts", s, s + ".yy"), "w", newline="\n").write('''{
  "$GMScript":"v1",
  "%%Name":"%s",
  "isCompatibility":false,
  "isDnD":false,
  "name":"%s",
  "parent":{"name":"Scripts","path":"folders/Demo/Scripts.yy",},
  "resourceType":"GMScript",
  "resourceVersion":"2.0",
}''' % (s, s))

res = [("ExtensionCore", "extensions/ExtensionCore/ExtensionCore.yy"), ("GMUSB", "extensions/GMUSB/GMUSB.yy"),
       ("ExtensionCore_api", "scripts/ExtensionCore_api/ExtensionCore_api.yy"), ("ExtensionCore_exports", "scripts/ExtensionCore_exports/ExtensionCore_exports.yy"),
       ("GMUSB_API", "scripts/GMUSB_API/GMUSB_API.yy"), ("GMUSB_web", "scripts/GMUSB_web/GMUSB_web.yy")]
res += [(o, "objects/%s/%s.yy" % (o, o)) for o in objs]
res += [(r, "rooms/%s/%s.yy" % (r, r)) for r in rooms]
res += [(s, "scripts/%s/%s.yy" % (s, s)) for s in scripts]
inc = sorted(f for f in os.listdir(os.path.join(G, "datafiles"))) if os.path.isdir(os.path.join(G, "datafiles")) else []
folders = [("ExtensionCore", "folders/ExtensionCore.yy"), ("GMUSB", "folders/GMUSB.yy"), ("Demo", "folders/Demo.yy"),
           ("Objects", "folders/Demo/Objects.yy"), ("Rooms", "folders/Demo/Rooms.yy"), ("Scripts", "folders/Demo/Scripts.yy")]
yyp = '''{
  "$GMProject":"v1",
  "%%Name":"GMUSB",
  "AudioGroups":[
    {"$GMAudioGroup":"v1","%%Name":"audiogroup_default","exportDir":"","name":"audiogroup_default","resourceType":"GMAudioGroup","resourceVersion":"2.0","targets":-1,},
  ],
  "configs":{"children":[{"children":[],"name":"Autotest",},],"name":"Default",},
  "defaultScriptType":0,
  "Folders":[
%s
  ],
  "ForcedPrefabProjectReferences":[],
  "IncludedFiles":[
%s
  ],
  "isEcma":false,
  "LibraryEmitters":[],
  "MetaData":{
    "IDEVersion":"2024.14.4.222",
  },
  "name":"GMUSB",
  "resources":[
%s
  ],
  "resourceType":"GMProject",
  "resourceVersion":"2.0",
  "RoomOrderNodes":[
%s
  ],
  "templateType":"game",
  "TextureGroups":[
    {"$GMTextureGroup":"","%%Name":"Default","autocrop":true,"border":2,"compressFormat":"bz2","customOptions":"","directory":"","groupParent":null,"isScaled":true,"loadType":"default","mipsToGenerate":0,"name":"Default","resourceType":"GMTextureGroup","resourceVersion":"2.0","targets":-1,},
  ],
}''' % ("\n".join('    {"$GMFolder":"","%%Name":"%s","folderPath":"%s","name":"%s","resourceType":"GMFolder","resourceVersion":"2.0",},' % (n, p, n) for n, p in folders),
        "\n".join('    {"$GMIncludedFile":"","%%Name":"%s","CopyToMask":-1,"filePath":"datafiles","name":"%s","resourceType":"GMIncludedFile","resourceVersion":"2.0",},' % (f, f) for f in inc),
        "\n".join('    {"id":{"name":"%s","path":"%s",},},' % (n, p) for n, p in res),
        "\n".join('    {"roomId":{"name":"%s","path":"rooms/%s/%s.yy",},},' % (r, r, r) for r in rooms))
open(os.path.join(G, "GMUSB.yyp"), "w", newline="\n").write(yyp)
print("ok", len(res), "resources", len(inc), "datafiles")
