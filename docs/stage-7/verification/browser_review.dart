// Run from the repository root against the isolated Stage 7 review server.
import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math';

const base = 'http://127.0.0.1:8377';
class Browser {
  final WebSocket socket;
  final pending = <int,Completer<Map>>{};
  int seq=0;
  Browser(this.socket) {
    socket.listen((raw) {
      final message=jsonDecode(raw as String) as Map;
      final waiter=pending.remove(message['id']);
      if (waiter!=null) {
        if(message.containsKey('error')) {waiter.completeError(StateError(message['error'].toString()));}
        else {waiter.complete(message['result'] as Map);}
      }
    });
  }
  Future<Map> call(String method,[Map args=const {}]) {
    final id=++seq;
    final c=Completer<Map>(); pending[id]=c;
    socket.add(jsonEncode({'id':id,'method':method,'params':args}));
    return c.future.timeout(const Duration(seconds:15));
  }
  Future<dynamic> js(String expression) async {
    final r=await call('Runtime.evaluate',{'expression':expression,'returnByValue':true,'awaitPromise':true});
    if(r.containsKey('exceptionDetails')) throw StateError(r['exceptionDetails']['exception']?['description']??'Browser script failed');
    return r['result']['value'];
  }
  Future<void> until(String condition) async {
    for(var i=0;i<125;i++){try{if(await js(condition)==true)return;}catch(_){} await Future.delayed(const Duration(milliseconds:80));}
    throw StateError('Page state did not arrive: '+condition);
  }
  Future<void> go(String path) async {
    await call('Page.navigate',{'url':base+path});
    await until("document.readyState==='complete' && location.pathname==="+jsonEncode(path.split('?').first));
  }
}

Future<void> main() async {
  if(Platform.environment['DB_DATABASE']!='agrivision360_stage7_review') throw StateError('Review database required');
  final php=Platform.environment['STAGE7_PHP']!;
  final fixture=await Process.start(php,['tests/Support/stage7-browser-fixtures.php'],workingDirectory:'backend');
  final random=Random.secure();
  String secret()=>base64Url.encode(List.generate(32,(_)=>random.nextInt(256)));
  final initial=secret(), password=secret();
  fixture.stdin.writeln(initial); await fixture.stdin.close();
  final output=await utf8.decodeStream(fixture.stdout);
  if(await fixture.exitCode!=0)throw StateError('Review fixture setup failed');
  final f=jsonDecode(output) as Map;
  final profile=await Directory.systemTemp.createTemp('av7-browser-');
  final exe=Platform.environment['STAGE7_BROWSER']!;
  final proc=await Process.start(exe,['--headless=new','--disable-gpu','--no-first-run','--no-default-browser-check','--disable-background-networking','--remote-debugging-port=0','--user-data-dir='+profile.path,'about:blank']);
  proc.stdout.drain();proc.stderr.drain();
  final client=HttpClient();
  final log=<Map>[];
  final dir=Directory('docs/stage-7/verification/captures')..createSync(recursive:true);
  try {
    final portFile=File(profile.path+'/DevToolsActivePort');
    for(var i=0;i<150&&!await portFile.exists();i++){await Future.delayed(const Duration(milliseconds:100));}
    final port=(await portFile.readAsLines()).first;
    final res=await (await client.getUrl(Uri.parse('http://127.0.0.1:'+port+'/json/list'))).close();
    final tabs=jsonDecode(await utf8.decodeStream(res)) as List;
    final b=Browser(await WebSocket.connect(tabs.firstWhere((t)=>t['type']=='page')['webSocketDebuggerUrl']));
    await b.call('Page.enable');
    var width=1280;
    Future<void> size(int w) async { width=w; await b.call('Emulation.setDeviceMetricsOverride',{'width':w,'height':w<500?844:900,'deviceScaleFactor':1,'mobile':false}); }
    Future<void> snap(String id) async {
      await b.js('document.fonts.ready.then(()=>true)');
      final meta=await b.js("({title:document.title,lang:document.documentElement.lang,hasLocaleControl:!!document.querySelector('form[action*=locale]'),dir:document.documentElement.dir,overflow:document.documentElement.scrollWidth>innerWidth+1,dialogs:document.querySelectorAll('dialog[open]').length})") as Map;
      if(meta['overflow']==true||meta['lang']!='en'||meta['dir']!='ltr'||meta['hasLocaleControl']==true||meta['title'].toString().contains('Server Error'))throw StateError('Layout check failed: '+id+' '+meta.toString());
      final data=await b.call('Page.captureScreenshot',{'format':'png','captureBeyondViewport':true});
      final filename='$id-en-$width.png';
      await File(dir.path+'/'+filename).writeAsBytes(base64.decode(data['data']));
      log.add({'capture':filename,...meta});
    }
    Future<void> form(String action,Map fields) async {
      // Test values stay in process memory. No credential or request payload is logged.
      await b.js("(()=>{const f=[...document.forms].find(x=>new URL(x.getAttribute('action'),location.href).pathname==="+jsonEncode(action)+");if(!f)throw Error('Missing form');const v="+jsonEncode(fields)+";for(const [k,val] of Object.entries(v)){const e=f.elements.namedItem(k);if(!e)throw Error('Missing field '+k);if(e.type==='checkbox')e.checked=val;else e.value=val;} f.requestSubmit();return true})()");
    }
    Future<void> selectDecision(String action) async {
      await b.js("(()=>{const s=document.querySelector('#decision-choice');s.value="+jsonEncode(action)+";const reason=document.querySelector('#decision-reason');reason.value='Review of the selected record';reason.dispatchEvent(new Event('input',{bubbles:true}));document.querySelector('[data-review-decision]').click();})()");
    }
    Future<void> dialog(String key,String id) async {
      if(key.startsWith('dlg-') && await b.js("!!document.querySelector('[data-decision]')")==true) {
        await selectDecision(key.substring(4));
      } else {
        await b.js("document.querySelector('[data-dialog=\""+key+"\"]').click()");
      }
      await b.until("document.querySelector('dialog[open]')!==null");
      await snap(id);await b.call('Input.dispatchKeyEvent',{'type':'keyDown','key':'Escape','code':'Escape','windowsVirtualKeyCode':27});
      await b.call('Input.dispatchKeyEvent',{'type':'keyUp','key':'Escape','code':'Escape','windowsVirtualKeyCode':27});
      await b.until("!document.querySelector('dialog[open]')");
    }
    Future<void> network(bool offline,{int latency=0})=>b.call('Network.emulateNetworkConditions',{'offline':offline,'latency':latency,'downloadThroughput':-1,'uploadThroughput':-1}).then((_){});
    await b.call('Network.enable');
    await size(1280);await b.go('/admin/login');await snap('S01');
    await b.js("document.querySelector('[action\$=\"/login\"]').noValidate=true;document.querySelector('[action\$=\"/login\"]').requestSubmit()");
    await b.until("!!document.querySelector('[aria-invalid=true]')");await snap('S01g');
    await form('/admin/login',{'identifier':'invalid-review','password':'invalid-review'});
    await b.until("document.querySelector('.error')?.textContent.includes('Invalid credentials')");await snap('S01c');
    await network(true);await form('/admin/login',{'identifier':'invalid-review','password':'invalid-review'});
    await b.until("document.querySelector('[data-feedback]')?.textContent.includes('confirmed')");await snap('S01e');await network(false);
    await b.go('/admin/login');
    await size(390);await snap('S01');await size(1280);
    await form('/admin/login',{'identifier':f['admin'],'password':initial});
    await b.until("location.pathname==='/admin/password' && document.querySelector('#current_password')!==null");await snap('S01b');
    await form('/admin/password',{'current_password':initial,'password':password,'password_confirmation':password});
    await b.until("location.pathname==='/admin/login' && document.querySelector('#identifier')!==null");
    await form('/admin/login',{'identifier':f['admin'],'password':password});
    await b.until("location.pathname==='/admin' && document.querySelector('.metric')!==null");
      for(final w in [1280,390]){
        await size(w);
        final pages={'S02':'/admin','S03':'/admin/users','S03a':'/admin/users/'+f['owner'].toString(),'S03b':'/admin/users/'+f['suspended'].toString(),'S04':'/admin/reports','S05':'/admin/reports/'+f['report'].toString(),'S05b':'/admin/reports/'+f['userReport'].toString(),'S06':'/admin/knowledge','S07':'/admin/knowledge/create','S07a':'/admin/knowledge/'+f['article'].toString()+'/edit','S07b':'/admin/knowledge/'+f['article'].toString()+'/preview','S08':'/admin/settings','S09':'/admin/settings/activity','S09a':'/admin/settings/activity/intake/'+f['intake'].toString()};
        pages.addAll({'S01f':'/admin/password','S04a':'/admin/reports?state=resolved','S04b':'/admin/reports?state=moderated','S04c':'/admin/reports?state=all',
          'S05a':'/admin/reports/${f['offerReport']}','S05j':'/admin/reports/${f['missing']}','S05k':'/admin/moderated-listings/${f['historic']}','S07j':'/admin/knowledge/${f['reviewed']}/edit','S07k':'/admin/knowledge/${f['retired']}/edit',
          'S09b':'/admin/settings/activity/correction/${f['correction']}','G02':'/admin/users?q=unmatched-browser-fixture'});
        for(final e in pages.entries){
          await b.go(e.value);await snap(e.key);
          if(e.key=='S03a'){await dialog('dlg-suspend','S03c');await dialog('dlg-recover','S03e');}
          if(e.key=='S03b')await dialog('dlg-reinstate','S03d');
          if(e.key=='S05'){
            await dialog('dlg-dismiss','S05c');await dialog('dlg-hide','S05d');await dialog('dlg-remove','S05e');
            await dialog('dlg-suspend','S05h');await dialog('photo-${f['image']}','S05l');
            await b.js("document.querySelector('#decision-choice').focus()");await snap('S05m');
            await selectDecision('remove');await b.js("document.querySelector('dialog[open] [name=confirm]').click()");await snap('S05n');
            await b.js("document.querySelector('dialog[open]').close()");
          }
          if(e.key=='S07j')await dialog('publish','S07h');
          if(e.key=='S03b')await snap('G10');
          if(e.key=='S02' && w==390){await b.js("document.querySelector('.menu-toggle').click()");await snap('S02-mobile-menu');}
          if(e.key=='S07'){
            await b.js("const t=document.querySelector('[name=title]');t.value='Review draft';t.dispatchEvent(new Event('input',{bubbles:true}));document.querySelector('a.back').click()");
            await snap('G09');await b.js("document.querySelector('#discard-draft [data-close]').click();document.querySelector('.right form button').click()");
            await b.until("document.querySelector('#discard-draft').open");
            await b.js("document.querySelector('#discard-draft [data-close]').click();dirty=false");
          }
          if(e.key=='S07a'){await dialog('review','S07g');await dialog('review_publish','S07c');}
          if(e.key=='S08'){
            await dialog('category-new','S08a');await dialog('category-'+f['category'].toString(),'S08b');
            await dialog('dlg-deactivate${f['category']}','S08c');await dialog('dlg-activate${f['inactive']}','S08d');await dialog('category-${f['inactive']}','S08g');
          }
        }
      }
    // Enter an Urdu article and category name using the English management forms.
    await b.go('/admin/knowledge/create');
    await form('/admin/knowledge',{'title':'کھیت کا ریکارڈ','language':'ur','crop':'گندم','topic':'فصل','source':'تجرباتی حوالہ','body':'کٹائی کی تاریخ درج کریں۔'});
    await b.until("location.pathname.endsWith('/edit') && !!document.querySelector('[data-dialog=review]')");
    final urPath=(await b.js('location.pathname') as String).replaceAll('/edit','');
    await b.js("document.querySelector('[data-dialog=review]').click()");
    await form(urPath+'/review',{'review_date':DateTime.now().toUtc().toIso8601String().split('T').first,'confirm':true});
    await b.until("!!document.querySelector('[data-dialog=publish]')");
    await b.js("document.querySelector('[data-dialog=publish]').click()");
    await form(urPath+'/publish',{'confirm':true});await b.until("!!document.querySelector('[data-dialog=unpublish]')");await snap('S07i');
    await b.go('/admin/users/${f['suspended']}');
    await b.js("document.querySelector('[data-dialog=dlg-reinstate]').click()");
    await form('/admin/users/${f['suspended']}/reinstate',{'reason':'Review completed','confirm':true});
    await b.until("!!document.querySelector('[data-dialog=dlg-suspend]')");await snap('G08');
    await b.js("document.querySelector('[data-dialog=dlg-suspend]').click()");
    await form('/admin/users/${f['suspended']}/suspend',{'reason':'Follow-up under review','confirm':true});
    await b.until("!!document.querySelector('[data-dialog=dlg-reinstate]')");
    await b.go('/admin/reports/${f['userReport']}');await selectDecision('dismiss');
    await b.js("const fo=document.querySelector('dialog[open] form');fo.elements.confirm.checked=true;fo.requestSubmit()");
    await b.until("!document.querySelector('[data-decision]') && !!document.querySelector('.alert-success')");
    await b.go('/admin/settings');
    await b.js("document.querySelector('[data-dialog=category-new]').click()");
    await form('/admin/settings/categories',{'name_en':'Review label ${f['adminId']}','name_ur':'جائزہ ${f['adminId']}','family':'services','active':'1'});
    await b.until("!document.querySelector('dialog[open]') && !!document.querySelector('.alert-success')");
    await b.go('/admin/settings/activity?action=category_created');await snap('Category-audit');
    await size(1280);
    await b.go('/admin/users/${f['adminId']}');await snap('G06');
    await b.go('/admin/reports/'+f['suspendedReport'].toString());await dialog('dlg-reinstate','S05i');
    await b.go('/admin/settings');
    final cat=f['category'].toString();
    await b.js("document.querySelector('[data-dialog=dlg-deactivate"+cat+"]').click();const f=document.querySelector('dialog[open] form');f.elements.reason.value='Review category usage';f.elements.confirm.checked=true;f.requestSubmit()");
    await b.until("!!document.querySelector('dialog[open] [data-feedback] .error')");await snap('S08e');
    await b.go('/admin/knowledge/create');
    await b.js("const form=document.querySelector('[data-draft]');form.noValidate=true;form.requestSubmit()");
    await b.until("!!document.querySelector('[aria-invalid=true]')");await snap('G04');
    await b.go('/admin/users');await network(false,latency:1000);await b.js("document.querySelector('form[method=get]').requestSubmit()");
    await b.until("!!document.querySelector('[aria-busy=true]')");await snap('G01');await network(false);
    await b.until("!document.querySelector('[aria-busy=true]')");
    await network(true);await b.js("document.querySelector('form[method=get]').requestSubmit()");await b.until("document.body.textContent.includes('could not be loaded')");await snap('G03');await network(false);
    await b.go('/admin/users/'+f['owner'].toString());
    await b.js("document.querySelector('[data-dialog=dlg-recover]').click()");
    await network(true);
    final reset='/admin/users/'+f['owner'].toString()+'/recover';
    await form(reset,{'verified':true,'confirm':true,'reason':'Test direct contact'});
    await b.until("document.body.textContent.includes('Recovery outcome unconfirmed')");await snap('G11');await network(false);
    await form(reset,{'verified':true,'confirm':true,'reason':'Test direct contact'});
    await b.until("!!document.querySelector('#temporary')");
    await b.js("document.querySelector('#temporary').style.visibility='hidden'");await snap('S03f');
    await b.go('/admin/reports/'+f['report'].toString());await selectDecision('hide');
    await network(false,latency:1200);
    await b.js("const rf=document.querySelector('dialog[open] form');rf.elements.confirm.checked=true;rf.requestSubmit()");
    await b.until("!!document.querySelector('dialog[open] [aria-busy=true]')");await snap('G12');await network(false);
    await b.until("document.querySelector('[data-dialog=dlg-restore_listing]')!==null");
    await snap('S05g');await snap('G08');await dialog('dlg-restore_listing','S05f');
    await b.go('/admin/knowledge/'+f['article'].toString()+'/edit');
    await b.js("document.querySelector('[data-dialog=review_publish]').click();const a=document.querySelector('dialog[open] form');a.elements.review_date.value=new Date().toISOString().slice(0,10);a.elements.confirm.checked=true;a.requestSubmit();");
    await b.until("document.querySelector('[data-dialog=unpublish]')!==null");
    await snap('S07i');await dialog('published-edit','S07f');await dialog('unpublish','S07d');await dialog('retire','S07e');
    await b.js("document.querySelector('[data-dialog=unpublish]').click();const ff=document.querySelector('dialog[open] form');ff.elements.reason.value='Review stale state';ff.elements.confirm.checked=true;ff.elements.revision.value='0';ff.requestSubmit()");
    await b.until("document.body.textContent.includes('This record changed')");await snap('G05');
    await b.go('/admin');await network(true);await b.js("document.querySelector('form[action\$=\"/logout\"] button').click()");
    await b.until("document.body.textContent.includes('Sign-out could not be confirmed')");await snap('G13');await network(false);
    await b.js("document.querySelector('form[action\$=\"/logout\"] button').click()");
    await b.until("location.pathname==='/admin/login'");
    await b.call('Page.navigate',{'url':base+'/admin/users'});
    await b.until("location.pathname==='/admin/login' && document.querySelector('#identifier')!==null");
    await b.js("document.querySelector('form[action\$=\"/login\"] [name=_token]').value='invalid'");
    await form('/admin/login',{'identifier':'review','password':'invalid-review'});await b.until("document.body.textContent.includes('Session expired')");await snap('G07');
    await b.go('/admin/login');
    for(var i=0;i<9;i++){
      await form('/admin/login',{'identifier':'invalid-review','password':'invalid-review'});
      await b.until("!document.querySelector('[aria-busy=true]')");
      if(await b.js("document.body.textContent.includes('Too many requests')")==true)break;
    }
    await b.until("document.body.textContent.includes('Too many requests')");await snap('S01d');
    stdout.writeln('Browser workflow passed with '+log.length.toString()+' captures.');
    await b.socket.close();
  } finally {
    client.close(force:true);proc.kill();
    await File('docs/stage-7/verification/browser-results.json').writeAsString(const JsonEncoder.withIndent('  ').convert(log));
  }
}
