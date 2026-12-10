-- 2026 Senate gift exchange: recommended budget and scheduled time window.
begin;
alter table public.event_settings add column if not exists exchange_end_at timestamptz;
update public.event_settings set budget_min=300, exchange_at='2026-12-16 13:00:00 Europe/Chisinau'::timestamptz, exchange_end_at='2026-12-16 16:00:00 Europe/Chisinau'::timestamptz where id=1;
create or replace function public.get_santa_status()
returns jsonb language sql stable security definer set search_path=''
as $$
 select jsonb_build_object('name',s.name,'registration_open',s.registration_open,'draw_done',s.draw_done,'budget_min',s.budget_min,'exchange_at',s.exchange_at,'exchange_end_at',s.exchange_end_at,'exchange_place',s.exchange_place,'participant_count',(select count(*) from public.participants)) from public.event_settings s where id=1;
$$;
revoke all on function public.get_santa_status() from public;
grant execute on function public.get_santa_status() to anon, authenticated;
create or replace function public.configure_santa_event(p_registration_open boolean,p_exchange_at timestamptz,p_exchange_place text,p_exchange_end_at timestamptz)
returns void language plpgsql security definer set search_path=''
as $$
begin
 if not public.is_santa_admin() then raise exception 'Acces permis doar organizatorilor'; end if;
 if p_exchange_end_at is not null and (p_exchange_at is null or p_exchange_end_at<=p_exchange_at) then raise exception 'Ora de final trebuie să fie după ora de început'; end if;
 perform public.configure_santa_event(p_registration_open,p_exchange_at,p_exchange_place);
 update public.event_settings set exchange_end_at=p_exchange_end_at where id=1;
end;
$$;
revoke all on function public.configure_santa_event(boolean,timestamptz,text,timestamptz) from public, anon;
grant execute on function public.configure_santa_event(boolean,timestamptz,text,timestamptz) to authenticated;
commit;
select public.get_santa_status();
