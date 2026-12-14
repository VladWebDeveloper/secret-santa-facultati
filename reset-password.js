import { SUPABASE_URL, SUPABASE_ANON_KEY } from './config.js';
const $=id=>document.getElementById(id);
const params=new URLSearchParams(location.hash.slice(1));
let token=params.get('token_hash');
history.replaceState(null,'',location.pathname);
const status=message=>{$('reset-status').textContent=message;};
let client,verified=false;
if(!token||!SUPABASE_URL||!SUPABASE_ANON_KEY){
  status('Linkul lipsește sau nu este valid. Solicită un link nou din pagina de autentificare.');
}else{
  $('reset-form').hidden=false;
  status('Introdu și confirmă parola nouă. Linkul va fi verificat când salvezi.');
  $('reset-form').addEventListener('submit',async event=>{
    event.preventDefault();
    const password=$('new-password').value,confirm=$('confirm-password').value;
    if(password.length<8||password!==confirm){status('Parolele trebuie să coincidă și să aibă minimum 8 caractere.');return;}
    $('reset-submit').disabled=true;status('Se salvează parola…');
    try{
      if(!client){const {createClient}=await import('https://esm.sh/@supabase/supabase-js@2.57.0');client=createClient(SUPABASE_URL,SUPABASE_ANON_KEY,{auth:{persistSession:false,autoRefreshToken:false,detectSessionInUrl:false}});}
      if(!verified){
        const {data,error}=await client.auth.verifyOtp({token_hash:token,type:'recovery'});
        if(error||!data?.session){$('reset-form').hidden=true;token=null;status('Linkul a expirat sau a fost deja folosit. Solicită unul nou.');return;}
        verified=true;token=null;
      }
      const {error}=await client.auth.updateUser({password});
      if(error){status('Parola nu a putut fi salvată. Alege o parolă diferită și reîncearcă.');return;}
      $('new-password').value='';$('confirm-password').value='';$('reset-form').hidden=true;
      status('Parola a fost schimbată! Revino la autentificare și intră cu parola nouă.');
      await client.auth.signOut({scope:'local'}).catch(()=>{});
    }catch{status('Conexiunea a eșuat. Reîncearcă.');}
    finally{$('reset-submit').disabled=false;}
  });
}