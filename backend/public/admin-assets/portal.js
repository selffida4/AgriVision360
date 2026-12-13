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
    if (event.target.closest('[data-copy]')) navigator.clipboard?.writeText(document.querySelector('#temporary').textContent);
});
document.addEventListener('submit', async event => {
    const form = event.target;
    if (form.method.toLowerCase() !== 'post' || form.dataset.busy) {
        if (form.dataset.busy) event.preventDefault();
        return;
    }
    event.preventDefault();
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
            document.open();document.write(page);document.close();return;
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
