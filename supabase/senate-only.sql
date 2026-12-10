-- Senate-only participation. Run after schema.sql. Generates an invitation only on first install.
begin;
create table if not exists public.senate_invitation (
  id integer primary key check(id=1),
  code_hash text not null check(char_length(code_hash)=64)
);
alter table public.senate_invitation enable row level security;
revoke all on public.senate_invitation from public, anon, authenticated;
update public.event_settings set name='Secret Santa Senat ASEM' where id=1;
revoke execute on function public.save_santa_profile(text,text,text,text,text) from public, anon, authenticated;
create or replace function public.save_senate_profile(p_full_name text,p_wishlist text,p_avoid_gifts text default '',p_invite text default '')
returns void language plpgsql security definer set search_path=''
as $$
begin
  if auth.uid() is null then raise exception 'Autentificarea este necesară'; end if;
  perform 1 from public.event_settings where id=1 for update;
  if not exists(select 1 from public.participants where user_id=auth.uid()) then
    if not exists(select 1 from public.senate_invitation where id=1 and code_hash=encode(sha256(convert_to(upper(btrim(coalesce(p_invite,''))),'UTF8')),'hex')) then
      raise exception 'Cod de invitație Senat invalid. Contactează organizatorii.';
    end if;
  end if;
  perform public.save_santa_profile(p_full_name,'ASEM','Senatul Studențesc',p_wishlist,p_avoid_gifts);
end;
$$;
revoke all on function public.save_senate_profile(text,text,text,text) from public, anon;
grant execute on function public.save_senate_profile(text,text,text,text) to authenticated;
commit;
-- Share the resulting invitation only with Senate members. The database stores only its hash.
with invite as materialized (
  select 'SENAT-'||upper(substr(replace(gen_random_uuid()::text,'-',''),1,20)) as code
), saved as (
  insert into public.senate_invitation(id,code_hash)
  select 1,encode(sha256(convert_to(code,'UTF8')),'hex') from invite
  on conflict(id) do nothing returning id
)
select invite.code as senate_invitation, (select count(*) from public.participants) as existing_participants from invite cross join saved;
