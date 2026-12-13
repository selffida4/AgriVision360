import asyncio,json,os,time
from pathlib import Path
from playwright.async_api import async_playwright
root=Path(__file__).resolve().parent.parent
manifest=json.loads((root/'source/manifest.json').read_text())
async def main():
  async with async_playwright() as p:
    browser=await p.chromium.launch(executable_path=os.environ.get('CHROMIUM_PATH','/usr/bin/chromium'),headless=True,args=['--no-sandbox','--disable-dev-shm-usage'])
    sem=asyncio.Semaphore(5); results=[]
    async def run(m):
      async with sem:
        context=await browser.new_context(viewport={'width':m['width'],'height':m['height']},device_scale_factor=1.5 if m['width']>400 else 2)
        page=await context.new_page()
        errors=[];page.on('pageerror',lambda err:errors.append(str(err)))
        await page.set_content((root/m['html']).read_text(encoding='utf-8'),wait_until='load')
        await page.evaluate('document.fonts.ready')
        qa=await page.evaluate('''() => ({ width:document.documentElement.scrollWidth, height:document.documentElement.scrollHeight, viewport:innerWidth, modals:[...document.querySelectorAll('.modal')].map(x=>({scroll:x.scrollHeight,client:x.clientHeight})), tables:[...document.querySelectorAll('.tablewrap')].map(x=>({scroll:x.scrollWidth,client:x.clientWidth})), missingImages:[...document.images].filter(x=>!x.complete||!x.naturalWidth).length, dir:document.documentElement.dir })''')
        target=root/m['image'];target.parent.mkdir(exist_ok=True,parents=True)
        # Fixed viewport for dialogs to center and keep reference clear, full-page for page layouts.
        await page.screenshot(path=str(target),full_page=not bool(qa['modals']),animations='disabled')
        results.append(dict(id=m['id'],path=m['image'],qa=qa,errors=errors))
        await context.close()
    await asyncio.gather(*[run(m) for m in manifest])
    await browser.close()
    (root/'source/render_checks.json').write_text(json.dumps(results,indent=2))
    print('Rendered',len(results),'images; overflow',[(r['id'],r['qa']['width'],r['qa']['viewport']) for r in results if r['qa']['width']>r['qa']['viewport']+1]);print('Modal scroll',[(r['id'],r['qa']['modals']) for r in results if any(x['scroll']>x['client']+3 for x in r['qa']['modals'])]);print('Table scroll',[(r['id'],r['qa']['tables']) for r in results if any(x['scroll']>x['client']+3 for x in r['qa']['tables'])]);print('Page errors',sum(len(r['errors']) for r in results))
asyncio.run(main())
