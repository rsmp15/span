import {chromium,expect} from '@playwright/test';
import {readFile,mkdir} from 'node:fs/promises';
import assert from 'node:assert/strict';
const data=JSON.parse(await readFile(new URL('../src/snippets.json',import.meta.url),'utf8'));
assert.equal(Object.keys(data).length,44);
for(const [name,examples] of Object.entries(data)){assert.equal(Object.keys(examples).length,3,name);for(const s of Object.values(examples)){assert.match(s.code,/Span/);assert.match(s.source,/github\.com\/rsmp15\/span\/blob\//);}}
const browser=await chromium.launch({headless:true,args:['--no-sandbox','--disable-dev-shm-usage']});
try{
 const context=await browser.newContext({viewport:{width:1440,height:900},permissions:['clipboard-read','clipboard-write']});
 const page=await context.newPage();
 const pageErrors=[];page.on('pageerror',e=>pageErrors.push(String(e)));
 await page.goto('http://127.0.0.1:8766/',{waitUntil:'networkidle'});
 await page.getByRole('heading',{name:'All Components',exact:true}).waitFor();
 assert.equal(await page.locator('a[href^="?component="]').count(),88);
 await page.locator('#nd-toc').waitFor({state:'visible'});
 await page.locator('img[src="./previews/button-dark.png"]').waitFor({state:'visible'});
 assert.equal(await page.locator('img[src="./previews/button-dark.png"]').evaluate(img=>img.complete&&img.naturalWidth>0),true);
 await mkdir('test-output',{recursive:true});
 await page.screenshot({path:'test-output/docs-overview.png'});
 await page.locator('input[aria-label="Search components"]').fill('button');
 await page.locator('#nd-page a[href="?component=button"]').waitFor();
 assert.equal(await page.locator('#nd-page a[href="?component=accordion"]').count(),0);
 await page.locator('#nd-page a[href="?component=button"]').click();
 await page.getByRole('heading',{name:'Button',exact:true}).waitFor();
 await page.locator('[data-name="button"]').getByRole('button',{name:'Click me'}).waitFor();
 await page.locator('[data-name="button"]').getByRole('button',{name:'Click me'}).click();
 await expect(page.locator('.span-web-demo').getByRole('status')).toHaveText('Pressed 1 time');
 await page.locator('.span-web-demo').getByRole('button',{name:'Click me'}).press('Enter');
 await expect(page.locator('.span-web-demo').getByRole('status')).toHaveText('Pressed 2 times');
 assert.equal(await page.locator('iframe').count(),0);
 await page.getByRole('tab',{name:'SwiftUI'}).click();
 assert.match(await page.locator('pre').innerText(),/import SpanUI/);
 await page.getByRole('tab',{name:'Kotlin'}).click();
 assert.match(await page.locator('pre').innerText(),/import dev.span.ui/);
 await page.getByRole('button',{name:'Copy code'}).click();
 await page.waitForFunction(()=>document.querySelector('[aria-label="Copy code"]')?.textContent==='Copied');
 assert.match(await page.evaluate(()=>navigator.clipboard.readText()),/SpanButton/);
 await page.screenshot({path:'test-output/docs-component.png',fullPage:true});

 // Interact with the real React example, not the static thumbnail or displayed native code.
 const openDemo = async id => {
   await page.goto('http://127.0.0.1:8766/?component='+id,{waitUntil:'domcontentloaded'});
   const demo=page.locator('.span-web-demo');
   await expect(demo).toBeVisible();
   return demo;
 };
 let demo = await openDemo('switch');
 await demo.getByRole('switch').click();
 await expect(demo.getByRole('status')).toHaveText('Notifications on');
 await demo.getByRole('switch').click();
 await expect(demo.getByRole('status')).toHaveText('Notifications off');

 demo=await openDemo('control-field');
 await demo.getByRole('switch').click();
 await expect(demo.getByRole('status')).toHaveText('Notifications on');

 demo=await openDemo('checkbox');
 await demo.getByRole('checkbox').click();
 await expect(demo.getByRole('status')).toHaveText('Terms accepted');

 demo=await openDemo('close-button');
 await demo.getByRole('button',{name:'Dismiss message'}).click();
 await expect(demo.getByRole('status')).toHaveText('Message dismissed');
 await demo.getByRole('button',{name:'Restore message'}).click();
 await expect(demo.getByRole('status')).toHaveText('Message visible');

 demo=await openDemo('link-button');
 await demo.getByRole('link',{name:'Call to action'}).click();
 await expect(demo.getByRole('status')).toHaveText('Link activated');

 demo=await openDemo('card');
 await demo.getByRole('link',{name:'Open Creator Hub demo'}).click();
 await expect(demo.getByRole('status')).toHaveText('Creator Hub demo opened');

 demo=await openDemo('input-otp');
 await demo.getByRole('textbox',{name:'Verification code'}).fill('123456');
 await expect(demo.getByRole('status')).toHaveText('Code complete (demo only)');
 await demo.getByRole('link',{name:'Resend'}).click();
 await expect(demo.getByRole('status')).toHaveText('Demo code reset 1 time');

 demo=await openDemo('menu');
 await demo.getByRole('button',{name:'Menu'}).click();
 await page.getByRole('menuitem',{name:'Edit file'}).click();
 await expect(demo.getByRole('status')).toHaveText('Selected: edit file');

 demo=await openDemo('sub-menu');
 await demo.getByRole('button',{name:'Menu'}).click();
 await page.getByRole('menuitem',{name:'Other'}).hover();
 await page.getByRole('menuitem',{name:'WhatsApp'}).click();
 await expect(demo.getByRole('status')).toHaveText('Selected: whatsapp');

 demo=await openDemo('alert');
 await demo.getByRole('button',{name:'Refresh',exact:true}).click();
 await expect(demo.getByText('Refresh complete (demo)',{exact:true})).toBeVisible();
 await demo.getByRole('button',{name:'Retry',exact:true}).click();
 await expect(demo.getByText('Retry complete (demo)',{exact:true})).toBeVisible();
 await demo.getByRole('button',{name:'Dismiss success alert'}).click();
 await expect(demo.getByText('Profile updated successfully')).toHaveCount(0);
 await demo.getByRole('button',{name:'Restore alert'}).click();
 await expect(demo.getByText('Profile updated successfully')).toBeVisible();

 demo=await openDemo('select');
 await demo.getByRole('button',{name:/State|Select one/}).click();
 await page.getByRole('option',{name:'California'}).click();
 await expect(demo.getByText('California',{exact:true})).toBeVisible();

 demo=await openDemo('tabs');
 await demo.getByRole('tab',{name:'Analytics'}).click();
 await expect(demo.getByText('Track your metrics and analyze performance data.')).toBeVisible();

 demo=await openDemo('accordion');
 const trigger=demo.getByRole('button',{name:'How do I place an order?'});
 await trigger.click();
 await expect(trigger).toHaveAttribute('aria-expanded','true');
 await expect(demo.getByText(/Browse our products/)).toBeVisible();

 demo=await openDemo('slider');
 const slider=demo.getByRole('slider');
 const previous=await slider.getAttribute('aria-valuenow')??await slider.inputValue();
 await slider.press('ArrowRight');
 const current=await slider.getAttribute('aria-valuenow')??await slider.inputValue();
 assert.notEqual(current,previous,'slider arrow key changes value');

 demo=await openDemo('radio-group');
 await demo.getByText('Basic Plan',{exact:true}).click();
 await expect(demo.getByRole('radio',{name:/Basic Plan/})).toBeChecked();

 demo=await openDemo('list-group');
 const fred=demo.getByRole('option',{name:/Fred/});
 await fred.click();
 await expect(fred).toHaveAttribute('aria-selected','true');

 demo=await openDemo('dialog');
 await demo.getByRole('button',{name:'Open Modal'}).click();
 await expect(page.getByRole('dialog')).toBeVisible();
 await page.getByRole('button',{name:'Continue'}).click();
 await expect(page.getByRole('dialog')).toHaveCount(0);

 demo=await openDemo('bottom-sheet');
 await demo.getByRole('button',{name:'Open Sheet'}).click();
 await expect(page.getByRole('dialog')).toBeVisible();
 await page.getByRole('button',{name:'Confirm'}).click();
 await expect(demo.getByRole('status')).toHaveText('Sheet confirmed');

 demo=await openDemo('popover');
 await demo.getByRole('button',{name:'Click me'}).click();
 await expect(page.getByText('Popover Title',{exact:true})).toBeVisible();
 await page.keyboard.press('Escape');
 await expect(page.getByText('Popover Title',{exact:true})).toHaveCount(0);

 demo=await openDemo('toast');
 await demo.getByRole('button',{name:'Show toast'}).click();
 await expect(page.getByText('You have been invited to join a team')).toBeVisible();

 demo=await openDemo('portal');
 await demo.getByRole('button',{name:'Show overlay'}).click();
 await expect(demo.getByText('Portal overlay')).toBeVisible();
 await demo.getByRole('button',{name:'Close'}).click();
 await expect(demo.getByText('Portal overlay')).toHaveCount(0);

 demo=await openDemo('pressable-feedback');
 await demo.getByRole('button',{name:'Press me'}).click();
 await expect(demo.getByRole('button',{name:'Pressed'})).toBeVisible();

 for(const [id,placeholder] of [['input','Enter your name'],['input-group','name@email.com'],['text-field','Enter your email'],['text-area','Share a quick project update...'],['label','Enter your name'],['description','you@example.com']]){
   demo=await openDemo(id);
   const field=demo.getByPlaceholder(placeholder);
   await field.fill('demo@example.com');
   await expect(field).toHaveValue('demo@example.com');
 }
 demo=await openDemo('search-field');
 const search=demo.getByPlaceholder('Search...');
 await search.fill('Span');
 await expect(search).toHaveValue('Span');
 await demo.getByRole('button',{name:/Clear/}).click();
 await expect(search).toHaveValue('');

 demo=await openDemo('field-error');
 await expect(demo.getByText('Username must be at least 3 characters')).toBeVisible();
 await demo.getByPlaceholder('Enter username').fill('demo');
 await expect(demo.getByText('Username must be at least 3 characters')).toHaveCount(0);
 console.log('PASS: real pointer/keyboard interaction and observable state across button, controls, overlays, action menus, links, and input examples.');
 assert.deepEqual(pageErrors,[]);
 const mobile=await browser.newPage({viewport:{width:390,height:844}});
 await mobile.goto('http://127.0.0.1:8766/',{waitUntil:'networkidle'});
 await mobile.getByRole('button',{name:'Open menu'}).click();
 await mobile.getByRole('button',{name:'Close menu'}).waitFor();
 await mobile.screenshot({path:'test-output/docs-mobile.png'});
 console.log('PASS: 132 source references; 44 overview cards; search; native tabs; clipboard; live React example and no iframe; mobile menu.');
}finally{await browser.close();}
