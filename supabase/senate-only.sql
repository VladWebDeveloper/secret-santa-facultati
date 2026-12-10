-- Senate edition: open enrollment, no invitation code required.
-- Run after schema.sql; safe to apply again without removing existing participants.
begin;
update public.event_settings set name='Secret Santa Senat ASEM' where id=1;
revoke execute on function public.save_santa_profile(text,text,text,text,text) from public, anon, authenticated;
create or replace function public.save_senate_profile(p_full_name text,p_wishlist text,p_avoid_gifts text default '',p_invite text default '')
returns void language plpgsql security definer set search_path=''
as $$
begin
  if auth.uid() is null then raise exception 'Autentificarea este necesară'; end if;
  perform public.save_santa_profile(p_full_name,'ASEM','Senatul Studențesc',p_wishlist,p_avoid_gifts);
end;
$$;
revoke all on function public.save_senate_profile(text,text,text,text) from public, anon;
grant execute on function public.save_senate_profile(text,text,text,text) to authenticated;
commit;
select public.get_santa_status();
