-- Apply before publishing the updated website. Does not execute an actual draw.
begin;
create or replace function public.draw_santa_with_pair(p_a uuid,p_b uuid,p_consent_confirmed boolean)
returns jsonb language plpgsql security definer set search_path = ''
as $$
declare
  v_givers uuid[];
  v_receivers uuid[];
  v_total integer;
  v_n integer;
  v_i integer;
  v_attempt integer:=0;
  v_cross integer;
  v_draw boolean;
begin
  if not coalesce(public.is_santa_admin(),false) then raise exception 'Acces permis doar organizatorilor'; end if;
  if p_consent_confirmed is distinct from true then raise exception 'Acordul perechii și informarea participanților trebuie confirmate'; end if;
  if p_a is null or p_b is null or p_a=p_b then raise exception 'Alege doi participanți diferiți'; end if;
  perform pg_advisory_xact_lock(2026,1225);
  select draw_done into v_draw from public.event_settings where id=1 for update;
  if not found or v_draw is distinct from false then raise exception 'Extragerea nu este disponibilă'; end if;
  if (select count(*) from public.participants where user_id in (p_a,p_b))<>2 then raise exception 'Perechea nu mai este validă'; end if;
  if exists(select 1 from public.participants where assigned_to is not null) then raise exception 'Există deja atribuiri'; end if;
  select count(*) into v_total from public.participants;
  if v_total=3 then raise exception 'Nu poate rămâne un singur participant în afara perechii'; end if;
  v_n:=v_total-2;
  if v_n>0 then
    select array_agg(user_id order by user_id) into v_givers from public.participants where user_id not in (p_a,p_b);
    loop
      v_attempt:=v_attempt+1;
      select array_agg(user_id order by random()) into v_receivers from public.participants where user_id not in (p_a,p_b);
      exit when not exists(select 1 from generate_subscripts(v_givers,1) as idx(i) where v_givers[idx.i]=v_receivers[idx.i]);
      if v_attempt>=100 then raise exception 'Nu s-a găsit o repartizare validă. Încearcă din nou.'; end if;
    end loop;
  end if;
  update public.event_settings set registration_open=false where id=1;
  update public.participants set assigned_to=case when user_id=p_a then p_b else p_a end,gift_ready=false where user_id in (p_a,p_b);
  if v_n>0 then
    for v_i in 1..v_n loop
      update public.participants set assigned_to=v_receivers[v_i],gift_ready=false where user_id=v_givers[v_i];
    end loop;
  end if;
  select count(*) into v_cross from public.participants g join public.participants r on r.user_id=g.assigned_to where lower(btrim(g.faculty))<>lower(btrim(r.faculty));
  update public.event_settings set draw_done=true,drawn_at=now() where id=1;
  return jsonb_build_object('participants',v_total,'cross_faculty',v_cross,'same_faculty',v_total-v_cross);
end;
$$;
revoke all on function public.draw_santa_with_pair(uuid,uuid,boolean) from public,anon;
grant execute on function public.draw_santa_with_pair(uuid,uuid,boolean) to authenticated;
commit;
