document.addEventListener('click', event => {
    const toggle = event.target.closest('.menu-toggle');
    if (toggle) toggle.setAttribute('aria-expanded', document.querySelector('#portal-menu').classList.toggle('open'));
    const trigger = event.target.closest('[data-dialog]');
    if (trigger) document.getElementById(trigger.dataset.dialog).showModal();
    if (event.target.closest('[data-close]')) event.target.closest('dialog').close();
    const show = event.target.closest('[data-password]');
    if (show) {
        const input = document.getElementById(show.dataset.password);
        input.type = input.type === 'password' ? 'text' : 'password';
        show.setAttribute('aria-pressed', input.type === 'text');
    }
    const copy=event.target.closest('[data-copy]');
    if (copy) {
        const credential=document.querySelector('#temporary');
        const status=document.querySelector('[data-copy-status]');
        const ur=document.documentElement.lang==='ur';
        const selectText=()=>{
            const range=document.createRange();range.selectNodeContents(credential);
            const selection=window.getSelection();selection.removeAllRanges();selection.addRange(range);
            status.textContent=ur?'منتخب پاس ورڈ دستی طور پر نقل کریں۔':'Copy the selected password manually.';
        };
        if (navigator.clipboard) {
            navigator.clipboard.writeText(credential.textContent).then(()=>{
                status.textContent=ur?'پاس ورڈ نقل ہو گیا۔':'Password copied.';
            },selectText);
        } else { selectText(); }
    }
});
document.addEventListener('submit', async event => {
    const filter=event.target;
    if(filter.method.toLowerCase()!=='get')return;
    event.preventDefault();
    if(filter.dataset.busy)return;
    const url=new URL(filter.getAttribute('action')||location.pathname,location.origin);
    url.search=new URLSearchParams(new FormData(filter));
    const status=document.createElement('p');status.dataset.feedback='true';status.setAttribute('role','status');
    filter.querySelectorAll('[data-feedback]').forEach(n=>n.remove());
    const ur=document.documentElement.lang==='ur';status.textContent=ur?'ریکارڈ لوڈ ہو رہے ہیں…':'Loading records…';
    filter.append(status);filter.dataset.busy='true';filter.setAttribute('aria-busy','true');
    try {
        const response=await fetch(url);
        if(!response.ok)throw Error('Unavailable');
        const page=await response.text();
        const next=new DOMParser().parseFromString(page,'text/html');
        const content=next.querySelector('main.content');
        if(!content || next.documentElement.lang!==document.documentElement.lang || new URL(response.url).pathname!==url.pathname){
            location.assign(response.url);return;
        }
        document.querySelector('main.content').replaceWith(content);
        document.title=next.title;
        history.pushState({filter:true},'',response.url);
    } catch {
        status.textContent=ur?'ریکارڈ لوڈ نہیں ہو سکے۔ دوبارہ کوشش کریں۔':'Records could not be loaded. Retry with the current filters.';
    } finally {delete filter.dataset.busy;filter.removeAttribute('aria-busy');}
});
document.addEventListener('submit', async event => {
    const form = event.target;
    if (form.method.toLowerCase() !== 'post') return;
    if (form.dataset.busy) {
        event.preventDefault();
        return;
    }
    event.preventDefault();
    if (dirty && !form.matches('[data-draft]')) {
        const warning=document.querySelector('#discard-draft');
        if (warning) {
            const submitter=event.submitter;
            warning.showModal();
            warning.querySelector('[data-discard]').onclick=()=>{
                dirty=false;
                warning.close();
                form.requestSubmit(submitter ?? undefined);
            };
            return;
        }
    }
    const data = new FormData(form);
    if (event.submitter?.name) data.set(event.submitter.name, event.submitter.value);
    const ur = document.documentElement.lang === 'ur';
    const tell = (en, translation) => ur ? translation : en;
    const message = document.createElement('div');
    form.querySelectorAll('[data-feedback]').forEach(node => node.remove());
    message.dataset.feedback = 'true';
    message.setAttribute('role','status');
    message.textContent = tell('Submitting…','جمع کیا جا رہا ہے…');
    form.append(message);
    form.dataset.busy = 'true';
    form.setAttribute('aria-busy','true');
    const buttons = [...form.querySelectorAll('button:not(:disabled)')];
    buttons.forEach(b=>b.disabled=true);
    const endpoint = form.getAttribute('action');
    const recovery = endpoint.endsWith('/recover');
    try {
        const response = await fetch(endpoint, {method:'POST', body:data, headers:{'X-Portal-Form':'1','Accept':'application/json'}});
        if (response.status===422) {
            const problem=await response.json();
            message.textContent='';
            for (const [name,details] of Object.entries(problem.errors || {})) {
                const field=form.elements.namedItem(name);
                const hint=document.createElement('span');
                hint.dataset.feedback='true'; hint.className='error'; hint.textContent=details.join(' ');
                if (field) {field.setAttribute('aria-invalid','true');field.after(hint);} else {message.append(hint);}
            }
            return;
        }
        if (!response.ok) {
            const notices={
                403:tell('Access denied.','رسائی کی اجازت نہیں۔'),419:tell('Session expired. Sign in again.','سیشن ختم ہو گیا۔ دوبارہ سائن اِن کریں۔'),
                409:tell('This record changed. Refresh before deciding again.','ریکارڈ تبدیل ہو گیا ہے۔ دوبارہ فیصلہ کرنے سے پہلے تازہ کریں۔'),
                429:tell('Too many requests. Wait before trying again.','کوششوں کی حد پوری ہو گئی۔ کچھ دیر بعد دوبارہ کوشش کریں۔')
            };
            if ([401,403,419].includes(response.status)) {
                const panel=document.createElement('main');panel.className='content card';
                const heading=document.createElement('h1');heading.textContent=notices[response.status]||notices[419];
                const login=document.createElement('a');login.href='/admin/login';login.className='btn';login.textContent=tell('Sign in','سائن اِن');
                panel.append(heading,login);document.body.replaceChildren(panel);return;
            }
            if (!notices[response.status]) throw Error('Unconfirmed');
            message.textContent=notices[response.status];
            const link=document.createElement('a');
            link.className='btn'; link.href=[419,403].includes(response.status)?'/admin/login':location.href;
            link.textContent=tell('Continue','جاری رکھیں');message.append(' ',link);return;
        }
        if (recovery && response.headers.get('content-type')?.includes('text/html')) {
            // The only HTML accepted here is the same-origin authenticated one-time result.
            const page=await response.text();
            history.replaceState(null,'',endpoint.replace(/\/recover$/, ''));
            const next=new DOMParser().parseFromString(page,'text/html');
            const content=next.querySelector('main.content');
            if(!content?.querySelector('#temporary'))throw Error('Recovery result unavailable');
            document.querySelector('dialog[open]')?.close();
            document.querySelector('main.content').replaceWith(content);
            document.title=next.title;
            content.setAttribute('tabindex','-1');content.focus();return;
        }
        const result=await response.json();
        const url=new URL(result.redirect,location.origin);
        if(url.origin!==location.origin)throw Error('Unexpected redirect');
        dirty=false;location.assign(url.href);
    } catch {
        message.textContent=recovery?tell('Recovery outcome unconfirmed. Refresh the account before issuing a new credential.','بحالی کی تصدیق نہیں ہوئی۔ نیا پاس ورڈ جاری کرنے سے پہلے اکاؤنٹ کی حالت دیکھیں۔')
          :endpoint.endsWith('/logout')?tell('Sign-out could not be confirmed. Check the connection and retry.','سائن آؤٹ کی تصدیق نہیں ہوئی۔ رابطہ چیک کرکے دوبارہ کوشش کریں۔')
          :tell('The server result could not be confirmed. Check the connection and current record.','سرور سے تصدیق نہیں ہوئی۔ رابطہ اور موجودہ ریکارڈ کی جانچ کریں۔');
    } finally {
        delete form.dataset.busy;form.removeAttribute('aria-busy');buttons.forEach(b=>b.disabled=false);
    }
});
window.addEventListener('popstate',()=>location.reload());
window.addEventListener('pagehide',()=>{const credential=document.querySelector('#temporary');if(credential)credential.textContent='';});
const decision = document.querySelector('[data-decision]');
if (decision) {
    const select = decision.querySelector('select');
    const reason = decision.querySelector('textarea');
    const review = decision.querySelector('button');
    document.querySelectorAll('button[data-dialog^="dlg-"]').forEach(b=>b.hidden=true);
    decision.addEventListener('input',()=>{ review.disabled = !select.value || !reason.value.trim(); });
    review.addEventListener('click',()=>{
        const dialog=document.getElementById('dlg-'+select.value);
        dialog.querySelector('[name=reason]').value=reason.value;
        dialog.showModal();
    });
}
let dirty=false;
document.addEventListener('input',e=>{if(e.target.closest('[data-draft]'))dirty=true;});
window.addEventListener('beforeunload',e=>{if(dirty){e.preventDefault();e.returnValue='';}});
document.addEventListener('click',e=>{
    const link=e.target.closest('a[href]');
    if(!dirty || !link || link.target==='_blank')return;
    const dialog=document.querySelector('#discard-draft');
    if(!dialog)return;
    e.preventDefault();dialog.showModal();
    dialog.querySelector('[data-discard]').onclick=()=>{dirty=false;location.assign(link.href);};
});
window.addEventListener('pageshow', () => document.querySelectorAll('form[data-busy]').forEach(form => {
    delete form.dataset.busy;
    form.removeAttribute('aria-busy');
}));
