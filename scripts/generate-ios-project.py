#!/usr/bin/env python3
"""Generate the checked-in native Xcode project with Python's standard library."""
from pathlib import Path
import hashlib, json, plistlib, re
ROOT = Path(__file__).resolve().parents[1]
IOS = ROOT / 'iOS'
VERSION = (ROOT / 'VERSION').read_text().strip()
if not re.fullmatch(r'[0-9]+\.[0-9]+\.[0-9]+', VERSION):
    raise SystemExit('VERSION must be a semantic version')
objects = {}
def ident(key): return hashlib.sha1(key.encode()).hexdigest()[:24].upper()
def add(key, isa, **fields):
    value = ident(key); objects[value] = dict(isa=isa, **fields); return value
def ref(path, kind, tree='SOURCE_ROOT'):
    return add('file:'+path, 'PBXFileReference', lastKnownFileType=kind, path=path, sourceTree=tree)
def phase(key, isa, files=(), **extra):
    return add(key, isa, buildActionMask=2147483647, files=list(files), runOnlyForDeploymentPostprocessing=0, **extra)
def build_file(key, file, **extra): return add('build:'+key,'PBXBuildFile',fileRef=file,**extra)
def configs(key, settings):
    values=[]
    for name in ['Debug','Release']:
        cfg = dict(settings)
        cfg['SWIFT_OPTIMIZATION_LEVEL'] = '-Onone' if name=='Debug' else '-O'
        if name=='Debug': cfg['SWIFT_ACTIVE_COMPILATION_CONDITIONS']='DEBUG'
        values.append(add(key+name,'XCBuildConfiguration',name=name,buildSettings=cfg))
    return add(key+'configs','XCConfigurationList',buildConfigurations=values,defaultConfigurationIsVisible=0,defaultConfigurationName='Release')
shared = ['../Sources/CalendarTheme.swift','../Sources/CalendarPreferences.swift','../Sources/LifeHourglassDrawing.swift','Shared/LifeTimer.swift','App/LifeHourglassGeometry.swift','../Sources/CalendarData.swift','../Sources/CalendarLanguage.swift','Shared/MobileCalendar.swift','Shared/WidgetCalendarLayout.swift','Shared/WidgetCalendarContent.swift','Shared/WidgetLifeContent.swift','Widgets/WidgetOptions.swift']
app = shared + ['App/CalendarApp.swift','App/LifeTimerView.swift','App/PhoneIconSettings.swift','App/PhoneCardDeck.swift','../Sources/CalendarWeather.swift','App/WeatherCardView.swift']
widget = shared + ['Widgets/CalendarWidgets.swift']
unit = ['Tests/MobileCalendarTests.swift']
ui = ['Tests/CalendarUITests.swift']
resources = ['../LICENSE','../Resources/hko-2026.json','../Resources/holidays-cn-2026.json']
paths = list(dict.fromkeys(app+widget+unit+ui+resources))
files={p:ref(p,'sourcecode.swift' if p.endswith('.swift') else ('text' if p == '../LICENSE' else 'text.json')) for p in paths}
files['Assets.xcassets']=ref('Assets.xcassets','folder.assetcatalog')
# Reuse the same localized public names in the app and widget extension.
localized_names = [add('name:'+lang, 'PBXFileReference', lastKnownFileType='text.plist.strings', name=lang, path='../Resources/'+lang+'.lproj/InfoPlist.strings', sourceTree='SOURCE_ROOT') for lang in ['en','zh-Hans']]
files['InfoPlist.strings'] = add('localizedNames', 'PBXVariantGroup', children=localized_names, name='InfoPlist.strings', sourceTree='<group>')

localized_options = [add('options:'+lang, 'PBXFileReference', lastKnownFileType='text.plist.strings', name=lang, path='../Resources/'+lang+'.lproj/Localizable.strings', sourceTree='<group>') for lang in ['en','zh-Hans']]
files['Localizable.strings'] = add('localizedOptions', 'PBXVariantGroup', children=localized_options, name='Localizable.strings', sourceTree='<group>')

for path in ['App/Info.plist','Widgets/Info.plist']:
    files[path]=ref(path,'text.plist.xml')
products={}
for name,extension in [('CalendarPhone','app'),('CalendarWidgets','appex'),('CalendarPhoneTests','xctest'),('CalendarPhoneUITests','xctest')]:
    products[name]=add('product:'+name,'PBXFileReference',explicitFileType='wrapper.application' if extension=='app' else 'wrapper.app-extension' if extension=='appex' else 'wrapper.cfbundle',includeInIndex=0,path=name+'.'+extension,sourceTree='BUILT_PRODUCTS_DIR')
productgroup=add('products','PBXGroup',children=list(products.values()),name='Products',sourceTree='<group>')
group=add('root','PBXGroup',children=list(files.values())+[productgroup],sourceTree='<group>')
projectid=ident('project')
def dependency(target):
    proxy=add('proxy:'+target,'PBXContainerItemProxy',containerPortal=projectid,proxyType=1,remoteGlobalIDString=ident('target:'+target),remoteInfo=target)
    return add('dependency:'+target,'PBXTargetDependency',target=ident('target:'+target),targetProxy=proxy)
common={
 'SDKROOT':'iphoneos','IPHONEOS_DEPLOYMENT_TARGET':'17.0','SWIFT_VERSION':'5.0',
 'TARGETED_DEVICE_FAMILY':'1','SUPPORTED_PLATFORMS':'iphoneos iphonesimulator',
 'CLANG_ENABLE_MODULES':'YES','SWIFT_EMIT_LOC_STRINGS':'YES','CODE_SIGN_STYLE':'Automatic',
 'MARKETING_VERSION':VERSION,'CURRENT_PROJECT_VERSION':str(int(VERSION.split('.')[-1])),
 'ENABLE_USER_SCRIPT_SANDBOXING':'YES','PRODUCT_NAME':'$(TARGET_NAME)','DEVELOPMENT_LANGUAGE':'en',
}
targets=[]
for name,srcs,bundle,kind in [
 ('CalendarWidgets',widget,'net.moontool.MoonCalendar.ios.widgets','com.apple.product-type.app-extension'),
 ('CalendarPhone',app,'net.moontool.MoonCalendar.ios','com.apple.product-type.application'),
 ('CalendarPhoneTests',unit,'net.moontool.MoonCalendar.ios.tests','com.apple.product-type.bundle.unit-test'),
 ('CalendarPhoneUITests',ui,'net.moontool.MoonCalendar.ios.uitests','com.apple.product-type.bundle.ui-testing')]:
    settings=dict(common,PRODUCT_BUNDLE_IDENTIFIER=bundle,GENERATE_INFOPLIST_FILE='NO' if name in ['CalendarWidgets','CalendarPhone'] else 'YES')
    deps=[]
    if name=='CalendarPhone':
        settings.update(INFOPLIST_FILE='App/Info.plist',ASSETCATALOG_COMPILER_APPICON_NAME='AppIcon',ASSETCATALOG_COMPILER_ALTERNATE_APPICON_NAMES='AppIconLight AppIconDark',ENABLE_PREVIEWS='YES')
        deps=[dependency('CalendarWidgets')]
    elif name=='CalendarWidgets':
        settings.update(INFOPLIST_FILE='Widgets/Info.plist',APPLICATION_EXTENSION_API_ONLY='YES',SKIP_INSTALL='YES')
    elif name=='CalendarPhoneTests':
        settings.update(TEST_HOST='$(BUILT_PRODUCTS_DIR)/CalendarPhone.app/CalendarPhone',BUNDLE_LOADER='$(TEST_HOST)')
        deps=[dependency('CalendarPhone')]
    else:
        settings.update(TEST_TARGET_NAME='CalendarPhone')
        deps=[dependency('CalendarPhone')]
    phases=[phase(name+'sources','PBXSourcesBuildPhase',[build_file(name+p,files[p]) for p in srcs]),phase(name+'frameworks','PBXFrameworksBuildPhase')]
    if name in ['CalendarPhone','CalendarWidgets']:
        entries=[build_file(name+p,files[p]) for p in resources + ['InfoPlist.strings','Localizable.strings']]
        if name=='CalendarPhone': entries.append(build_file(name+'assets',files['Assets.xcassets']))
        phases.append(phase(name+'resources','PBXResourcesBuildPhase',entries))
    if name=='CalendarPhone':
        embed=build_file('embedWidget',products['CalendarWidgets'],settings={'ATTRIBUTES':['RemoveHeadersOnCopy']})
        phases.append(phase('embed','PBXCopyFilesBuildPhase',[embed],dstPath='',dstSubfolderSpec=13,name='Embed App Extensions'))
    targets.append(add('target:'+name,'PBXNativeTarget',buildConfigurationList=configs(name,settings),buildPhases=phases,buildRules=[],dependencies=deps,name=name,productName=name,productReference=products[name],productType=kind))
add('project','PBXProject',attributes={'LastUpgradeCheck':'1600','BuildIndependentTargetsInParallel':'YES'},buildConfigurationList=configs('project',{'ALWAYS_SEARCH_USER_PATHS':'NO','CLANG_ENABLE_MODULES':'YES','DEBUG_INFORMATION_FORMAT':'dwarf','ENABLE_TESTABILITY':'YES'}),compatibilityVersion='Xcode 14.0',developmentRegion='en',hasScannedForEncodings=0,knownRegions=['en','zh-Hans','Base'],mainGroup=group,productRefGroup=productgroup,projectDirPath='',projectRoot='',targets=targets)
def render(value):
    if isinstance(value, dict): return '{\n'+'\n'.join(f'{render(k)} = {render(v)};' for k,v in value.items())+'\n}'
    if isinstance(value, list): return '(\n'+''.join(render(v)+',\n' for v in value)+')'
    if isinstance(value,int): return str(value)
    return json.dumps(value,ensure_ascii=False)
project=IOS/'MoonCalendar.xcodeproj';project.mkdir(exist_ok=True)
(project/'project.pbxproj').write_text('// !$*UTF8*$!\n'+render({'archiveVersion':1,'classes':{},'objectVersion':56,'objects':objects,'rootObject':projectid})+'\n')
schemes=project/'xcshareddata/xcschemes';schemes.mkdir(parents=True,exist_ok=True)
def reference(name): return f'<BuildableReference BuildableIdentifier="primary" BlueprintIdentifier="{ident("target:"+name)}" BuildableName="{name}.app" BlueprintName="{name}" ReferencedContainer="container:MoonCalendar.xcodeproj"/>'
testables=''.join(f'<TestableReference skipped="NO">{reference(name).replace(name+".app",name+".xctest")}</TestableReference>' for name in ['CalendarPhoneTests','CalendarPhoneUITests'])
(schemes/'CalendarPhone.xcscheme').write_text(f'''<?xml version="1.0" encoding="UTF-8"?>
<Scheme LastUpgradeVersion="1600" version="1.3">
<BuildAction parallelizeBuildables="YES" buildImplicitDependencies="YES"><BuildActionEntries><BuildActionEntry buildForTesting="YES" buildForRunning="YES" buildForProfiling="YES" buildForArchiving="YES" buildForAnalyzing="YES">{reference('CalendarPhone')}</BuildActionEntry></BuildActionEntries></BuildAction>
<TestAction buildConfiguration="Debug" selectedDebuggerIdentifier="Xcode.DebuggerFoundation.Debugger.LLDB" selectedLauncherIdentifier="Xcode.IDEFoundation.Launcher.LLDB" shouldUseLaunchSchemeArgsEnv="YES"><Testables>{testables}</Testables></TestAction>
<LaunchAction buildConfiguration="Debug" selectedDebuggerIdentifier="Xcode.DebuggerFoundation.Debugger.LLDB" selectedLauncherIdentifier="Xcode.IDEFoundation.Launcher.LLDB" launchStyle="0" useCustomWorkingDirectory="NO" ignoresPersistentStateOnLaunch="NO" debugDocumentVersioning="YES" debugServiceExtension="internal" allowLocationSimulation="YES"><BuildableProductRunnable runnableDebuggingMode="0">{reference('CalendarPhone')}</BuildableProductRunnable></LaunchAction>
<ProfileAction buildConfiguration="Release" shouldUseLaunchSchemeArgsEnv="YES" savedToolIdentifier="" useCustomWorkingDirectory="NO" debugDocumentVersioning="YES"><BuildableProductRunnable runnableDebuggingMode="0">{reference('CalendarPhone')}</BuildableProductRunnable></ProfileAction>
<AnalyzeAction buildConfiguration="Debug"/><ArchiveAction buildConfiguration="Release" revealArchiveInOrganizer="YES"/>
</Scheme>''')
base={'CFBundleDevelopmentRegion':'$(DEVELOPMENT_LANGUAGE)','CFBundleExecutable':'$(EXECUTABLE_NAME)','CFBundleIdentifier':'$(PRODUCT_BUNDLE_IDENTIFIER)','CFBundleInfoDictionaryVersion':'6.0','CFBundleName':'Moon Calendar','CFBundlePackageType':'APPL','CFBundleShortVersionString':'$(MARKETING_VERSION)','CFBundleVersion':'$(CURRENT_PROJECT_VERSION)'}
appinfo=dict(base,CFBundleDisplayName='Moon Calendar',CFBundleLocalizations=['zh-Hans','en'],UILaunchScreen={},UISupportedInterfaceOrientations=['UIInterfaceOrientationPortrait'],UIApplicationSceneManifest={'UIApplicationSupportsMultipleScenes':False},CFBundleURLTypes=[{'CFBundleURLName':'Calendar date','CFBundleURLSchemes':['moon-calendar']}])
widgetinfo=dict(base,CFBundleDisplayName='Moon Calendar',CFBundleLocalizations=['zh-Hans','en'],CFBundlePackageType='XPC!',NSExtension={'NSExtensionPointIdentifier':'com.apple.widgetkit-extension'})
for path,value in [('App/Info.plist',appinfo),('Widgets/Info.plist',widgetinfo)]:
    (IOS/path).write_bytes(plistlib.dumps(value,sort_keys=False))
print('Generated iOS/MoonCalendar.xcodeproj',VERSION)
